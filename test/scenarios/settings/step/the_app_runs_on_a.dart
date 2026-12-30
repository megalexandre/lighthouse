import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/input_kind.dart';

import '../../../support/fakes.dart';
import 'world.dart';

/// Usage: Given the app runs on a {'TV'}
///
/// One of [TestDevice], in Prime. These scenarios start the app with
/// `TestApp.pump`, which leaves the window to them: it is set here.
Future<void> theAppRunsOnA(WidgetTester tester, String device) async {
  final on = TestDevice.called(device);
  app.runOn(on);
  if (on.input == InputKind.remote) {
    useTv(tester, samsung: on.samsung);
  } else {
    usePhone(tester, sideways: on.sideways);
  }
}
