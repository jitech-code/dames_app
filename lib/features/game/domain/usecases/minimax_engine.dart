import 'dart:math';
import '../../../../core/constants/game_constants.dart';
import '../entities/game_entities.dart';
import 'game_engine.dart';
import 'board_evaluator.dart';
import 'ai_difficulty.dart';

/// Moteur Minimax avec élagage Alpha-Bêta pour les dames françaises.
///
/// L'IA joue toujours NOIR (player 2).
/// Nœud maximisant = tour de NOIR   (veut maximiser le score).
/// Nœud minimisant = tour de BLANC  (veut minimiser le score).
class MinimaxEngine {
  final AiDifficulty difficulty;
  final Random _random = Random();

  // Cache de positions déjà évaluées
  final Map<String, _TTEntry> _transpositionTable = {};
  static const int _ttMaxSize = 50000;

  int _nodesEvaluated = 0;
  int _prunings       = 0;

  MinimaxEngine({required this.difficulty});

  // ── Point d'entrée public ────────────────────────────────────

  /// Retourne le meilleur coup pour l'IA (NOIR).
  /// Retourne null si aucun coup disponible (fin de partie).
  Future<Move?> findBestMove(GameEngine engine) async {
    _nodesEvaluated = 0;
    _prunings       = 0;
    _transpositionTable.clear();

    final moves = engine.getValidMoves();
    if (moves.isEmpty) return null;
    if (moves.length == 1) return moves.first;

    // Mode FACILE : coup aléatoire selon probabilité
    if (difficulty.randomness > 0 &&
        _random.nextDouble() < difficulty.randomness) {
      return moves[_random.nextInt(moves.length)];
    }

    Move? bestMove;
    if (difficulty.depth >= 6) {
      bestMove = await _iterativeDeepening(engine, moves);
    } else {
      bestMove = _minimaxRoot(engine, moves);
    }

    return bestMove ?? moves.first;
  }

  // ── Approfondissement itératif ───────────────────────────────

  Future<Move?> _iterativeDeepening(GameEngine engine, List<Move> moves) async {
    Move? bestMove;
    List<Move> orderedMoves = List.from(moves);

    for (int d = 2; d <= difficulty.depth; d += 2) {
      final result = _minimaxRootWithOrdering(engine, orderedMoves, d);
      if (result.move != null) {
        bestMove = result.move;
        orderedMoves.remove(bestMove);
        orderedMoves.insert(0, bestMove!);
      }
      await Future.delayed(Duration.zero); // garde l'UI réactive
    }
    return bestMove;
  }

  Move? _minimaxRoot(GameEngine engine, List<Move> moves) =>
      _minimaxRootWithOrdering(engine, moves, difficulty.depth).move;

  _SearchResult _minimaxRootWithOrdering(
    GameEngine engine,
    List<Move> moves,
    int depth,
  ) {
    int bestScore = -999999;
    Move? bestMove;
    int alpha = -999999;
    const int beta = 999999;

    final orderedMoves = _orderMoves(moves);

    for (final move in orderedMoves) {
      final cloned = _cloneEngine(engine);
      cloned.applyMove(move);

      final score = _minimax(
        cloned,
        depth - 1,
        alpha,
        beta,
        false, // prochain tour = BLANC (minimisant)
      );

      if (score > bestScore) {
        bestScore = score;
        bestMove  = move;
      }
      alpha = max(alpha, bestScore);
    }

    return _SearchResult(bestMove, bestScore);
  }

  // ── Minimax récursif ─────────────────────────────────────────

