import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given {'Test Movie'} has a logo
///
/// Its name drawn as a picture, on the server.
Future<void> hasALogo(WidgetTester tester, String name) async {
  changeMovie(
    name,
    (m) => m.copyWith(imageTags: {...m.imageTags, 'Logo': 'l'}),
  );
}
