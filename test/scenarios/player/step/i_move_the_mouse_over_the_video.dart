import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When I move the mouse over the video
///
/// Beside its middle, clear of the buttons.
Future<void> iMoveTheMouseOverTheVideo(WidgetTester tester) async {
  final video = videoArea(tester);
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: video.center.translate(-40, -40));
  await mouse.moveTo(video.center.translate(40, -60));
  await tester.pump();
  await mouse.removePointer();
}
