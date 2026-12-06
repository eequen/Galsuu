import '../cards/card.dart';
import 'hand_rank.dart';

/// Compares two 5-card hand results.
/// Returns negative if a < b, positive if a > b, 0 if equal (should never happen with suit tiebreak).
int compareHand5(HandResult5 a, HandResult5 b) {
  // Compare hand rank
  final rankCompare = a.rank.value.compareTo(b.rank.value);
  if (rankCompare != 0) return rankCompare;

  // Compare main cards
  final mainCompare = _compareCardLists(a.mainCards, b.mainCards);
  if (mainCompare != 0) return mainCompare;

  // Compare kickers
  final kickerCompare = _compareCardLists(a.kickers, b.kickers);
  if (kickerCompare != 0) return kickerCompare;

  // Suit tiebreak: compare suit of highest card
  // This should only happen if every value is identical
  final aHighest = a.comparisonCards.first;
  final bHighest = b.comparisonCards.first;
  return aHighest.suit.tiebreakOrder.compareTo(bHighest.suit.tiebreakOrder);
}

/// Compares two 3-card hand results.
/// Returns negative if a < b, positive if a > b, 0 if equal (should never happen with suit tiebreak).
int compareHand3(HandResult3 a, HandResult3 b) {
  // Compare hand rank
  final rankCompare = a.rank.value.compareTo(b.rank.value);
  if (rankCompare != 0) return rankCompare;

  // Compare main cards
  final mainCompare = _compareCardLists(a.mainCards, b.mainCards);
  if (mainCompare != 0) return mainCompare;

  // Compare kickers
  final kickerCompare = _compareCardLists(a.kickers, b.kickers);
  if (kickerCompare != 0) return kickerCompare;

  // Suit tiebreak: compare suit of highest card
  final aHighest = a.comparisonCards.first;
  final bHighest = b.comparisonCards.first;
  return aHighest.suit.tiebreakOrder.compareTo(bHighest.suit.tiebreakOrder);
}

/// Compares two lists of cards (assumed same length, sorted high to low).
int _compareCardLists(List<Card> a, List<Card> b) {
  for (var i = 0; i < a.length && i < b.length; i++) {
    final rankCompare = a[i].rank.highValue.compareTo(b[i].rank.highValue);
    if (rankCompare != 0) return rankCompare;
    final suitCompare = a[i].suit.tiebreakOrder.compareTo(b[i].suit.tiebreakOrder);
    if (suitCompare != 0) return suitCompare;
  }
  return 0;
}

/// Finds the best hand among multiple 5-card hands.
/// Returns the index of the winning hand.
int findBestHand5(List<HandResult5> hands) {
  if (hands.isEmpty) throw ArgumentError('No hands to compare');
  var bestIndex = 0;
  for (var i = 1; i < hands.length; i++) {
    if (compareHand5(hands[i], hands[bestIndex]) > 0) {
      bestIndex = i;
    }
  }
  return bestIndex;
}

/// Finds the best hand among multiple 3-card hands.
/// Returns the index of the winning hand.
int findBestHand3(List<HandResult3> hands) {
  if (hands.isEmpty) throw ArgumentError('No hands to compare');
  var bestIndex = 0;
  for (var i = 1; i < hands.length; i++) {
    if (compareHand3(hands[i], hands[bestIndex]) > 0) {
      bestIndex = i;
    }
  }
  return bestIndex;
}