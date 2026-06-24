/// Niveaux de difficulté de l'IA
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
        return 'L\'IA fait parfois des erreurs. Idéal pour apprendre.';
      case AiDifficulty.medium:
        return 'L\'IA joue correctement et calcule plusieurs coups à l\'avance.';
      case AiDifficulty.hard:
        return 'L\'IA joue au maximum de ses capacités. Bonne chance !';
    }
  }

  /// Minimax search depth
  int get depth {
    switch (this) {
      case AiDifficulty.easy:   return 2;
      case AiDifficulty.medium: return 5;
      case AiDifficulty.hard:   return 8;
    }
  }

  /// Probability of making a random (non-optimal) move (0.0 = never random)
  double get randomness {
    switch (this) {
      case AiDifficulty.easy:   return 0.35; // 35% chance of sub-optimal move
      case AiDifficulty.medium: return 0.08; // 8% chance
      case AiDifficulty.hard:   return 0.0;  // always optimal
    }
  }

  /// Thinking delay in milliseconds (feels more natural)
  int get thinkingDelayMs {
    switch (this) {
      case AiDifficulty.easy:   return 400;
      case AiDifficulty.medium: return 700;
      case AiDifficulty.hard:   return 1000;
    }
  }
}
