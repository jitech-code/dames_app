import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/online_game.dart';
import '../../domain/repositories/online_game_repository.dart';
import '../../../game/domain/entities/game_entities.dart';
import '../../../game/domain/usecases/game_engine.dart';
import '../../../../core/constants/game_constants.dart';

// ═══════════════════════════════════════════════════════════════
// EVENTS
// ═══════════════════════════════════════════════════════════════

abstract class OnlineGameEvent extends Equatable {
  @override List<Object?> get props => [];
}

class OnlineGameInitialized extends OnlineGameEvent {
  final OnlineGame game;
  final String myPlayerId;
  final String myUsername;
  final String opponentUsername;
  final bool iAmWhite;
  OnlineGameInitialized({
    required this.game,
    required this.myPlayerId,
    required this.myUsername,
    required this.opponentUsername,
    required this.iAmWhite,
  });
  @override List<Object?> get props => [game.id, myPlayerId, iAmWhite];
}

class OnlinePieceSelected extends OnlineGameEvent {
  final Position position;
  OnlinePieceSelected(this.position);
  @override List<Object?> get props => [position];
}

class OnlineMoveRequested extends OnlineGameEvent {
  final Move move;
  OnlineMoveRequested(this.move);
  @override List<Object?> get props => [move];
}

class OnlineOpponentMoved extends OnlineGameEvent {
  final Map<String, dynamic> moveData;
  OnlineOpponentMoved(this.moveData);
  @override List<Object?> get props => [moveData];
}

class OnlineGameUpdated extends OnlineGameEvent {
  final OnlineGame game;
  OnlineGameUpdated(this.game);
  @override List<Object?> get props => [game];
}

/// Déclenché quand JE quitte la partie volontairement
class OnlineGameAbandoned extends OnlineGameEvent {}

// ═══════════════════════════════════════════════════════════════
// STATE
// ═══════════════════════════════════════════════════════════════

enum OnlineGamePhase { loading, myTurn, opponentTurn, submitting, gameOver }

class OnlineGameState extends Equatable {
  final GameEngine? engine;
  final OnlineGame? onlineGame;
  final OnlineGamePhase phase;
  final Position? selectedPosition;
  final List<Move> availableMoves;
  final Move? lastMove;

  final String myPlayerId;
  final String myUsername;
  final String opponentUsername;
  final bool iAmWhite;

  final String? winnerName;
  final String? errorMessage;
  final bool opponentDisconnected;

  const OnlineGameState({
    this.engine,
    this.onlineGame,
    this.phase = OnlineGamePhase.loading,
    this.selectedPosition,
    this.availableMoves = const [],
    this.lastMove,
    this.myPlayerId = '',
    this.myUsername = '',
    this.opponentUsername = '',
    this.iAmWhite = true,
    this.winnerName,
    this.errorMessage,
    this.opponentDisconnected = false,
  });

  bool get isMyTurn => phase == OnlineGamePhase.myTurn;

  List<Position> get possibleDestinations =>
      availableMoves.map((m) => m.to).toList();

  // ── IDs des deux joueurs (depuis la game) ─────────────────────
  String get myId    => myPlayerId;
  String get whiteId => onlineGame?.playerWhiteId ?? '';
  String get blackId => onlineGame?.playerBlackId ?? '';

  /// ID de l'adversaire (l'autre slot dans la game)
  String get opponentId =>
      iAmWhite ? blackId : whiteId;

