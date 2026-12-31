import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/presentation/download_button.dart';

/// Usage: Then there is no download button
Future<void> thereIsNoDownloadButton(WidgetTester tester) async {
  expect(find.byKey(DownloadButton.button), findsNothing);
}
