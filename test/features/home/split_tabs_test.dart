import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/api/models/base_item_dto.dart';
import 'package:lighthouse/features/home/presentation/floating_top_bar.dart';

// What a user sees of it is in test/scenarios/browse/prime.feature. Here:
// which libraries go where at the edges of the room, by widths made up.
void main() {
  BaseItemDto view(String name, [String type = 'movies']) => BaseItemDto(
    id: name,
    name: name,
    type: BaseItemKind.collectionFolder,
    collectionType: type,
  );
  // Every tab is 100 wide; More, 80 (its own name) or 120 (a library's).
  // The tabs, then those under More: 'A B | C'.
  String split(List<BaseItemDto> views, double width, {String? active}) {
    final (:tabs, :more) = splitTabs(
      views,
      width,
      activeView: active,
      tabWidth: (_) => 100,
      moreWidth: (label) => label == null ? 80 : 120,
    );
    String names(List<BaseItemDto> views) =>
        [for (final v in views) v.name].join(' ');
    return '${names(tabs)} | ${names(more)}'.trim();
  }

  final abc = [view('A'), view('B'), view('C')];

  test('all fit: no More', () {
    expect(split(abc, 300), 'A B C |');
  });

  test('one short: More takes the last ones, in order', () {
    expect(split(abc, 299), 'A B | C');
    expect(split(abc, 279), 'A | B C');
  });

  test('the open library under More needs its name to fit', () {
    expect(split(abc, 299, active: 'C'), 'A | B C');
    expect(split(abc, 299, active: 'A'), 'A B | C');
  });

  test('playlists, collections and folders go under More, after the rest', () {
    final views = [
      view('Playlists', 'playlists'),
      view('A'),
      view('Collections', 'boxsets'),
      view('Folders', 'folders'),
      view('B'),
    ];
    expect(split(views, 1000), 'A B | Playlists Collections Folders');
  });

  test('no room even for one tab: all under More', () {
    expect(split(abc, 50), '| A B C');
  });
}
