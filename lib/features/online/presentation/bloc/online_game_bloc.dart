import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/online_game.dart';
import '../../domain/repositories/online_game_repository.dart';
import '../../../game/domain/entities/game_entities.dart';
import '../../../game/domain/usecases/game_engine.dart';
import '../../../../core/constants/game_constants.dart';

// ─── EVENTS ────────────────────────────────────────────────────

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
    required this.game, required this.myPlayerId, required this.myUsername,
    required this.opponentUsername, required this.iAmWhite,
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

class OnlineGameAbandoned extends OnlineGameEvent {}

// ─── STATE ─────────────────────────────────────────────────────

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
  String get currentPlayerName => iAmWhite
      ? (engine?.currentPlayer == GameConstants.playerWhite ? myUsername : opponentUsername)
      : (engine?.currentPlayer == GameConstants.playerBlack ? myUsername : opponentUsername);

  List<Position> get possibleDestinations => availableMoves.map((m) => m.to).toList();

  OnlineGameState copyWith({
    GameEngine? engine, OnlineGame? onlineGame, OnlineGamePhase? phase,
    Position? selectedPosition, List<Move>? availableMoves, Move? lastMove,
    String? myPlayerId, String? myUsername, String? opponentUsername,
    bool? iAmWhite, String? winnerName, String? errorMessage, bool? opponentDisconnected,
    bool clearSelected = false, bool clearError = false,
  }) => OnlineGameState(
    engine: engine ?? this.engine,
    onlineGame: onlineGame ?? this.onlineGame,
    phase: phase ?? this.phase,
    selectedPosition: clearSelected ? null : selectedPosition ?? this.selectedPosition,
    availableMoves: availableMoves ?? this.availableMoves,
    lastMove: lastMove ?? this.lastMove,
    myPlayerId: myPlayerId ?? this.myPlayerId,
    myUsername: myUsername ?? this.myUsername,
    opponentUsername: opponentUsername ?? this.opponentUsername,
    iAmWhite: iAmWhite ?? this.iAmWhite,
    winnerName: winnerName ?? this.winnerName,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    opponentDisconnected: opponentDisconnected ?? this.opponentDisconnected,
  );

  @override
  List<Object?> get props => [
    engine, onlineGame, phase, selectedPosition,
    availableMoves, lastMove, myPlayerId, iAmWhite, winnerName, errorMessage,
  ];
}

// ─── BLOC ──────────────────────────────────────────────────────

class OnlineGameBloc extends Bloc<OnlineGameEvent, OnlineGameState> {
  final OnlineGameRepository _repo;
  StreamSubscription<OnlineGame>? _gameSub;
  StreamSubscription<Map<String, dynamic>>? _movesSub;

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

  void _onInitialized(OnlineGameInitialized event, Emitter<OnlineGameState> emit) {
    final engine = GameEngine.newGame();
    // If there's already a board state (rejoining), restore it
    if (event.game.boardState != null) {
      // Board restoration would happen here in a full implementation
    }

    final myTurn = event.iAmWhite
        ? engine.currentPlayer == GameConstants.playerWhite
        : engine.currentPlayer == GameConstants.playerBlack;

    emit(state.copyWith(
      engine: engine,
      onlineGame: event.game,
      phase: myTurn ? OnlineGamePhase.myTurn : OnlineGamePhase.opponentTurn,
      myPlayerId: event.myPlayerId,
      myUsername: event.myUsername,
      opponentUsername: event.opponentUsername,
      iAmWhite: event.iAmWhite,
    ));

    // Subscribe to opponent moves
    _subscribeToMoves(event.game.id);
    _subscribeToGameUpdates(event.game.id);
  }