  OnlineGameState copyWith({
    GameEngine? engine,
    OnlineGame? onlineGame,
    OnlineGamePhase? phase,
    Position? selectedPosition,
    List<Move>? availableMoves,
    Move? lastMove,
    String? myPlayerId,
    String? myUsername,
    String? opponentUsername,
    bool? iAmWhite,
    String? winnerName,
    String? errorMessage,
    bool? opponentDisconnected,
    bool clearSelected = false,
    bool clearError = false,
  }) =>
      OnlineGameState(
        engine:               engine              ?? this.engine,
        onlineGame:           onlineGame          ?? this.onlineGame,
        phase:                phase               ?? this.phase,
        selectedPosition:     clearSelected ? null : selectedPosition ?? this.selectedPosition,
        availableMoves:       availableMoves      ?? this.availableMoves,
        lastMove:             lastMove            ?? this.lastMove,
        myPlayerId:           myPlayerId          ?? this.myPlayerId,
        myUsername:           myUsername          ?? this.myUsername,
        opponentUsername:     opponentUsername    ?? this.opponentUsername,
        iAmWhite:             iAmWhite            ?? this.iAmWhite,
        winnerName:           winnerName          ?? this.winnerName,
        errorMessage:         clearError ? null   : errorMessage ?? this.errorMessage,
        opponentDisconnected: opponentDisconnected ?? this.opponentDisconnected,
      );

  @override
  List<Object?> get props => [
        engine, onlineGame, phase, selectedPosition,
        availableMoves, lastMove, myPlayerId, iAmWhite,
        winnerName, errorMessage, opponentDisconnected,
      ];
}

// ═══════════════════════════════════════════════════════════════
// BLOC
// ═══════════════════════════════════════════════════════════════

class OnlineGameBloc extends Bloc<OnlineGameEvent, OnlineGameState> {
  final OnlineGameRepository _repo;

  StreamSubscription<OnlineGame>?            _gameSub;
  StreamSubscription<Map<String, dynamic>>?  _movesSub;

  /// Garde une trace que la finalisation a déjà été appelée
  /// pour éviter les double-writes (les deux joueurs peuvent
  /// appeler close en même temps en cas de déconnexion).
  bool _finalized = false;

  OnlineGameBloc({required OnlineGameRepository repo})
      : _repo = repo,
        super(const OnlineGameState()) {
    on<OnlineGameInitialized>(_onInitialized);
    on<OnlinePieceSelected>(_onPieceSelected);
    on<OnlineMoveRequested>(_onMoveRequested);
    on<OnlineOpponentMoved>(_onOpponentMoved);
    on<OnlineGameUpdated>(_onGameUpdated);
    on<OnlineGameAbandoned>(_onAbandoned);
  }

  // ── Init ──────────────────────────────────────────────────────
  void _onInitialized(
    OnlineGameInitialized event,
    Emitter<OnlineGameState> emit,
  ) {
    final engine = GameEngine.newGame();

    // Restauration du plateau si on rejoint une partie en cours
    if (event.game.boardState != null) {
      // À implémenter si besoin de reconnexion mid-game
    }

    final myTurn = event.iAmWhite
        ? engine.currentPlayer == GameConstants.playerWhite
        : engine.currentPlayer == GameConstants.playerBlack;

    emit(state.copyWith(
      engine:           engine,
      onlineGame:       event.game,
      phase:            myTurn ? OnlineGamePhase.myTurn : OnlineGamePhase.opponentTurn,
      myPlayerId:       event.myPlayerId,
      myUsername:       event.myUsername,
      opponentUsername: event.opponentUsername,
      iAmWhite:         event.iAmWhite,
    ));

    _subscribeToMoves(event.game.id);
    _subscribeToGameUpdates(event.game.id);
  }

  // ── Sélection de pièce ────────────────────────────────────────
  void _onPieceSelected(
    OnlinePieceSelected event,
    Emitter<OnlineGameState> emit,
  ) {
    final engine = state.engine;
    if (engine == null || !state.isMyTurn) return;

    final pos   = event.position;
    final piece = engine.board[pos.row][pos.col];

    // Tap sur une destination possible → exécuter le coup
    if (state.selectedPosition != null &&
        state.possibleDestinations.contains(pos)) {
      final move = state.availableMoves.firstWhere((m) => m.to == pos);
      add(OnlineMoveRequested(move));
      return;
    }

    // Sélectionner sa propre pièce
    final myPlayer =
        state.iAmWhite ? GameConstants.playerWhite : GameConstants.playerBlack;

    if (!piece.isEmpty &&
        piece.player == myPlayer &&
        piece.player == engine.currentPlayer) {
      final validFromHere = engine
          .getValidMoves()
          .where((m) => m.from == pos)
          .toList();

      if (validFromHere.isNotEmpty) {
        emit(state.copyWith(
            selectedPosition: pos, availableMoves: validFromHere));
      } else {
        emit(state.copyWith(clearSelected: true, availableMoves: []));
      }
    } else {
      emit(state.copyWith(clearSelected: true, availableMoves: []));
    }
  }

