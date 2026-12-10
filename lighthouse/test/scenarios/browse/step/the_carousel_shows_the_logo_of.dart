import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/home/presentation/hero_caption.dart';
import 'package:lighthouse/features/home/presentation/home_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'world.dart';

/// Usage: Then the carousel shows the logo of {'Test Movie'}
///
/// In place of its title, from the item's own logo image.
Future<void> theCarouselShowsTheLogoOf(WidgetTester tester, String name) async {
  final logo = find.descendant(
    of: find.byKey(HomeScreen.hero),
    matching: find.byKey(HeroCaption.logo),
  );
  expect(logo, findsOneWidget);
  final url = (tester.widget<Image>(logo).image as NetworkImage).url;
  expect(url, contains('/Items/${itemNamed(name).id}/Images/Logo'));
}
