import '../../../../core/constants/game_constants.dart';
import '../entities/game_entities.dart';
import 'game_engine.dart';

/// Heuristic board evaluator for French checkers.
/// Positive score = advantage for BLACK (AI), Negative = advantage for WHITE (human).
/// 
/// Evaluation factors:
/// 1. Material count (pawns & kings)
/// 2. King promotion proximity
/// 3. Center control
/// 4. Back-row defense
/// 5. Piece mobility
/// 6. King vs pawn advantage
class BoardEvaluator {
  // ── Material values ─────────────────────────────────────────
  static const int _pawnValue = 100;
  static const int _kingValue = 280; // Kings are ~2.8x more valuable

  // ── Positional bonuses ──────────────────────────────────────
  static const int _centerBonus       = 8;
  static const int _backRowBonus      = 12;
  static const int _promotionRowBonus = 5;
  static const int _mobilityBonus     = 3;
  static const int _safeEdgeBonus     = 4;

  // Center squares (rows 3-6, cols 2-7)
  static bool _isCenter(int row, int col) =>
      row >= 3 && row <= 6 && col >= 2 && col <= 7;

  // Strong center (rows 4-5, cols 3-6)
  static bool _isStrongCenter(int row, int col) =>
      row >= 4 && row <= 5 && col >= 3 && col <= 6;

  // Safe edge squares (col 0 or col 9)
  static bool _isSafeEdge(int col) => col == 0 || col == 9;

  /// Evaluate the board from BLACK's perspective.
  /// Call with negation for WHITE's perspective.
  static int evaluate(GameEngine engine) {
    if (engine.gameStatus == GameConstants.resultBlackWins) return 100000;
    if (engine.gameStatus == GameConstants.resultWhiteWins) return -100000;
    if (engine.gameStatus == GameConstants.resultDraw) return 0;

    int score = 0;
    int whiteMobility = 0;
    int blackMobility = 0;

    for (int row = 0; row < 10; row++) {
      for (int col = 0; col < 10; col++) {
        final piece = engine.board[row][col];
        if (piece == null || piece.isEmpty) continue;

        final isBlack = piece?.isBlack ?? false;
        final sign = isBlack ? 1 : -1;

        // ── Material ─────────────────────────────────────────
        final materialValue = piece.isKing ? _kingValue : _pawnValue;
        score += sign * materialValue;

        // ── King bonus ───────────────────────────────────────
        if (piece.isKing) {
          // Kings are more valuable in center
          if (_isStrongCenter(row, col)) score += sign * (_centerBonus * 2);
          else if (_isCenter(row, col)) score += sign * _centerBonus;
          // Penalize kings on back row (wasted)
          if ((isBlack && row == 9) || (!isBlack && row == 0)) {
            score -= sign * 15;
          }
        } else {
          // ── Pawn positional bonuses ──────────────────────
          // Center control
          if (_isStrongCenter(row, col)) score += sign * _centerBonus;
          else if (_isCenter(row, col)) score += sign * (_centerBonus ~/ 2);

          // Back row defense (own back row)
          if ((isBlack && row == 0) || (!isBlack && row == 9)) {
            score += sign * _backRowBonus;
          }

          // Promotion proximity
          final promotionProximity = isBlack
              ? row // closer to row 9
              : (9 - row); // closer to row 0
          score += sign * (promotionProximity * _promotionRowBonus ~/ 9);

          // Safe edge
          if (_isSafeEdge(col)) score += sign * _safeEdgeBonus;

          // Triangle formation bonus (top 3 rows for black, bottom 3 for white)
          if (isBlack && row <= 2) score += sign * 6;
          if (!isBlack && row >= 7) score += sign * 6;
        }
      }
    }

    // ── Mobility ────────────────────────────────────────────
    // Count available moves for each side
    final savedPlayer = engine.currentPlayer;

    // We can't easily switch players in the engine without making a move,
    // so we approximate mobility by counting pieces on the board
    // (more pieces generally = more mobility)
    score += sign_mobility(engine.blackPieceCount, engine.whitePieceCount);

    // ── Endgame adjustments ─────────────────────────────────
    // Encourage piece exchange when winning
    final blackTotal = engine.blackPieceCount;
    final whiteTotal = engine.whitePieceCount;
    if (blackTotal > whiteTotal) {
      // Black is winning material-wise — encourage exchanges
      score += (blackTotal - whiteTotal) * 15;
    } else if (whiteTotal > blackTotal) {
      score -= (whiteTotal - blackTotal) * 15;
    }

    return score;
  }

  static int sign_mobility(int blackPieces, int whitePieces) {
    // Simple mobility approximation
    return (blackPieces - whitePieces) * _mobilityBonus;
  }
}
