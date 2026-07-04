import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/game_entities.dart';
import '../../domain/usecases/game_engine.dart';
import '../../domain/usecases/minimax_engine.dart';
import '../../domain/usecases/ai_difficulty.dart';
import 'package:dames_app/core/constants/game_constants.dart';

// ═══════════════════════════════════════════════════════════════
// EVENTS
// ═══════════════════════════════════════════════════════════════

abstract class GameEvent extends Equatable {
  @override List<Object?> get props => [];
}

class GameStarted extends GameEvent {
  final String player1Name;
  final String player2Name;
  final GameMode mode;
  final AiDifficulty aiDifficulty;

  /// true  = player1 joue les BLANCS (commence en premier)
  /// false = player1 joue les NOIRS
  ///
  /// En mode vsAI : player2 = l'IA. Si player1IsWhite == false,
  /// l'IA joue les blancs et démarre la partie.
  final bool player1IsWhite;

  GameStarted({
    required this.player1Name,
    required this.player2Name,
    required this.mode,
    this.aiDifficulty = AiDifficulty.medium,
    this.player1IsWhite = true,
  });

  @override
  List<Object?> get props =>
      [player1Name, player2Name, mode, aiDifficulty, player1IsWhite];
}

class PieceSelected extends GameEvent {
  final Position position;
  PieceSelected(this.position);
  @override List<Object?> get props => [position];
}

class MoveExecuted extends GameEvent {
  final Move move;
  MoveExecuted(this.move);
  @override List<Object?> get props => [move];
}

class AiMoveComputed extends GameEvent {
  final Move move;
  AiMoveComputed(this.move);
  @override List<Object?> get props => [move];
}

class GameRestarted extends GameEvent {}
class AnimationCompleted extends GameEvent {}

// ═══════════════════════════════════════════════════════════════
// STATE
// ═══════════════════════════════════════════════════════════════

enum GamePhase { idle, playing, aiThinking, animating, gameOver }

class GameState extends Equatable {
  final GameEngine? engine;
  final Position? selectedPosition;
  final List<Move> availableMoves;
  final GamePhase phase;
  final String? winnerName;
  final String player1Name;
  final String player2Name;
  final GameMode mode;
  final AiDifficulty aiDifficulty;
  final Move? lastMove;
  final String? aiThinkingMessage;

  /// true = player1 joue les blancs
  final bool player1IsWhite;

  const GameState({
    this.engine,
    this.selectedPosition,
    this.availableMoves = const [],
    this.phase = GamePhase.idle,
    this.winnerName,
    this.player1Name = 'Joueur 1',
    this.player2Name = 'Ordinateur',
    this.mode = GameMode.local,
    this.aiDifficulty = AiDifficulty.medium,
    this.lastMove,
    this.aiThinkingMessage,
    this.player1IsWhite = true,
  });

  GameState copyWith({
    GameEngine? engine,
    Position? selectedPosition,
    List<Move>? availableMoves,
    GamePhase? phase,
    String? winnerName,
    String? player1Name,
    String? player2Name,
    GameMode? mode,
    AiDifficulty? aiDifficulty,
    Move? lastMove,
    String? aiThinkingMessage,
    bool? player1IsWhite,
    bool clearSelected = false,
    bool clearWinner = false,
    bool clearLastMove = false,
    bool clearAiMessage = false,
  }) {
    return GameState(
      engine: engine ?? this.engine,
      selectedPosition:
          clearSelected ? null : (selectedPosition ?? this.selectedPosition),
      availableMoves: availableMoves ?? this.availableMoves,
      phase: phase ?? this.phase,
      winnerName: clearWinner ? null : (winnerName ?? this.winnerName),
      player1Name: player1Name ?? this.player1Name,
      player2Name: player2Name ?? this.player2Name,
      mode: mode ?? this.mode,
      aiDifficulty: aiDifficulty ?? this.aiDifficulty,
      lastMove: clearLastMove ? null : (lastMove ?? this.lastMove),
      aiThinkingMessage:
          clearAiMessage ? null : (aiThinkingMessage ?? this.aiThinkingMessage),
      player1IsWhite: player1IsWhite ?? this.player1IsWhite,
    );
  }

  bool get isWhiteTurn => engine?.currentPlayer == GameConstants.playerWhite;