  // ── Coup joué par moi ─────────────────────────────────────────
  Future<void> _onMoveRequested(
    OnlineMoveRequested event,
    Emitter<OnlineGameState> emit,
  ) async {
    final engine = state.engine;
    final game   = state.onlineGame;
    if (engine == null || game == null) return;

    emit(state.copyWith(
      phase: OnlineGamePhase.submitting,
      clearSelected: true,
      availableMoves: [],
    ));

    // Application locale optimiste
    final success = engine.applyMove(event.move);
    if (!success) {
      emit(state.copyWith(phase: OnlineGamePhase.myTurn));
      return;
    }

    // Envoi Supabase
    try {
      await _repo.submitMove(
        gameId:     game.id,
        playerId:   state.myPlayerId,
        move:       event.move,
        engine:     engine,
        moveNumber: engine.moveHistory.length,
      );
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Erreur réseau. Reconnexion...',
        phase: OnlineGamePhase.myTurn,
      ));
      return;
    }

    if (engine.isGameOver) {
      await _finalizeGame(engine, emit, abandonedBy: null);
      return;
    }

    emit(state.copyWith(
      engine:   engine,
      phase:    OnlineGamePhase.opponentTurn,
      lastMove: event.move,
      clearError: true,
    ));
  }

  // ── Coup reçu de l'adversaire ─────────────────────────────────
  void _onOpponentMoved(
    OnlineOpponentMoved event,
    Emitter<OnlineGameState> emit,
  ) {
    final engine = state.engine;
    if (engine == null) return;

    final data = event.moveData;
    final from = Position(data['from_row'] as int, data['from_col'] as int);
    final to   = Position(data['to_row']   as int, data['to_col']   as int);

    final capturesRaw = data['captures'];
    final captures = capturesRaw is List
        ? capturesRaw
            .map((c) => Position(c['row'] as int, c['col'] as int))
            .toList()
        : <Position>[];

    final move    = Move(from: from, to: to, captures: captures);
    final success = engine.applyMove(move);
    if (!success) return; // désync — à gérer avec re-sync si nécessaire

    if (engine.isGameOver) {
      _finalizeGame(engine, emit, abandonedBy: null);
      return;
    }

    emit(state.copyWith(
      engine:        engine,
      phase:         OnlineGamePhase.myTurn,
      lastMove:      move,
      clearSelected: true,
      availableMoves: [],
    ));
  }

  // ── Mise à jour de la game (Realtime) ─────────────────────────
  //
  // Étape 5 : si le statut passe à 'abandoned', l'adversaire a quitté.
  // Je suis le joueur encore connecté → je remporte la partie et je
  // finalise moi-même pour que le classement soit mis à jour.
  //
void _onGameUpdated(
    OnlineGameUpdated event,
    Emitter<OnlineGameState> emit,
  ) {
    final game = event.game;
 
    if (game.isAbandoned && !_finalized) {
      // L'adversaire a quitté → je finalise et je gagne
      _finalizeGame(
        state.engine,
        emit,
        abandonedBy: state.opponentId,
      );
    }
  }

  // ── J'abandonne moi-même ──────────────────────────────────────
  //
  // Étape 5 : quand JE quitte, l'adversaire gagne.
  // On appelle finalizeGame avec l'adversaire comme winner.
  //
