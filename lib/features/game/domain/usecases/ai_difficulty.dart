/// Niveaux de difficulté de l'IA pour les dames françaises.
///
/// Calibration :
///   Facile  → profondeur 2 + 45% d'erreurs → fait des fautes évidentes
///   Moyen   → profondeur 4 + 8% d'erreurs  → joue bien, rate parfois
///   Difficile → profondeur 7, aucune erreur → quasi-optimal
enum AiDifficulty {
  easy,
  medium,
  hard;

  String get label {
    switch (this) {
      case AiDifficulty.easy:   return 'FACILE';
      case AiDifficulty.medium: return 'MOYEN';
      case AiDifficulty.hard:   return 'DIFFICILE';
    }
  }

  String get description {
    switch (this) {
      case AiDifficulty.easy:
        return "L'IA fait souvent des erreurs. Idéal pour apprendre.";
      case AiDifficulty.medium:
        return "L'IA joue correctement et calcule plusieurs coups à l'avance.";
      case AiDifficulty.hard:
        return "L'IA joue au maximum de ses capacités. Bonne chance !";
    }
  }

  /// Profondeur minimax.
  /// Facile=2 : ~instant.  Moyen=4 : <200ms.  Difficile=7 : <2s.
  int get depth {
    switch (this) {
      case AiDifficulty.easy:   return 2;
      case AiDifficulty.medium: return 4;
      case AiDifficulty.hard:   return 7;
    }
  }

  /// Probabilité de jouer un coup aléatoire (sous-optimal).
  /// 0.0 = toujours optimal.
  double get randomness {
    switch (this) {
      case AiDifficulty.easy:   return 0.45; // 45% coups aléatoires
      case AiDifficulty.medium: return 0.08; // 8%
      case AiDifficulty.hard:   return 0.0;  // jamais
    }
  }

  /// Délai d'affichage en ms (rend l'IA plus naturelle).
  int get thinkingDelayMs {
    switch (this) {
      case AiDifficulty.easy:   return 350;
      case AiDifficulty.medium: return 600;
      case AiDifficulty.hard:   return 900;
    }
  }

  /// En mode Facile, limiter aussi la recherche de captures
  /// en profondeur (quiescence réduite).
  int get quiescenceDepth {
    switch (this) {
      case AiDifficulty.easy:   return 1;
      case AiDifficulty.medium: return 2;
      case AiDifficulty.hard:   return 3;
    }
  }
}