  /// Nom du joueur dont c'est le tour, en tenant compte du choix de couleur
  String get currentPlayerName {
    final whiteName = player1IsWhite ? player1Name : player2Name;
    final blackName = player1IsWhite ? player2Name : player1Name;
    return isWhiteTurn ? whiteName : blackName;
  }

  /// true si player1 (l'humain en mode vsAI) joue les noirs
  bool get player1IsBlack => !player1IsWhite;

  /// En mode vsAI : est-ce le tour de l'IA ?
  /// L'IA joue toujours la couleur opposée à player1.
  bool get isAiTurn {
    if (mode != GameMode.vsAI) return false;
    final aiIsWhite = !player1IsWhite;
    return isWhiteTurn == aiIsWhite;
  }

  List<Position> get possibleDestinations =>
      availableMoves.map((m) => m.to).toList();

  @override
  List<Object?> get props => [
        // engine RETIRÉ intentionnellement (muté en place, cf. note historique)
        selectedPosition, availableMoves, phase, winnerName,
        player1Name, player2Name, mode, aiDifficulty, lastMove,
        aiThinkingMessage, player1IsWhite,
      ];
}

// ═══════════════════════════════════════════════════════════════
// BLOC
// ═══════════════════════════════════════════════════════════════

class GameBloc extends Bloc<GameEvent, GameState> {
  MinimaxEngine? _aiEngine;
  Timer? _aiDelayTimer;

  GameBloc() : super(const GameState()) {
    on<GameStarted>(_onGameStarted);
    on<PieceSelected>(_onPieceSelected);
    on<MoveExecuted>(_onMoveExecuted);
    on<AiMoveComputed>(_onAiMoveComputed);
    on<GameRestarted>(_onGameRestarted);
    on<AnimationCompleted>(_onAnimationCompleted);
  }

  // ── GameStarted ─────────────────────────────────────────────

  void _onGameStarted(GameStarted event, Emitter<GameState> emit) {
    _aiDelayTimer?.cancel();
    final engine = GameEngine.newGame();

    if (event.mode == GameMode.vsAI) {
      _aiEngine = MinimaxEngine(difficulty: event.aiDifficulty);
    }

    emit(state.copyWith(
      engine: engine,
      player1Name: event.player1Name,
      player2Name: event.player2Name,
      mode: event.mode,
      aiDifficulty: event.aiDifficulty,
      player1IsWhite: event.player1IsWhite,
      phase: GamePhase.playing,
      availableMoves: const [],
      clearSelected: true,
      clearWinner: true,
      clearLastMove: true,
      clearAiMessage: true,
    ));

    // ── Cas spécial : player1 a choisi NOIR en mode vsAI ──
    // Les blancs commencent toujours. Si l'IA est blanche,
    // c'est à elle de jouer le tout premier coup.
    if (event.mode == GameMode.vsAI && !event.player1IsWhite) {
      _triggerAiMove(engine, emit);
    }
  }

  // ── PieceSelected ───────────────────────────────────────────

  void _onPieceSelected(PieceSelected event, Emitter<GameState> emit) {
    final engine = state.engine;
    if (engine == null) return;
    if (state.phase != GamePhase.playing) return;
    if (state.isAiTurn) return;

    final pos   = event.position;
    final piece = engine.board[pos.row][pos.col];

    debugPrint(
        'PIECE_SELECTED: pos=$pos owner=${piece.owner} currentPlayer=${engine.currentPlayer} isEmpty=${piece.isEmpty}');

    // Tap sur une destination possible → exécuter le move
    if (state.selectedPosition != null &&
        state.possibleDestinations.contains(pos)) {
      final move = state.availableMoves.firstWhere((m) => m.to == pos);
      debugPrint('MOVE_REQUESTED: $move');
      add(MoveExecuted(move));
      return;
    }

    // Sélectionner sa propre pièce
    if (!piece.isEmpty && piece.owner == engine.currentPlayer) {
      final allValid      = engine.getValidMoves();
      final validFromThis = allValid.where((m) => m.from == pos).toList();

      debugPrint('VALID_MOVES from $pos: ${validFromThis.length}');

      if (validFromThis.isNotEmpty) {
        emit(state.copyWith(
            selectedPosition: pos, availableMoves: validFromThis));
      } else {
        emit(state.copyWith(clearSelected: true, availableMoves: const []));
      }
    } else {
      emit(state.copyWith(clearSelected: true, availableMoves: const []));
    }
  }

