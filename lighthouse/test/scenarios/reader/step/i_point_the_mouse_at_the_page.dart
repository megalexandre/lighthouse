import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';

import 'world.dart';

/// Usage: When I point the mouse at the page
///
/// The mouse ([mouse]) comes in over the middle of the page
/// and stays there.
Future<void> iPointTheMouseAtThePage(WidgetTester tester) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  mouse = gesture;
  await gesture.addPointer(
    location: tester.getCenter(find.byKey(ReaderScreen.pages)),
  );
  await tester.pumpAndSettle();
}
