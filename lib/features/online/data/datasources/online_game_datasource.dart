import 'dart:async';
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/online_game.dart';
import '../../../game/domain/entities/game_entities.dart';
import '../../../game/domain/usecases/game_engine.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/constants/game_constants.dart';

class OnlineGameDatasource {
  final SupabaseClient _client = SupabaseService.client;

  RealtimeChannel? _gameChannel;
  RealtimeChannel? _movesChannel;

  // ── Create / Join ────────────────────────────────────────────

  Future<({String gameId, String roomCode})> createGame(
      String whitePlayerId) async {
    final res = await _client
        .rpc('create_online_game', params: {'p_white_id': whitePlayerId})
        .single();
    return (
      gameId: res['game_id'] as String,
      roomCode: res['room_code'] as String,
    );
  }

  Future<
      ({
        String gameId,
        String whitePlayerId,
        String whiteUsername,
        String? error
      })> joinGame(String roomCode, String blackPlayerId) async {
    final res = await _client.rpc('join_online_game', params: {
      'p_room_code': roomCode.toUpperCase(),
      'p_black_id': blackPlayerId,
    }).single();

    final error = res['error_message'] as String?;
    if (error != null) {
      return (gameId: '', whitePlayerId: '', whiteUsername: '', error: error);
    }
    return (
      gameId: res['game_id'] as String,
      whitePlayerId: res['white_player_id'] as String,
      whiteUsername: res['white_username'] as String? ?? 'Adversaire',
      error: null,
    );
  }

  // ── Submit Move ──────────────────────────────────────────────

  Future<void> submitMove({
    required String gameId,
    required String playerId,
    required Move move,
    required GameEngine engine,
    required int moveNumber,
  }) async {
    final boardState = _serializeBoard(engine.board);
    final captures =
        move.captures.map((p) => {'row': p.row, 'col': p.col}).toList();

    // currentPlayer est un Player enum — on sérialise en int pour Supabase
    final nextPlayerInt = engine.currentPlayer == GameConstants.playerWhite
        ? 1
        : 2;

    await _client.rpc('submit_online_move', params: {
      'p_game_id': gameId,
      'p_player_id': playerId,
      'p_from_row': move.from.row,
      'p_from_col': move.from.col,
      'p_to_row': move.to.row,
      'p_to_col': move.to.col,
      'p_captures': jsonEncode(captures),
      'p_board_state': jsonEncode(boardState),
      'p_next_player': nextPlayerInt,
      'p_move_number': moveNumber,
    });
  }

  // ── Finalize ─────────────────────────────────────────────────

  Future<void> finalizeGame({
    required String gameId,
    required String? winnerId,
    required String whitePlayerId,
    required String blackPlayerId,
    required String result,
  }) async {
    await _client.rpc('finalize_game', params: {
      'p_game_id': gameId,
      'p_winner_id': winnerId,
      'p_white_id': whitePlayerId,
      'p_black_id': blackPlayerId,
      'p_result': result,
    });
  }

  // ── Get Game ─────────────────────────────────────────────────

  Future<OnlineGame?> getGame(String gameId) async {
    final res = await _client
        .from(SupabaseService.gamesTable)
        .select('''
          *,
          white_player:players!player_white_id(username),
          black_player:players!player_black_id(username)
        ''')
        .eq('id', gameId)
        .maybeSingle();
    if (res == null) return null;
    res['white_username'] = res['white_player']?['username'];
    res['black_username'] = res['black_player']?['username'];
    return OnlineGame.fromJson(res);
  }

  Future<void> abandonGame(String gameId) async {
    await _client
        .from(SupabaseService.gamesTable)
        .update({'status': 'abandoned'}).eq('id', gameId);
  }

  // ── Realtime Streams ─────────────────────────────────────────

  Stream<OnlineGame> watchGame(String gameId) {
    final controller = StreamController<OnlineGame>.broadcast();

    _gameChannel?.unsubscribe();
    _gameChannel = _client
        .channel('game:$gameId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'games',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: gameId,
          ),
          callback: (payload) async {
            try {
              final game = await getGame(gameId);
              if (game != null && !controller.isClosed) {
                controller.add(game);
              }
            } catch (_) {}
          },
        )
        .subscribe();

    return controller.stream;
  }

  Stream<Map<String, dynamic>> watchMoves(String gameId) {
    final controller = StreamController<Map<String, dynamic>>.broadcast();

    _movesChannel?.unsubscribe();
    _movesChannel = _client
        .channel('moves:$gameId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'moves',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'game_id',
            value: gameId,
          ),
          callback: (payload) {
            if (!controller.isClosed) {
              controller.add(payload.newRecord);
            }
          },
        )
        .subscribe();

    return controller.stream;
  }

  void dispose() {
    _gameChannel?.unsubscribe();
    _movesChannel?.unsubscribe();
  }

  // ── Board serialization ──────────────────────────────────────
  // Encodage : 0=vide, 1=pion blanc, 2=pion noir, 3=dame blanche, 4=dame noire

  List<List<int>> _serializeBoard(List<List<Piece>> board) {
    return board.map((row) => row.map((p) {
          if (p.isEmpty) return 0;
          if (p.isWhite && p.isPawn) return 1;
          if (p.isBlack && p.isPawn) return 2;
          if (p.isWhite && p.isKing) return 3;
          if (p.isBlack && p.isKing) return 4;
          return 0;
        }).toList()).toList();
  }

  List<List<Piece>> deserializeBoard(List<List<int>> raw) {
    return raw.map((row) => row.map((val) {
          switch (val) {
            case 1:
              return const Piece(type: PieceType.pawn, owner: Player.player1);
            case 2:
              return const Piece(type: PieceType.pawn, owner: Player.player2);
            case 3:
              return const Piece(type: PieceType.king, owner: Player.player1);
            case 4:
              return const Piece(type: PieceType.king, owner: Player.player2);
            default:
              return const Piece.empty();
          }
        }).toList()).toList();
  }
}