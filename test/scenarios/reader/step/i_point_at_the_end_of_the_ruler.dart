import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

/// Usage: When I point at the end of the ruler
///
/// The mouse rests over the ruler's last stretch, without a click.
Future<void> iPointAtTheEndOfTheRuler(WidgetTester tester) async {
  final ruler = tester.getRect(find.byKey(ReaderScreen.slider));
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  addTearDown(mouse.removePointer);
  await mouse.addPointer(location: ruler.center);
  await mouse.moveTo(ruler.centerRight - const Offset(2, 0));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}
