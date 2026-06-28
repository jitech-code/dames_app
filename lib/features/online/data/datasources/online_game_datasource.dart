import 'dart:async';
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/online_game.dart';
import '../../../game/domain/entities/game_entities.dart';
import '../../../game/domain/usecases/game_engine.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/constants/game_constants.dart';
import 'package:flutter/foundation.dart';


class OnlineGameDatasource {
  final SupabaseClient _client = SupabaseService.client;

  RealtimeChannel? _gameChannel;
  RealtimeChannel? _movesChannel;

  // ── Create / Join ────────────────────────────────────────────

  /// [creatorColor] : couleur choisie par le créateur (prioritaire).
  /// Le RPC place immédiatement le créateur dans player_white_id ou player_black_id.
Future<({String gameId, String roomCode})> createGame(
    String creatorPlayerId, {
    PieceColor creatorColor = PieceColor.white,
  }) async {
    try {
      final List<dynamic> res = await _client.rpc(
        'create_online_game',
        params: {
          'p_creator_id':    creatorPlayerId,
          'p_creator_color': creatorColor.dbValue,
        },
      );
 
      if (res.isEmpty) {
        throw Exception('RPC create_online_game: réponse vide');
      }
 
      final row = res[0] as Map<String, dynamic>;
      return (
        gameId:   row['game_id']   as String,
        roomCode: row['room_code'] as String,
      );
    } catch (e, stack) {
      debugPrint('❌ createGame error: $e');
      debugPrint('Stack: $stack');
      rethrow; // le bloc affiche l'erreur réelle
    }
  }

  /// La couleur du joiner est déduite par le RPC (opposée au créateur).
 Future<({
    String     gameId,
    String     creatorId,
    String     creatorUsername,
    PieceColor creatorColor,
    PieceColor joinerColor,
    String?    error,
  })> joinGame(String roomCode, String joinerPlayerId) async {
    try {
      final List<dynamic> res = await _client.rpc(
        'join_online_game',
        params: {
          'p_room_code': roomCode.toUpperCase(),
          'p_joiner_id': joinerPlayerId,
        },
      );
 
      if (res.isEmpty) {
        throw Exception('RPC join_online_game: réponse vide');
      }
 
      final row = res[0] as Map<String, dynamic>;
      final error = row['error_message'] as String?;
 
      if (error != null) {
        return (
          gameId:          '',
          creatorId:       '',
          creatorUsername: '',
          creatorColor:    PieceColor.white,
          joinerColor:     PieceColor.black,
          error:           error,
        );
      }
 
      return (
        gameId:          row['game_id']          as String,
        creatorId:       row['creator_id']       as String,
        creatorUsername: row['creator_username'] as String? ?? 'Adversaire',
        creatorColor:    PieceColor.fromDb(row['creator_color'] as String?),
        joinerColor:     PieceColor.fromDb(row['joiner_color']  as String?),
        error:           null,
      );
    } catch (e, stack) {
      debugPrint('❌ joinGame error: $e');
      debugPrint('Stack: $stack');
      rethrow;
    }
  }

  // ── Submit Move ──────────────────────────────────────────────

  Future<void> submitMove({
    required String     gameId,
    required String     playerId,
    required Move       move,
    required GameEngine engine,
    required int        moveNumber,
  }) async {
    final boardState = _serializeBoard(engine.board);
    final captures   = move.captures
        .map((p) => {'row': p.row, 'col': p.col})
        .toList();

    final nextPlayerInt =
        engine.currentPlayer == GameConstants.playerWhite ? 1 : 2;

    await _client.rpc('submit_online_move', params: {
      'p_game_id':    gameId,
      'p_player_id':  playerId,
      'p_from_row':   move.from.row,
      'p_from_col':   move.from.col,
      'p_to_row':     move.to.row,
      'p_to_col':     move.to.col,
      'p_captures':   jsonEncode(captures),
      'p_board_state':jsonEncode(boardState),
      'p_next_player':nextPlayerInt,
      'p_move_number':moveNumber,
    });
  }

  // ── Finalize ─────────────────────────────────────────────────

  Future<void> finalizeGame({
    required String  gameId,
    required String? winnerId,
    required String  whitePlayerId,
    required String  blackPlayerId,
    required String  result,
  }) async {
    await _client.rpc('finalize_game', params: {
      'p_game_id':  gameId,
      'p_winner_id':winnerId,
      'p_white_id': whitePlayerId,
      'p_black_id': blackPlayerId,
      'p_result':   result,
    });
  }

  // ── Get Game ─────────────────────────────────────────────────

  Future<OnlineGame?> getGame(String gameId) async {
    final res = await _client
        .from(SupabaseService.gamesTable)
        .select('''
          id, room_code,
          player_white_id, player_black_id,
          creator_id, creator_color,
          status, winner_id, game_result,
          board_state, current_player, move_count,
          created_at, updated_at, expires_at,
          white_player:players!player_white_id(username),
          black_player:players!player_black_id(username)
        ''')
        .eq('id', gameId)
        .maybeSingle();

    if (res == null) return null;

    // Aplatir les usernames jointés
    res['white_username'] = res['white_player']?['username'];
    res['black_username'] = res['black_player']?['username'];

    return OnlineGame.fromJson(res);
  }

  Future<void> abandonGame(String gameId) async {
    await _client
        .from(SupabaseService.gamesTable)
        .update({'status': 'abandoned'})
        .eq('id', gameId);
  }

  // ── Realtime Streams ─────────────────────────────────────────

  Stream<OnlineGame> watchGame(String gameId) {
    final controller = StreamController<OnlineGame>.broadcast();

    _gameChannel?.unsubscribe();
    _gameChannel = _client
        .channel('game:$gameId')
        .onPostgresChanges(
          event:  PostgresChangeEvent.update,
          schema: 'public',
          table:  'games',
          filter: PostgresChangeFilter(
            type:   PostgresChangeFilterType.eq,
            column: 'id',
            value:  gameId,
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
    final controller =
        StreamController<Map<String, dynamic>>.broadcast();

    _movesChannel?.unsubscribe();
    _movesChannel = _client
        .channel('moves:$gameId')
        .onPostgresChanges(
          event:  PostgresChangeEvent.insert,
          schema: 'public',
          table:  'moves',
          filter: PostgresChangeFilter(
            type:   PostgresChangeFilterType.eq,
            column: 'game_id',
            value:  gameId,
          ),
          callback: (payload) {
            if (!controller.isClosed) controller.add(payload.newRecord);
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
  // 0=vide · 1=pion blanc · 2=pion noir · 3=dame blanche · 4=dame noire

  List<List<int>> _serializeBoard(List<List<Piece>> board) =>
      board.map((row) => row.map((p) {
            if (p.isEmpty)           return 0;
            if (p.isWhite && p.isPawn) return 1;
            if (p.isBlack && p.isPawn) return 2;
            if (p.isWhite && p.isKing) return 3;
            if (p.isBlack && p.isKing) return 4;
            return 0;
          }).toList()).toList();

  List<List<Piece>> deserializeBoard(List<List<int>> raw) =>
      raw.map((row) => row.map((val) => switch (val) {
            1 => const Piece(type: PieceType.pawn, owner: Player.player1),
            2 => const Piece(type: PieceType.pawn, owner: Player.player2),
            3 => const Piece(type: PieceType.king, owner: Player.player1),
            4 => const Piece(type: PieceType.king, owner: Player.player2),
            _ => const Piece.empty(),
          }).toList()).toList();
}