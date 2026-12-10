import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given the server is slow to say which episode is next
///
/// For a series, until [theServerSaysWhichEpisodeIsNext].
Future<void> theServerIsSlowToSayWhichEpisodeIsNext(WidgetTester tester) async {
  app.library.held['nextUpOf'] = Completer<void>();
}
