import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/plain_text.dart';

void main() {
  test('case and accents do not matter', () {
    expect(plainText('Amélie'), 'amelie');
    expect(plainText('CORAÇÃO de Łódź'), 'coracao de lodz');
    expect(plainText('Cafe\u0301'), 'cafe'); // The accent on its own.
    expect(plainText('Straße, Æon'), 'strasse, aeon');
  });

  test('other alphabets and pictures stay as they are', () {
    expect(plainText('千と千尋 2'), '千と千尋 2');
    expect(plainText('Привет 🎬'), 'привет 🎬');
  });
}