  // ── MoveExecuted (coup humain) ────────────────────────────────

  Future<void> _onMoveExecuted(
      MoveExecuted event, Emitter<GameState> emit) async {
    final engine = state.engine;
    if (engine == null) return;

    final success = engine.applyMove(event.move);
    debugPrint(
        'MOVE_APPLIED: success=$success gameStatus=${engine.gameStatus}');
    if (!success) return;

    if (engine.isGameOver) {
      _handleGameOver(engine, event.move, emit);
      return;
    }

    emit(state.copyWith(
      engine: engine,
      phase: GamePhase.playing,
      lastMove: event.move,
      clearSelected: true,
      availableMoves: const [],
    ));

    // Déclencher l'IA si c'est maintenant son tour
    // (couleur de l'IA = opposée à player1IsWhite)
    if (state.mode == GameMode.vsAI && state.isAiTurn) {
      _triggerAiMove(engine, emit);
    }
  }

  // ── AI ──────────────────────────────────────────────────────

  void _triggerAiMove(GameEngine engine, Emitter<GameState> emit) {
    final difficulty = state.aiDifficulty;
    emit(state.copyWith(
      phase: GamePhase.aiThinking,
      aiThinkingMessage: _getThinkingMessage(difficulty),
    ));

    _aiDelayTimer = Timer(
      Duration(milliseconds: difficulty.thinkingDelayMs),
      () => _computeAiMove(engine),
    );
  }

  Future<void> _computeAiMove(GameEngine engine) async {
    final aiEngine = _aiEngine;
    if (aiEngine == null) return;
    final move = await aiEngine.findBestMove(engine);
    if (move != null) add(AiMoveComputed(move));
  }

  Future<void> _onAiMoveComputed(
      AiMoveComputed event, Emitter<GameState> emit) async {
    final engine = state.engine;
    if (engine == null) return;

    final success = engine.applyMove(event.move);
    if (!success) return;

    if (engine.isGameOver) {
      _handleGameOver(engine, event.move, emit);
      return;
    }

    emit(state.copyWith(
      engine: engine,
      phase: GamePhase.playing,
      lastMove: event.move,
      clearSelected: true,
      availableMoves: const [],
      clearAiMessage: true,
    ));
  }

  // ── Game Over ───────────────────────────────────────────────

  void _handleGameOver(
      GameEngine engine, Move lastMove, Emitter<GameState> emit) {
    String? winner;

    if (engine.gameStatus == GameConstants.resultWhiteWins) {
      winner = state.player1IsWhite ? state.player1Name : state.player2Name;
    } else if (engine.gameStatus == GameConstants.resultBlackWins) {
      winner = state.player1IsWhite ? state.player2Name : state.player1Name;
    }

    emit(state.copyWith(
      engine: engine,
      phase: GamePhase.animating,
      winnerName: winner,
      lastMove: lastMove,
      clearSelected: true,
      availableMoves: const [],
      clearAiMessage: true,
    ));
  }

  // ── Restart ─────────────────────────────────────────────────

  void _onGameRestarted(GameRestarted event, Emitter<GameState> emit) {
    add(GameStarted(
      player1Name: state.player1Name,
      player2Name: state.player2Name,
      mode: state.mode,
      aiDifficulty: state.aiDifficulty,
      player1IsWhite: state.player1IsWhite,
    ));
  }

  void _onAnimationCompleted(
      AnimationCompleted event, Emitter<GameState> emit) {
    emit(state.copyWith(phase: GamePhase.gameOver));
  }

  // ── Helpers ─────────────────────────────────────────────────

  String _getThinkingMessage(AiDifficulty diff) {
    switch (diff) {
      case AiDifficulty.easy:   return 'Réflexion...';
      case AiDifficulty.medium: return 'Calcul en cours...';
      case AiDifficulty.hard:   return 'Analyse approfondie...';
    }
  }

  @override
  Future<void> close() {
    _aiDelayTimer?.cancel();
    return super.close();
  }
}