Future<void> _onAbandoned(
    OnlineGameAbandoned event,
    Emitter<OnlineGameState> emit,
  ) async {
    final game = state.onlineGame;
    if (game == null || _finalized) return;
    _finalized = true;
 
    try {
      // Marquer comme abandonné → déclenche le Realtime chez l'adversaire
      await _repo.abandonGame(game.id);
    } catch (_) {
      // Même en cas d'erreur réseau, on laisse l'adversaire gérer
    }
    // NE PAS appeler finalizeGame ici — c'est l'adversaire qui le fait
  }

  // ── Finalisation de la partie (fin normale ou abandon) ────────
  //
  // [abandonedBy] : ID du joueur qui a quitté (null = fin normale)
  //
  Future<void> _finalizeGame(
    GameEngine? engine,
    Emitter<OnlineGameState> emit, {
    required String? abandonedBy,
  }) async {
    if (_finalized) return;
    _finalized = true;

    final game = state.onlineGame;
    if (game == null) return;

    String result;
    String? winnerId;
    String? winnerName;

    if (abandonedBy != null) {
      // ── Abandon : l'adversaire de celui qui a quitté gagne ──
      final abandonerIsWhite = abandonedBy == state.whiteId;
      result     = abandonerIsWhite
          ? GameConstants.resultBlackWins
          : GameConstants.resultWhiteWins;
      winnerId   = abandonerIsWhite ? state.blackId : state.whiteId;
      winnerName = abandonedBy == state.opponentId
          ? state.myUsername        // mon adversaire a quitté → je gagne
          : state.opponentUsername; // j'ai quitté → l'adversaire gagne (rare ici)
    } else {
      // ── Fin normale : lire le résultat de l'engine ──
      result = engine?.gameStatus ?? GameConstants.resultDraw;

      switch (result) {
        case GameConstants.resultWhiteWins:
          winnerId   = state.whiteId;
          winnerName = state.iAmWhite ? state.myUsername : state.opponentUsername;
        case GameConstants.resultBlackWins:
          winnerId   = state.blackId;
          winnerName = !state.iAmWhite ? state.myUsername : state.opponentUsername;
        default:
          winnerId   = null;
          winnerName = null;
      }
    }

    // Un seul joueur finalise pour éviter le double-write.
    // Convention : en cas de fin normale, c'est le blanc.
    // En cas d'abandon, c'est le joueur encore connecté (moi).
    final shouldFinalize = abandonedBy != null
        ? true           // je suis le connecté → je finalise
        : state.iAmWhite; // fin normale → le blanc finalise

    if (shouldFinalize) {
      try {
        await _repo.finalizeGame(
          gameId:        game.id,
          winnerId:      winnerId,
          whitePlayerId: state.whiteId,
          blackPlayerId: state.blackId,
          result:        result,
        );
      } catch (_) {}
    }

    if (abandonedBy == state.opponentId) {
      // L'adversaire a abandonné → afficher overlay déconnexion
      emit(state.copyWith(
        opponentDisconnected: true,
        phase:      OnlineGamePhase.gameOver,
        winnerName: winnerName,
      ));
    } else {
      emit(state.copyWith(
        engine:     engine,
        phase:      OnlineGamePhase.gameOver,
        winnerName: winnerName,
      ));
    }
  }

  // ── Subscriptions Realtime ────────────────────────────────────

  void _subscribeToMoves(String gameId) {
    _movesSub?.cancel();
    _movesSub = _repo.watchMoves(gameId).listen((moveData) {
      final movingPlayerId = moveData['player_id'] as String?;
      // On ignore nos propres coups (echo Supabase)
      if (movingPlayerId != state.myPlayerId) {
        add(OnlineOpponentMoved(moveData));
      }
    });
  }

  void _subscribeToGameUpdates(String gameId) {
    _gameSub?.cancel();
    _gameSub = _repo.watchGame(gameId).listen((game) {
      add(OnlineGameUpdated(game));
    });
  }

  @override
  Future<void> close() {
    _gameSub?.cancel();
    _movesSub?.cancel();
    return super.close();
  }
}