  void _subscribeToMoves(String gameId) {
    _movesSub?.cancel();
    _movesSub = _repo.watchMoves(gameId).listen((moveData) {
      // Only process opponent's moves (ignore our own echoes)
      final movingPlayerId = moveData['player_id'] as String?;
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

  void _onPieceSelected(OnlinePieceSelected event, Emitter<OnlineGameState> emit) {
    final engine = state.engine;
    if (engine == null || !state.isMyTurn) return;

    final pos = event.position;
    final piece = engine.board[pos.row][pos.col];

    // Tap on possible destination → execute move
    if (state.selectedPosition != null && state.possibleDestinations.contains(pos)) {
      final move = state.availableMoves.firstWhere((m) => m.to == pos);
      add(OnlineMoveRequested(move));
      return;
    }

    // Select own piece
    final myPlayer = state.iAmWhite ? GameConstants.playerWhite : GameConstants.playerBlack;
    if (!piece.isEmpty && piece.player == myPlayer && piece.player == engine.currentPlayer) {
      final allValid = engine.getValidMoves();
      final validFromThis = allValid.where((m) => m.from == pos).toList();
      if (validFromThis.isNotEmpty) {
        emit(state.copyWith(selectedPosition: pos, availableMoves: validFromThis));
      } else {
        emit(state.copyWith(clearSelected: true, availableMoves: []));
      }
    } else {
      emit(state.copyWith(clearSelected: true, availableMoves: []));
    }
  }

  Future<void> _onMoveRequested(OnlineMoveRequested event, Emitter<OnlineGameState> emit) async {
    final engine = state.engine;
    final game = state.onlineGame;
    if (engine == null || game == null) return;

    emit(state.copyWith(phase: OnlineGamePhase.submitting, clearSelected: true, availableMoves: []));

    // Apply locally first (optimistic update)
    final success = engine.applyMove(event.move);
    if (!success) {
      emit(state.copyWith(phase: OnlineGamePhase.myTurn));
      return;
    }

    // Submit to Supabase
    try {
      await _repo.submitMove(
        gameId: game.id,
        playerId: state.myPlayerId,
        move: event.move,
        engine: engine,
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
      await _handleGameOver(engine, emit);
      return;
    }

    emit(state.copyWith(
      engine: engine,
      phase: OnlineGamePhase.opponentTurn,
      lastMove: event.move,
      clearError: true,
    ));
  }

  void _onOpponentMoved(OnlineOpponentMoved event, Emitter<OnlineGameState> emit) {
    final engine = state.engine;
    if (engine == null) return;

    final data = event.moveData;
    final from = Position(data['from_row'] as int, data['from_col'] as int);
    final to   = Position(data['to_row']   as int, data['to_col']   as int);

    // Parse captures
    final capturesRaw = data['captures'];
    List<Position> captures = [];
    if (capturesRaw is List) {
      captures = capturesRaw
          .map((c) => Position(c['row'] as int, c['col'] as int))
          .toList();
    }

    final move = Move(from: from, to: to, captures: captures);
    final success = engine.applyMove(move);

    if (!success) return; // Desync — would need re-sync logic

    if (engine.isGameOver) {
      _handleGameOver(engine, emit);
      return;
    }

    emit(state.copyWith(
      engine: engine,
      phase: OnlineGamePhase.myTurn,
      lastMove: move,
      clearSelected: true,
      availableMoves: [],
    ));
  }

  Future<void> _handleGameOver(GameEngine engine, Emitter<OnlineGameState> emit) async {
    final game = state.onlineGame;
    if (game == null) return;

    String? winnerId;
    String? winnerName;

    if (engine.gameStatus == GameConstants.resultWhiteWins) {
      winnerId   = state.iAmWhite ? state.myPlayerId : null;
      winnerName = state.iAmWhite ? state.myUsername : state.opponentUsername;
    } else if (engine.gameStatus == GameConstants.resultBlackWins) {
      winnerId   = !state.iAmWhite ? state.myPlayerId : null;
      winnerName = !state.iAmWhite ? state.myUsername : state.opponentUsername;
    }

    // Only the white player finalizes (to avoid double-write)
    if (state.iAmWhite) {
      try {
        await _repo.finalizeGame(
          gameId:        game.id,
          winnerId:      winnerId,
          whitePlayerId: state.iAmWhite ? state.myPlayerId : game.playerBlackId ?? '',
          blackPlayerId: !state.iAmWhite ? state.myPlayerId : game.playerWhiteId ?? '',
          result:        engine.gameStatus,
        );
      } catch (_) {}
    }

    emit(state.copyWith(
      engine: engine,
      phase: OnlineGamePhase.gameOver,
      winnerName: winnerName,
    ));
  }

  void _onGameUpdated(OnlineGameUpdated event, Emitter<OnlineGameState> emit) {
    if (event.game.status == OnlineGameStatus.abandoned) {
      emit(state.copyWith(
        opponentDisconnected: true,
        phase: OnlineGamePhase.gameOver,
      ));
    }
  }

  void _onAbandoned(OnlineGameAbandoned event, Emitter<OnlineGameState> emit) async {
    final game = state.onlineGame;
    if (game != null) {
      await _repo.abandonGame(game.id);
    }
  }

  @override
  Future<void> close() {
    _gameSub?.cancel();
    _movesSub?.cancel();
    return super.close();
  }
}
