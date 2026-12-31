import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/input_kind.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import 'world.dart';

/// Usage: Given the app runs on a {'TV'}
///
/// One of [TestDevice], in Prime, from the next start (`I restart the
/// app`): the background already opened it on a computer, so it is closed
/// here, as a device does not change under an open app.
Future<void> theAppRunsOnA(WidgetTester tester, String device) async {
  await tester.pumpWidget(const SizedBox());
  final on = TestDevice.called(device);
  app.runOn(on);
  if (on.input == InputKind.remote) {
    useTv(tester, samsung: on.samsung);
  } else {
    usePhone(tester, sideways: on.sideways);
  }
}
