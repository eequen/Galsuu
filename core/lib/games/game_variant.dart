/// Which variant of the original game is being played.
enum GameVariant {
  /// 5 cards per hand, 2-10 players, a bet needs a pair or better.
  fiveCards(cardsPerHand: 5),

  /// 3 cards per hand, 2-17 players, any hand may bet.
  threeCards(cardsPerHand: 3);

  const GameVariant({required this.cardsPerHand});

  /// Cards dealt to each player in a round.
  final int cardsPerHand;

  @override
  String toString() =>
      this == GameVariant.fiveCards ? '5 Cards' : '3 Cards';
}
