import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/app.dart';
import 'package:lighthouse/core/input_kind.dart';
import 'package:lighthouse/router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/layout.dart';

// Every screen as on an Android TV (Prime, the only theme with a TV layout):
// a 1080p screen, 960×540 dp, driven by its remote, with text and controls
// inside the overscan margin a TV may hide.
void main() {
  final screens = {
    'home': Routes.home,
    'libraries': Routes.libraries,
    'library': Routes.library(TestItems.moviesView.id),
    'movie': Routes.item(TestItems.testMovie.id),
    'series': Routes.item(TestItems.testShow.id),
    'season': Routes.item(TestItems.season1.id),
    'album': Routes.item(TestItems.testAlbum.id),
    'search': Routes.searchFor('test'),
    'settings': Routes.settings,
    'player': Routes.play(TestItems.testMovie.id),
    'reader': Routes.read(TestItems.testBook.id),
  };

  for (final MapEntry(key: name, value: location) in screens.entries) {
    testWidgets('$name: inside the overscan margin, nothing overflows', (
      tester,
    ) async {
      await TestApp(theme: TestApp.prime).openOnTv(tester, location);
      // An overflow is reported as an exception, which fails the test.
      expect(tester.takeException(), isNull);
      expectClearOfSystem(tester, margin: tvOverscan);
    });
  }

  testWidgets('sign-in screens: inside the overscan margin', (tester) async {
    final app = TestApp(theme: TestApp.prime)..television = true;
    useTv(tester);
    await app.pump(tester);
    expect(tester.takeException(), isNull);
    expectClearOfSystem(tester, margin: tvOverscan);
  });

  testWidgets('a remote drives it, not touch', (tester) async {
    await TestApp(theme: TestApp.prime).openOnTv(tester, Routes.home);
    final context = tester.element(find.byType(Scaffold).first);
    expect(inputKind(context), InputKind.remote);
    expect(isTouch(context), isFalse);
  });

  testWidgets('a phone is still touch', (tester) async {
    await TestApp(theme: TestApp.prime).openOnPhone(tester, Routes.home);
    expect(
      inputKind(tester.element(find.byType(Scaffold).first)),
      InputKind.touch,
    );
  });

  testWidgets('a desktop is a pointer', (tester) async {
    useDesktopWindow(tester);
    await TestApp().open(tester, Routes.home);
    expect(
      inputKind(tester.element(find.byType(LighthouseApp).first)),
      // Above the MaterialApp, the platform default: still not a TV.
      isNot(InputKind.remote),
    );
    expect(
      inputKind(tester.element(find.byType(Scaffold).first)),
      InputKind.pointer,
    );
  });
}
