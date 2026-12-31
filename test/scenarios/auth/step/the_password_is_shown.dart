import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/auth/presentation/login_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Usage: Then the password is shown
///
/// As typed, and still nothing the keyboard may correct or learn.
Future<void> thePasswordIsShown(WidgetTester tester) async {
  final field = tester.widget<TextField>(find.byKey(LoginScreen.passwordField));
  expect(field.obscureText, isFalse);
  expect(field.autocorrect, isFalse);
  expect(field.enableSuggestions, isFalse);
  expect(field.enableIMEPersonalizedLearning, isFalse);
}
