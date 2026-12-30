import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/links.dart';

void main() {
  test('each language opens a policy the site has', () {
    for (final (language, page) in [
      ('pt', 'privacy.pt-BR'),
      ('en', 'privacy'),
    ]) {
      expect(privacyPolicyUrl(language).pathSegments.last, page);
      // The site's pages are these files (website/docusaurus.config.mjs).
      expect(File('docs/guides/$page.md').existsSync(), isTrue);
    }
  });
}
