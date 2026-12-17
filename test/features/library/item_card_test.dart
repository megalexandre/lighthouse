import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

// What a user does with cards is in test/scenarios/browse/cards.feature.
// Here: how much room a name gets, which no step can say well.
void main() {
  const long = 'A Name Far Too Long For One Line Under A Poster';

  testWidgets('under a poster a name takes two lines, and the card fits', (
    tester,
  ) async {
    final app = TestApp();
    app.library.movies = [
      const BaseItemDto(id: 'm1', name: long, type: BaseItemKind.movie),
    ];
    await app.open(tester, Routes.library(TestItems.moviesView.id));

    expect(tester.widget<Text>(find.text(long)).maxLines, 2);
    final line = tester.getSize(find.text('Movies').first).height;
    expect(tester.getSize(find.text(long)).height, greaterThan(line * 1.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('under a wide picture a name keeps one line', (tester) async {
    final app = TestApp();
    app.library.resumeItems = [
      const BaseItemDto(id: 'm1', name: long, type: BaseItemKind.movie),
    ];
    await app.open(tester, Routes.home);

    expect(tester.widget<Text>(find.text(long)).maxLines, 1);
  });
}
