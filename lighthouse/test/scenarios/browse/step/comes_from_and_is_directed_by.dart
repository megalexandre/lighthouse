import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_person.dart';

import 'world.dart';

/// Usage: Given {'Test Movie'} comes from {'Test Studio'} and is directed by {'Ann Lee'}
Future<void> comesFromAndIsDirectedBy(
  WidgetTester tester,
  String name,
  String studio,
  String director,
) async {
  changeMovie(
    name,
    (m) => m.copyWith(
      studios: [NameGuidPair(name: studio)],
      people: [
        ...m.people,
        BaseItemPerson(
          id: 'person-$director',
          name: director,
          type: 'Director',
        ),
      ],
    ),
  );
}
