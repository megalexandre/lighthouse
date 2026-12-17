import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_person.dart';

import 'world.dart';

/// Usage: Given {'Bob Stone'} plays {'The Hero'} in {'Test Movie'}
Future<void> playsIn(
  WidgetTester tester,
  String actor,
  String role,
  String name,
) async {
  changeMovie(
    name,
    (m) => m.copyWith(
      people: [
        ...m.people,
        BaseItemPerson(
          id: 'person-$actor',
          name: actor,
          role: role,
          type: 'Actor',
        ),
      ],
    ),
  );
}
