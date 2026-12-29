import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: When it plays for {12} seconds, {0.4} loading in each
///
/// With 10 seconds of it loaded at first; it stops when they run out.
Future<void> itPlaysForSecondsLoadingInEach(
  WidgetTester tester,
  num seconds,
  num loading,
) async {
  final engine = app.engine;
  const second = Duration(seconds: 1);
  if (engine.buffer <= engine.position) {
    engine.buffered(engine.position + const Duration(seconds: 10));
  }
  for (var i = 0; i < seconds; i++) {
    engine.buffered(engine.buffer + second * loading.toDouble());
    if (engine.position + second <= engine.buffer) engine.advance(second);
    await tester.pump(second);
  }
}
