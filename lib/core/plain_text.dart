/// [text] for comparing: lower case, without the accents of Latin letters
/// ("Amélie" is found by "amelie"), as the server's search does.
String plainText(String text) {
  final lower = text.toLowerCase();
  final out = StringBuffer();
  for (final char in lower.split('')) {
    final code = char.codeUnitAt(0);
    // Combining accents, written after their letter.
    if (code >= 0x300 && code <= 0x36f) continue;
    out.write(code < 0x80 ? char : _plain[char] ?? char);
  }
  return out.toString();
}

final _plain = {
  for (final MapEntry(key: plain, value: accented) in const {
    'a': 'áàâãäåāăą',
    'c': 'çćčĉċ',
    'd': 'ďđð',
    'e': 'éèêëēĕėęě',
    'g': 'ĝğġģ',
    'h': 'ĥħ',
    'i': 'íìîïĩīĭįı',
    'j': 'ĵ',
    'k': 'ķ',
    'l': 'ĺļľŀł',
    'n': 'ñńņňŉ',
    'o': 'óòôõöøōŏő',
    'r': 'ŕŗř',
    's': 'śŝşšș',
    't': 'ţťŧț',
    'u': 'úùûüũūŭůűų',
    'w': 'ŵ',
    'y': 'ýÿŷ',
    'z': 'źżž',
    'ae': 'æ',
    'oe': 'œ',
    'ss': 'ß',
  }.entries)
    for (final char in accented.split('')) char: plain,
};
