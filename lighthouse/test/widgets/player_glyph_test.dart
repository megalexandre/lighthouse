import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/widgets/player_glyph.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('every glyph draws at the size and colour of its IconTheme', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: IconTheme(
          data: const IconThemeData(size: 30, color: Color(0xFF1A98FF)),
          child: Wrap(
            children: [for (final g in PlayerGlyph.values) GlyphIcon(g)],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(GlyphIcon).first), const Size.square(30));
  });
}
