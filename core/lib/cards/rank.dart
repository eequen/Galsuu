/// Rank of a playing card.
/// Order high to low: A, K, Q, J, 10, 9, 8, 7, 6, 5, 4, 3, 2.
/// Ace can also be low (value 1) for A-2-3-4-5 straights.
enum Rank {
  ace,
  king,
  queen,
  jack,
  ten,
  nine,
  eight,
  seven,
  six,
  five,
  four,
  three,
  two;

  /// Returns the high value (Ace = 14).
  int get highValue => switch (this) {
    Rank.ace => 14,
    Rank.king => 13,
    Rank.queen => 12,
    Rank.jack => 11,
    Rank.ten => 10,
    Rank.nine => 9,
    Rank.eight => 8,
    Rank.seven => 7,
    Rank.six => 6,
    Rank.five => 5,
    Rank.four => 4,
    Rank.three => 3,
    Rank.two => 2,
  };

  /// Returns the low value (Ace = 1).
  int get lowValue => this == Rank.ace ? 1 : highValue;

  /// Short symbol for display.
  String get symbol => switch (this) {
    Rank.ace => 'A',
    Rank.king => 'K',
    Rank.queen => 'Q',
    Rank.jack => 'J',
    Rank.ten => '10',
    Rank.nine => '9',
    Rank.eight => '8',
    Rank.seven => '7',
    Rank.six => '6',
    Rank.five => '5',
    Rank.four => '4',
    Rank.three => '3',
    Rank.two => '2',
  };

  /// Returns the next lower rank, or null if this is the lowest (2).
  Rank? get nextLower => switch (this) {
    Rank.ace => Rank.king,
    Rank.king => Rank.queen,
    Rank.queen => Rank.jack,
    Rank.jack => Rank.ten,
    Rank.ten => Rank.nine,
    Rank.nine => Rank.eight,
    Rank.eight => Rank.seven,
    Rank.seven => Rank.six,
    Rank.six => Rank.five,
    Rank.five => Rank.four,
    Rank.four => Rank.three,
    Rank.three => Rank.two,
    Rank.two => null,
  };

  /// Returns the next higher rank, or null if this is the highest (Ace).
  Rank? get nextHigher => switch (this) {
    Rank.ace => null,
    Rank.king => Rank.ace,
    Rank.queen => Rank.king,
    Rank.jack => Rank.queen,
    Rank.ten => Rank.jack,
    Rank.nine => Rank.ten,
    Rank.eight => Rank.nine,
    Rank.seven => Rank.eight,
    Rank.six => Rank.seven,
    Rank.five => Rank.six,
    Rank.four => Rank.five,
    Rank.three => Rank.four,
    Rank.two => Rank.three,
  };

  @override
  String toString() => symbol;
}