/// Suit of a playing card.
/// Order for tiebreaks (high to low): Diamonds > Hearts > Spades > Clubs.
enum Suit {
  diamonds,
  hearts,
  spades,
  clubs;

  /// Returns the tiebreak order (higher is better).
  int get tiebreakOrder => switch (this) {
    Suit.diamonds => 4,
    Suit.hearts => 3,
    Suit.spades => 2,
    Suit.clubs => 1,
  };

  /// Short symbol for display.
  String get symbol => switch (this) {
    Suit.diamonds => '♦',
    Suit.hearts => '♥',
    Suit.spades => '♠',
    Suit.clubs => '♣',
  };

  /// Color of the suit.
  bool get isRed => this == Suit.diamonds || this == Suit.hearts;

  @override
  String toString() => name;
}