  int _minimax(GameEngine engine, int depth, int alpha, int beta, bool isMaximizing) {
    _nodesEvaluated++;

    if (depth == 0 || engine.isGameOver) {
      return _quiescenceSearch(
        engine, alpha, beta, isMaximizing, difficulty.quiescenceDepth,
      );
    }

    // ── Transposition table ──────────────────────────────────
    // FIX : la clé inclut maintenant le owner de chaque pièce
    final key = _boardKey(engine, isMaximizing);
    final ttEntry = _transpositionTable[key];
    if (ttEntry != null && ttEntry.depth >= depth) {
      return ttEntry.score;
    }

    final moves = engine.getValidMoves();
    if (moves.isEmpty) return BoardEvaluator.evaluate(engine);

    final orderedMoves = _orderMoves(moves);
    int score;

    if (isMaximizing) {
      // NOIR — maximise
      score = -999999;
      for (final move in orderedMoves) {
        final cloned = _cloneEngine(engine);
        cloned.applyMove(move);
        final childScore = _minimax(cloned, depth - 1, alpha, beta, false);
        score = max(score, childScore);
        alpha = max(alpha, score);
        if (beta <= alpha) { _prunings++; break; }
      }
    } else {
      // BLANC — minimise
      score = 999999;
      for (final move in orderedMoves) {
        final cloned = _cloneEngine(engine);
        cloned.applyMove(move);
        final childScore = _minimax(cloned, depth - 1, alpha, beta, true);
        score = min(score, childScore);
        beta = min(beta, score);
        if (beta <= alpha) { _prunings++; break; }
      }
    }

    if (_transpositionTable.length < _ttMaxSize) {
      _transpositionTable[key] = _TTEntry(score: score, depth: depth);
    }

    return score;
  }

  // ── Recherche de quiescence ──────────────────────────────────
  // Continue d'explorer les captures pour éviter l'effet d'horizon.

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

      for (final move in engine.getValidMoves().where((m) => m.isCapture)) {
        final cloned = _cloneEngine(engine);
        cloned.applyMove(move);
        final score = _quiescenceSearch(cloned, alpha, beta, false, depth - 1);
        if (score >= beta) return beta;
        if (score > alpha) alpha = score;
      }
      return alpha;
    } else {
      if (standPat <= alpha) return alpha;
      if (standPat < beta)  beta  = standPat;

      for (final move in engine.getValidMoves().where((m) => m.isCapture)) {
        final cloned = _cloneEngine(engine);
        cloned.applyMove(move);
        final score = _quiescenceSearch(cloned, alpha, beta, true, depth - 1);
        if (score <= alpha) return alpha;
        if (score < beta)  beta  = score;
      }
      return beta;
    }
  }

  // ── Ordonnancement des coups ─────────────────────────────────
  // Captures multiples d'abord → plus d'élagages Alpha-Bêta.

  List<Move> _orderMoves(List<Move> moves) {
    return List.from(moves)
      ..sort((a, b) {
        // 1. Captures multiples en premier
        final capDiff = b.captures.length.compareTo(a.captures.length);
        if (capDiff != 0) return capDiff;
        // 2. Puis moves vers le centre
        return _centerScore(b.to).compareTo(_centerScore(a.to));
      });
  }

  int _centerScore(Position pos) {
    final dr = (pos.row - 4.5).abs();
    final dc = (pos.col - 4.5).abs();
    return (10 - (dr + dc)).round();
  }

  // ── Clone de l'engine ────────────────────────────────────────

  GameEngine _cloneEngine(GameEngine source) {
    final clonedBoard = source.board
        .map((row) => List<Piece>.from(row))
        .toList();

    return GameEngine.cloned(
      board:               clonedBoard,
      currentPlayer:       source.currentPlayer,
      gameStatus:          source.gameStatus,
      moveHistory:         List.from(source.moveHistory),
      whitePieceCount:     source.whitePieceCount,
      blackPieceCount:     source.blackPieceCount,
      movesWithoutCapture: source.movesWithoutCapture,
    );
  }

  // ── Clé de transposition ─────────────────────────────────────
  //
  // CORRECTION CRITIQUE : encode owner + type pour chaque case.
  // Avant : seul `.type` était encodé → blanc et noir identiques
  //         → le cache retournait des valeurs erronées pour toutes
  //            les positions → l'IA choisissait toujours le même coup.
  //
  // Encoding : 0=vide · 1=pion blanc · 2=pion noir · 3=dame blanche · 4=dame noire
  //
  String _boardKey(GameEngine engine, bool isMaximizing) {
    final buf = StringBuffer();
    for (int r = 0; r < 10; r++) {
      for (int c = 0; c < 10; c++) {
        final p = engine.board[r][c];
        if (p.isEmpty)           buf.write('0');
        else if (p.isWhite && p.isPawn) buf.write('1');
        else if (p.isBlack && p.isPawn) buf.write('2');
        else if (p.isWhite && p.isKing) buf.write('3');
        else                     buf.write('4');
      }
    }
    buf.write(isMaximizing ? 'M' : 'N');
    return buf.toString();
  }

  // Debug
  int get nodesEvaluated => _nodesEvaluated;
  int get prunings       => _prunings;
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