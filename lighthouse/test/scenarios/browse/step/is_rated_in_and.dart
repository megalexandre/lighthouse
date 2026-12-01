import 'package:flutter_test/flutter_test.dart';

import 'world.dart';

/// Usage: Given {'Test Movie'} is rated {8.6} in {'Drama'} and {'Comedy'}
///
/// Its community rating and genres, as the server has them.
Future<void> isRatedInAnd(
  WidgetTester tester,
  String name,
  num rating,
  String genre,
  String other,
) async {
  changeMovie(
    name,
    (m) =>
        m.copyWith(communityRating: rating.toDouble(), genres: [genre, other]),
  );
}
