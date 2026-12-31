import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/downloads/presentation/group_download.dart';

/// Usage: And I confirm the removal
Future<void> iConfirmTheRemoval(WidgetTester tester) async {
  await tester.tap(find.byKey(GroupDownloadSheet.confirmRemove));
  await tester.pumpAndSettle();
}
