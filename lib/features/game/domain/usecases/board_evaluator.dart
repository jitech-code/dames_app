import '../../../../core/constants/game_constants.dart';
import '../entities/game_entities.dart';
import 'game_engine.dart';

/// Évaluateur heuristique pour les dames françaises (10×10).
///
/// Score POSITIF  = avantage pour NOIR (IA).
/// Score NÉGATIF  = avantage pour BLANC (humain).
///
/// Facteurs pris en compte :
///   1. Matériel (pions & dames)
///   2. Tables positionnelles (piece-square tables)
///   3. Défense de la rangée arrière
///   4. Avancement vers promotion
///   5. Mobilité approchée
///   6. Ajustements fin de partie
class BoardEvaluator {
  // ── Valeurs de base ──────────────────────────────────────────
  static const int _pawnValue = 100;
  static const int _kingValue = 320; // ≈3.2× pion (standard dames)

  // ── Bonus positionnels ───────────────────────────────────────
  static const int _backRowDefenseBonus = 18; // défenseur arrière = précieux
  static const int _mobilityWeight      = 4;  // par coup disponible en plus

  // ── Table positionnelle PION pour NOIR (index = row) ─────────
  // Noir part de row 0, promeut à row 9.
  // Plus un pion avance, plus il est précieux.
  static const List<int> _blackPawnRowBonus = [
    0,   // row 0 — rangée de départ (neutre)
    2,   // row 1
    4,   // row 2
    6,   // row 3 — milieu de terrain
    10,  // row 4 — centre fort
    12,  // row 5 — centre fort
    16,  // row 6 — avancé
    20,  // row 7 — très avancé
    26,  // row 8 — quasi-promotion
    0,   // row 9 — promu (ne devrait pas arriver pour un pion)
  ];

  // ── Table positionnelle PION pour BLANC (index = row) ────────
  // Blanc part de row 9, promeut à row 0. Symétrique.
  static const List<int> _whitePawnRowBonus = [
    0,   // row 0 — quasi-promotion
    26,  // row 1
    20,  // row 2
    16,  // row 3
    12,  // row 4 — centre fort
    10,  // row 5 — centre fort
    6,   // row 6 — milieu
    4,   // row 7
    2,   // row 8
    0,   // row 9 — rangée de départ
  ];

  // ── Bonus colonne (centre = meilleur) ────────────────────────
  // Colonnes 0-9 → bonus de 0 à 10 vers le centre
  static const List<int> _colBonus = [
    0, 2, 4, 6, 8, 8, 6, 4, 2, 0,
  ];

  // ── Bonus colonne pour les DAMES (encore plus fort au centre) ─
  static const List<int> _kingColBonus = [
    0, 2, 5, 8, 12, 12, 8, 5, 2, 0,
  ];

  // ── Bonus rangée pour les DAMES (centre du plateau) ──────────
  static const List<int> _kingRowBonus = [
    0, 2, 5, 8, 12, 12, 8, 5, 2, 0,
  ];

  // ─────────────────────────────────────────────────────────────

  /// Point d'entrée principal.
  static int evaluate(GameEngine engine) {
    // Résultats terminaux — priorité absolue
    if (engine.gameStatus == GameConstants.resultBlackWins) return 100000;
    if (engine.gameStatus == GameConstants.resultWhiteWins) return -100000;
    if (engine.gameStatus == GameConstants.resultDraw)      return 0;

    int score = 0;
    int blackPawns = 0, whitePawns = 0;
    int blackKings = 0, whiteKings = 0;

    for (int row = 0; row < 10; row++) {
      for (int col = 0; col < 10; col++) {
        final piece = engine.board[row][col];
        if (piece.isEmpty) continue;

        final isBlack = piece.isBlack;
        final sign    = isBlack ? 1 : -1;

        if (piece.isKing) {
          // ── Dame ─────────────────────────────────────────────
          score += sign * _kingValue;
          score += sign * _kingRowBonus[row];
          score += sign * _kingColBonus[col];

          if (isBlack) blackKings++; else whiteKings++;
        } else {
          // ── Pion ──────────────────────────────────────────────
          score += sign * _pawnValue;

          // Table positionnelle par rangée
          score += sign * (isBlack
              ? _blackPawnRowBonus[row]
              : _whitePawnRowBonus[row]);

          // Bonus colonne (centre)
          score += sign * _colBonus[col];

          // Bonus défense rangée arrière (own back row)
          // Noir défend row 0 / Blanc défend row 9
          if ((isBlack && row == 0) || (!isBlack && row == 9)) {
            score += sign * _backRowDefenseBonus;
          }

          if (isBlack) blackPawns++; else whitePawns++;
        }
      }
    }

    // ── Avantage matériel ────────────────────────────────────
    // Bonus additionnel quand on domine en matériel
    final blackTotal = blackPawns + blackKings;
    final whiteTotal = whitePawns + whiteKings;
    final materialDiff = blackTotal - whiteTotal;
    if (materialDiff > 0) score += materialDiff * 20; // noir domine
    if (materialDiff < 0) score += materialDiff * 20; // blanc domine

    // ── Mobilité (approximation légère) ──────────────────────
    // On utilise le nombre de coups valides du joueur courant.
    // C'est un proxy raisonnable sans switch de joueur coûteux.
    final mobility = engine.getValidMoves().length;
    final mobilitySign = engine.currentPlayer == GameConstants.playerBlack ? 1 : -1;
    score += mobilitySign * mobility * _mobilityWeight;

    // ── Fin de partie : roi contre pion(s) ───────────────────
    // Encourage une progression agressive des dames en endgame
    if (blackKings > 0 && whiteTotal <= 3) {
      score += blackKings * 40; // accélère la conclusion
    }
    if (whiteKings > 0 && blackTotal <= 3) {
      score -= whiteKings * 40;
    }

    return score;
  }
}