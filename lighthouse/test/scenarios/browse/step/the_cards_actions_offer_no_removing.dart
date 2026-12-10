import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/library/presentation/card_actions.dart';

/// Usage: And the card's actions offer no removing
///
/// Only a card in Continue watching can leave it.
Future<void> theCardsActionsOfferNoRemoving(WidgetTester tester) async {
  expect(find.byKey(CardActions.leaveResumeButton), findsNothing);
}
