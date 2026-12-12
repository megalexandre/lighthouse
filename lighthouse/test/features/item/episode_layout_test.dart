import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/item/presentation/item_screen.dart';
import 'package:lighthouse/features/library/presentation/item_card.dart';
import 'package:lighthouse/router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

// How a season's episodes are laid out, by the window's width. What a tap
// or a key does on them is in test/scenarios/browse/item.feature.
void main() {
  Rect episode(WidgetTester tester, int n) =>
      tester.getRect(find.byKey(ItemScreen.episodeKey('episode-$n')));

  testWidgets('a desktop window shows them two by two, reading across', (
    tester,
  ) async {
    await TestApp().open(tester, Routes.item(TestItems.season1.id));
    final (one, two, three) = (
      episode(tester, 1),
      episode(tester, 2),
      episode(tester, 3),
    );
    expect(two.top, one.top);
    expect(two.left, greaterThan(one.right));
    expect(three.left, one.left);
    expect(three.top, greaterThanOrEqualTo(one.bottom));
  });

  testWidgets('two by two, the arrows go down a column and across a row', (
    tester,
  ) async {
    await TestApp().open(tester, Routes.item(TestItems.season1.id));
    Finder of(Key key) => find.byKey(key);
    void focus(Key key) {
      final inside = find.descendant(
        of: find.descendant(of: of(key), matching: find.byType(Focus)).first,
        matching: find.byWidgetPredicate((_) => true),
      );
      Focus.of(
        tester.element(inside.first),
        createDependency: false,
      ).requestFocus();
    }

    bool focused(Key key) {
      var found = false;
      FocusManager.instance.primaryFocus!.context!.visitAncestorElements((e) {
        found = e.widget.key == key;
        return !found;
      });
      return found;
    }

    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    focus(ItemScreen.episodeKey('episode-1'));
    await tester.pump();
    await press(LogicalKeyboardKey.arrowDown);
    expect(focused(ItemScreen.episodeKey('episode-3')), isTrue);
    await press(LogicalKeyboardKey.arrowUp);
    await press(LogicalKeyboardKey.arrowRight);
    expect(focused(ItemScreen.episodeInfoKey('episode-1')), isTrue);
    await press(LogicalKeyboardKey.arrowRight);
    expect(focused(ItemScreen.episodeKey('episode-2')), isTrue);
  });

  testWidgets('a small desktop window shows them one under another', (
    tester,
  ) async {
    await TestApp().open(
      tester,
      Routes.item(TestItems.season1.id),
      window: const Size(1100, 900),
    );
    final (one, two) = (episode(tester, 1), episode(tester, 2));
    expect(two.left, one.left);
    expect(two.top, greaterThanOrEqualTo(one.bottom));
  });

  testWidgets('a series lists its episodes two by two as well', (tester) async {
    await TestApp().open(tester, Routes.item(TestItems.testShow.id));
    expect(episode(tester, 2).top, episode(tester, 1).top);
  });

  testWidgets('on a phone the name is beside the picture and the overview '
      'under it', (tester) async {
    final app = TestApp(theme: TestApp.prime);
    app.library.episodeItems = [
      for (final e in app.library.episodeItems)
        e.id == 'episode-2' ? e.copyWith(overview: 'The second one.') : e,
    ];
    await app.openOnPhone(tester, Routes.item(TestItems.season1.id));
    final row = find.byKey(ItemScreen.episodeKey('episode-2'));
    final picture = tester.getRect(
      find.descendant(of: row, matching: find.byType(ItemImage)),
    );
    final name = tester.getRect(find.text('2. Episode 2'));
    final overview = tester.getRect(find.text('The second one.'));
    expect(name.left, greaterThan(picture.right));
    expect(name.top, lessThan(picture.bottom));
    expect(overview.top, greaterThanOrEqualTo(picture.bottom));
    expect(overview.left, picture.left);
    expect(overview.width, greaterThan(TestWindows.phone.width / 2));
  });
}
