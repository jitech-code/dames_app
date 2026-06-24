import 'dart:math';
import '../../../../core/constants/game_constants.dart';
import '../entities/game_entities.dart';
import 'game_engine.dart';
import 'board_evaluator.dart';
import 'ai_difficulty.dart';

/// Minimax algorithm with Alpha-Beta pruning for French checkers.
///
/// AI plays as BLACK (player 2).
/// Maximizing node = BLACK's turn (AI wants to maximize score).
/// Minimizing node = WHITE's turn (AI wants to minimize score).
///
/// Alpha-Beta pruning dramatically reduces the search space:
/// - Depth 2: ~instant
/// - Depth 5: < 1 second on most boards
/// - Depth 8: 1-3 seconds in complex positions
class MinimaxEngine {
  final AiDifficulty difficulty;
  final Random _random = Random();

  // Transposition table for caching evaluated positions
  final Map<String, _TTEntry> _transpositionTable = {};
  static const int _ttMaxSize = 50000;

  int _nodesEvaluated = 0;
  int _prunings = 0;

  MinimaxEngine({required this.difficulty});

  /// Find the best move for the AI (BLACK player).
  /// Returns null if no moves available (game over).
  Future<Move?> findBestMove(GameEngine engine) async {
    _nodesEvaluated = 0;
    _prunings = 0;
    _transpositionTable.clear();

    final moves = engine.getValidMoves();
    if (moves.isEmpty) return null;
    if (moves.length == 1) return moves.first; // No choice

    // Easy mode: sometimes pick a random move
    if (difficulty.randomness > 0 && _random.nextDouble() < difficulty.randomness) {
      return moves[_random.nextInt(moves.length)];
    }

    // Iterative deepening for better move ordering at deeper depths
    Move? bestMove;
    if (difficulty.depth >= 6) {
      bestMove = await _iterativeDeepening(engine, moves);
    } else {
      bestMove = _minimaxRoot(engine, moves);
    }

    return bestMove ?? moves.first;
  }

  /// Iterative deepening: search shallower depths first, use results
  /// to order moves for deeper search (improves alpha-beta efficiency)
  Future<Move?> _iterativeDeepening(GameEngine engine, List<Move> moves) async {
    Move? bestMove;
    List<Move> orderedMoves = List.from(moves);

    for (int d = 2; d <= difficulty.depth; d += 2) {
      final result = _minimaxRootWithOrdering(engine, orderedMoves, d);
      if (result.move != null) {
        bestMove = result.move;
        // Put best move first for next iteration
        orderedMoves.remove(bestMove);
        orderedMoves.insert(0, bestMove!);
      }
      // Yield to event loop to keep UI responsive
      await Future.delayed(Duration.zero);
    }
    return bestMove;
  }

  Move? _minimaxRoot(GameEngine engine, List<Move> moves) {
    return _minimaxRootWithOrdering(engine, moves, difficulty.depth).move;
  }

  _SearchResult _minimaxRootWithOrdering(
      GameEngine engine, List<Move> moves, int depth) {
    int bestScore = -999999;
    Move? bestMove;
    int alpha = -999999;
    const int beta = 999999;

    // Move ordering: captures first, then center moves
    final orderedMoves = _orderMoves(moves);

    for (final move in orderedMoves) {
      final cloned = _cloneEngine(engine);
      cloned.applyMove(move);

      final score = _minimax(
        cloned,
        depth - 1,
        alpha,
        beta,
        false, // next is minimizing (WHITE's turn)
      );

      if (score > bestScore) {
        bestScore = score;
        bestMove = move;
      }
      alpha = max(alpha, bestScore);
    }

    return _SearchResult(bestMove, bestScore);
  }

