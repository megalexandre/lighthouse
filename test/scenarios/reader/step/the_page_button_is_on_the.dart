import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: Then the {'next'} page button is on the {'left'}
///
/// Of the page bar: 'next' or 'previous', 'left' or 'right' of the ruler.
Future<void> thePageButtonIsOnThe(
  WidgetTester tester,
  String which,
  String side,
) async {
  final button = tester.getCenter(
    find.byKey(
      which == 'next' ? ReaderScreen.nextButton : ReaderScreen.previousButton,
    ),
  );
  final ruler = tester.getCenter(find.byKey(ReaderScreen.slider));
  expect(side == 'left' ? button.dx < ruler.dx : button.dx > ruler.dx, isTrue);
}
