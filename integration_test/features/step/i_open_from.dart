import 'package:flutter_test/flutter_test.dart';

import 'navigation.dart';

/// Usage: When I open {'Test Movie (2020)'} from {'Movies'}
///
/// Home → the library → the item's page.
Future<void> iOpenFrom(WidgetTester tester, String name, String library) =>
    openFromLibrary(tester, library, name);
