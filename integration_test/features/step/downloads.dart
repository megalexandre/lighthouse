import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/app.dart';
import 'package:lighthouse/features/downloads/application/downloads_controller.dart';
import 'package:lighthouse/features/downloads/data/download.dart';

/// The running app's providers.
ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LighthouseApp)));

/// The scenario's user's downloads, as the app has them.
Iterable<Download> downloadsOf(WidgetTester tester) =>
    containerOf(tester).read(downloadsProvider).value!.values;
