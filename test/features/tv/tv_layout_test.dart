import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/app.dart';
import 'package:lighthouse/core/input_kind.dart';
import 'package:lighthouse/features/player/presentation/osd/control_button.dart';
import 'package:lighthouse/features/player/presentation/osd/pause_screen.dart';
import 'package:lighthouse/features/player/presentation/player_screen.dart';
import 'package:lighthouse/features/reader/presentation/reader_screen.dart';
import 'package:lighthouse/router.dart';
import 'package:lighthouse/widgets/focus_ring.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/focus_walk.dart';
import '../../support/layout.dart';
import '../../support/remote.dart';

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

  // The screens browsed with the arrows (TV1b, Settings TV1d). The player
  // and the reader have keys of their own (below).
  final browsed = {
    for (final name in [
      'home',
      'libraries',
      'library',
      'movie',
      'series',
      'season',
      'album',
      'search',
      'settings',
    ])
      name: screens[name]!,
  };
  for (final MapEntry(key: name, value: location) in browsed.entries) {
    testWidgets('$name: opens focused, and the arrows reach every control', (
      tester,
    ) async {
      // A focused card does not grow: it keeps its place to be known by.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await TestApp(theme: TestApp.prime).openOnTv(tester, location);
      final walk = await walkFocus(tester);
      expect(walk.lost, isEmpty, reason: 'the focus never goes away');
      expect(walk.unreached, isEmpty, reason: 'reached: ${walk.reached}');
    });
  }

  testWidgets('player: Down goes into the controls, the arrows reach each', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await TestApp(theme: TestApp.prime)
        .openOnTv(tester, Routes.play(TestItems.episodes[0].id));
    await pressOnTheRemote(tester, 'Down');
    expect(
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<ControlButton>()
          ?.key,
      PlayerScreen.playPauseButton,
    );
    final walk = await walkFocus(tester);
    expect(walk.lost, isEmpty, reason: 'the focus never goes away');
    expect(walk.unreached, isEmpty, reason: 'reached: ${walk.reached}');
    expect(
      walk.reached,
      containsAll(['${PlayerScreen.seekBar}', '${PlayerScreen.lockButton}']),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reader: the center brings the bars, the arrows reach each', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await TestApp(theme: TestApp.prime)
        .openOnTv(tester, Routes.read(TestItems.testNovel.id));
    await pressOnTheRemote(tester, 'Center');
    final walk = await walkFocus(tester);
    expect(walk.lost, isEmpty, reason: 'the focus never goes away');
    expect(walk.unreached, isEmpty, reason: 'reached: ${walk.reached}');
    expect(
      walk.reached,
      containsAll([
        '${ReaderScreen.searchButton}',
        '${ReaderScreen.contentsButton}',
        '${ReaderScreen.displayButton}',
      ]),
    );
  });

  testWidgets("reader's display settings: the arrows reach each control", (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await TestApp(theme: TestApp.prime)
        .openOnTv(tester, Routes.read(TestItems.testNovel.id));
    await pressOnTheRemote(tester, 'Center');
    await tester.tap(find.byKey(ReaderScreen.displayButton));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    final walk = await walkFocus(tester);
    expect(walk.lost, isEmpty, reason: 'the focus never goes away');
    expect(walk.unreached, isEmpty, reason: 'reached: ${walk.reached}');
    expect(walk.reached, contains('${ReaderScreen.fontMenu}'));
  });

  testWidgets('pause screen: what comes next fits, inside the margin', (
    tester,
  ) async {
    await TestApp(theme: TestApp.prime)
        .openOnTv(tester, Routes.play(TestItems.episodes[0].id));
    await pressOnTheRemote(tester, 'Play/Pause');
    await tester.pump(PauseScreen.after + const Duration(seconds: 1));
    await tester.pump();
    expect(find.byKey(PlayerScreen.pauseScreen), findsOneWidget);
    expect(
      find.byKey(PlayerScreen.pauseEpisode(TestItems.episodes[1].id)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    expectClearOfSystem(tester, margin: tvOverscan);
    // Its title whole, not scrolled within its box.
    for (final scrollable in tester.stateList<ScrollableState>(
      find.descendant(
        of: find.byKey(PlayerScreen.pauseScreen),
        matching: find.byType(Scrollable),
      ),
    )) {
      expect(scrollable.position.maxScrollExtent, 0);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('sign-in screens: inside the overscan margin', (tester) async {
    final app = TestApp(theme: TestApp.prime)..television = true;
    useTv(tester);
    await app.pump(tester);
    expect(tester.takeException(), isNull);
    expectClearOfSystem(tester, margin: tvOverscan);
  });

  for (final (name, server) in [('connect', null), ('sign-in', testUrl)]) {
    testWidgets('$name: opens in its field, the arrows reach every control', (
      tester,
    ) async {
      final app = TestApp(theme: TestApp.prime)
        ..television = true
        ..pageServer = server;
      useTv(tester);
      await app.pump(tester);
      final walk = await walkFocus(tester);
      expect(walk.lost, isEmpty, reason: 'the focus never goes away');
      expect(walk.unreached, isEmpty, reason: 'reached: ${walk.reached}');
      expect(walk.reached, hasLength(greaterThanOrEqualTo(3)));
      // Each shows it has the focus: a ring, or a field's own border.
      final scope = FocusManager.instance.primaryFocus!.nearestScope!;
      final unmarked = [
        for (final node in scope.traversalDescendants)
          if (node.context case final context?
              when context.findAncestorWidgetOfExactType<FocusRing>() == null &&
                  context.findAncestorStateOfType<EditableTextState>() == null)
            '$node',
      ];
      expect(unmarked, isEmpty);
    });
  }

  testWidgets("a field's keyboard opens with the center, and goes with the "
      'focus', (tester) async {
    final app = TestApp(theme: TestApp.prime)..television = true;
    useTv(tester);
    await app.pump(tester);
    // Focused when the screen opens, but attached with no keyboard.
    String keyboard() =>
        (tester.testTextInput.setClientArgs!['inputType'] as Map)['name']
            as String;
    expect(keyboard(), 'TextInputType.none');
    await pressOnTheRemote(tester, 'Center');
    expect(keyboard(), 'TextInputType.url');
    expect(tester.testTextInput.isVisible, isTrue);
    // The next field starts without it.
    await pressOnTheRemote(tester, 'Down');
    expect(keyboard(), 'TextInputType.none');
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
