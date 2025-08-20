class Rules {
  static const int cols = 6;
  static const int rows = 10;

  static const int colorCount = 4;
  static const double specialProbability = 0.25;

  // Chute “normale” et soft drop
  static const int baseFallMs = 650;
  static const int softDropFallMs = 70;

  // Lock Delay quand posé/touché
  static const int lockDelayMs = 300;

  // DAS/ARR (maintien gauche/droite)
  static const int dasMs = 150;
  static const int arrMs = 50;

  static const int pointsPerBlock = 10;

  // Animations
  static const int squashMs = 120;    // squash à l’atterrissage
  static const int flashMs = 160;     // flash explosion
}
