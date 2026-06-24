// ════════════════════════════════════════════════════
// ENUMS
// ════════════════════════════════════════════════════
enum PieceType  { pawn, king }
enum Player     { player1, player2, none }
enum GameResult { player1Wins, player2Wins, draw, ongoing }
enum GameMode   { local, vsAI, online }

// ════════════════════════════════════════════════════
// GameConstants
// ════════════════════════════════════════════════════
class GameConstants {
  GameConstants._();

  // ── Plateau ───────────────────────────────────────
  static const int boardSize = 10;

  // ── Joueurs ───────────────────────────────────────
  // Type Player (enum) — cohérent avec GameEngine.currentPlayer
  static const Player playerWhite = Player.player1;
  static const Player playerBlack = Player.player2;

  // ── Résultats ─────────────────────────────────────
  static const String resultInProgress = 'in_progress';
  static const String resultDraw       = 'draw';
  static const String resultWhiteWins  = 'white_wins';
  static const String resultBlackWins  = 'black_wins';

  // ── Types de pièces ───────────────────────────────
  static const PieceType blackPawn = PieceType.pawn;
  static const PieceType whitePawn = PieceType.pawn;
  static const PieceType blackKing = PieceType.king;
  static const PieceType whiteKing = PieceType.king;

  // ── Valeurs IA ────────────────────────────────────
  static const int pawnValue = 100;
  static const int kingValue = 280;
  static const int winScore  = 100000;
  static const int loseScore = -100000;
  static const int maxMovesWithoutCapture = 50;

  // ── Helpers sérialisation Supabase ────────────────
  // Convertit Player enum ↔ int pour les échanges réseau
  static int playerToInt(Player p) => p == playerWhite ? 1 : 2;
  static Player playerFromInt(int i) => i == 1 ? playerWhite : playerBlack;
}