// Core constants for No-Commission Baccarat
// Immutable constants for the NOVA Sequence system

class GameConstants {
  GameConstants._();

  // Deck configuration
  static const int decks = 6;
  static const int cardsPerDeck = 52;
  static const int totalCards = decks * cardsPerDeck;

  // Hand probabilities (adjusted for 3-card 7 push in no-commission)
  static const double bankerProbability = 0.4586;
  static const double playerProbability = 0.4463;
  static const double tieProbability = 0.0951;

  // House edges
  static const double bankerHouseEdge = 0.0102;
  static const double playerHouseEdge = 0.0124;

  // Dragon 7
  static const double dragon7Frequency = 1.0 / 423.0;
  static const int dragon7Payout = 40;
  static const double dragon7HouseEdge = 0.027;

  // Shoe configuration
  static const double penetrationThreshold = 0.70;
  static const int handsPerShoeAt70Penetration = 65;
  static const int maxHandsPerSession = 80;
  static const int maxSessionMinutes = 180;

  // Stop-loss thresholds
  static const double emergencyStopLoss = 0.30;
  static const double softStopLoss = 0.20;
  static const double takeProfitTarget = 0.25;

  // Progression defaults
  static const List<int> defaultProgression = [1, 3, 2, 6];
  static const int maxConsecutiveLosses = 4;

  // Bet sizing
  static const double baseUnitPercentage = 0.01;
  static const double maxBetPercentage = 0.10;

  // Dragon 7 card counting
  static const int dragon7MinCount = 18;
  static const int dragon7BetThreshold = 15;
}
