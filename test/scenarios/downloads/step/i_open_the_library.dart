import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/router.dart';

import '../../../support/fakes.dart';
import 'world.dart';

/// Usage: When I open the {'Movies'} library
Future<void> iOpenTheLibrary(WidgetTester tester, String name) async {
  final view = TestItems.views.firstWhere((v) => v.name == name);
  await app.open(tester, Routes.library(view.id));
}