  int _minimax(
    GameEngine engine,
    int depth,
    int alpha,
    int beta,
    bool isMaximizing,
  ) {
    _nodesEvaluated++;

    // Terminal conditions
    if (depth == 0 || engine.isGameOver) {
      return _quiescenceSearch(engine, alpha, beta, isMaximizing, 2);
    }

    // Transposition table lookup
    final key = _boardKey(engine, isMaximizing);
    final ttEntry = _transpositionTable[key];
    if (ttEntry != null && ttEntry.depth >= depth) {
      return ttEntry.score;
    }

    final moves = engine.getValidMoves();
    if (moves.isEmpty) {
      return BoardEvaluator.evaluate(engine);
    }

    final orderedMoves = _orderMoves(moves);
    int score;

    if (isMaximizing) {
      // BLACK's turn — maximize
      score = -999999;
      for (final move in orderedMoves) {
        final cloned = _cloneEngine(engine);
        cloned.applyMove(move);
        final childScore = _minimax(cloned, depth - 1, alpha, beta, false);
        score = max(score, childScore);
        alpha = max(alpha, score);
        if (beta <= alpha) {
          _prunings++;
          break; // Beta cutoff
        }
      }
    } else {
      // WHITE's turn — minimize
      score = 999999;
      for (final move in orderedMoves) {
        final cloned = _cloneEngine(engine);
        cloned.applyMove(move);
        final childScore = _minimax(cloned, depth - 1, alpha, beta, true);
        score = min(score, childScore);
        beta = min(beta, score);
        if (beta <= alpha) {
          _prunings++;
          break; // Alpha cutoff
        }
      }
    }

    // Store in transposition table
    if (_transpositionTable.length < _ttMaxSize) {
      _transpositionTable[key] = _TTEntry(score: score, depth: depth);
    }

    return score;
  }

  /// Quiescence search: continue evaluating capture sequences
  /// to avoid the "horizon effect" (stopping at a bad moment)
  int _quiescenceSearch(
    GameEngine engine,
    int alpha,
    int beta,
    bool isMaximizing,
    int depth,
  ) {
    final standPat = BoardEvaluator.evaluate(engine);

    if (depth == 0 || engine.isGameOver) return standPat;

    if (isMaximizing) {
      if (standPat >= beta) return beta;
      if (standPat > alpha) alpha = standPat;

      // Only explore capture moves
      final captures = engine.getValidMoves().where((m) => m.isCapture).toList();
      for (final move in captures) {
        final cloned = _cloneEngine(engine);
        cloned.applyMove(move);
        final score = _quiescenceSearch(cloned, alpha, beta, false, depth - 1);
        if (score >= beta) return beta;
        if (score > alpha) alpha = score;
      }
      return alpha;
    } else {
      if (standPat <= alpha) return alpha;
      if (standPat < beta) beta = standPat;

      final captures = engine.getValidMoves().where((m) => m.isCapture).toList();
      for (final move in captures) {
        final cloned = _cloneEngine(engine);
        cloned.applyMove(move);
        final score = _quiescenceSearch(cloned, alpha, beta, true, depth - 1);
        if (score <= alpha) return alpha;
        if (score < beta) beta = score;
      }
      return beta;
    }
  }

  /// Move ordering heuristic: evaluate captures first, then center moves.
  /// Better ordering → more alpha-beta cutoffs → faster search.
  List<Move> _orderMoves(List<Move> moves) {
    return List.from(moves)
      ..sort((a, b) {
        // Multi-captures first
        final captureDiff = b.captures.length.compareTo(a.captures.length);
        if (captureDiff != 0) return captureDiff;
        // Then moves toward center
        final aCenterScore = _centerScore(a.to);
        final bCenterScore = _centerScore(b.to);
        return bCenterScore.compareTo(aCenterScore);
      });
  }

  int _centerScore(Position pos) {
    // Distance to center (4.5, 4.5) — lower distance = higher score
    final dr = (pos.row - 4.5).abs();
    final dc = (pos.col - 4.5).abs();
    return (10 - (dr + dc)).round();
  }

  /// Deep clone of a GameEngine for simulation
  GameEngine _cloneEngine(GameEngine source) {
    final clonedBoard = source.board
        .map((row) => List<Piece>.from(row))
        .toList();

    return GameEngine.cloned(
      board: clonedBoard,
      currentPlayer: source.currentPlayer,
      gameStatus: source.gameStatus,
      moveHistory: List.from(source.moveHistory),
      whitePieceCount: source.whitePieceCount,
      blackPieceCount: source.blackPieceCount,
      movesWithoutCapture: source.movesWithoutCapture,
    );
  }

  /// Generate a compact board key for the transposition table
  String _boardKey(GameEngine engine, bool isMaximizing) {
    final sb = StringBuffer();
    for (int r = 0; r < 10; r++) {
      for (int c = 0; c < 10; c++) {
        sb.write(engine.board[r][c].type);
      }
    }
    sb.write(isMaximizing ? 'M' : 'N');
    return sb.toString();
  }

  // Debug stats
  int get nodesEvaluated => _nodesEvaluated;
  int get prunings => _prunings;
}

class _SearchResult {
  final Move? move;
  final int score;
  const _SearchResult(this.move, this.score);
}

class _TTEntry {
  final int score;
  final int depth;
  const _TTEntry({required this.score, required this.depth});
}
