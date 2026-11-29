// The page-curl shader in Chrome, by its pixels: the reader's tests only
// see that the curl is there, and in a browser it once drew black (the
// shader disposed before the frame was rasterised; see CurlShaderSlot).
// Run by tool/web_test.sh.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lighthouse/features/reader/presentation/page_curl/curl_geometry.dart';
import 'package:lighthouse/features/reader/presentation/page_curl/page_curl_painter.dart';

const _sheet = Size(200, 300);
const _red = Color(0xFFFF0000);
const _green = Color(0xFF00FF00);

Future<ui.Image> _page(Color color) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(color, BlendMode.src);
  return recorder.endRecording().toImage(
    _sheet.width.toInt(),
    _sheet.height.toInt(),
  );
}

/// The sheet lifted from its right edge to the middle, drawn the way the
/// reader draws it (here at an offset), as the screen would show it.
Future<ByteData> _drawTurn() async {
  final slot = CurlShaderSlot();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..translate(20, 30);
  PageCurlPainter(
    program: await ui.FragmentProgram.fromAsset('shaders/page_curl.frag'),
    front: await _page(_red),
    under: await _page(_green),
    curl: curlFor(_sheet, const Offset(200, 150), const Offset(100, 150))!,
    shadow: 0,
    paper: const Color(0xFFFFFFFF),
    slot: slot,
  ).paint(canvas, _sheet);
  final image = await recorder.endRecording().toImage(240, 360);
  slot.dispose();
  return (await image.toByteData())!;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a lifted page is drawn by the shader, not black', (
    tester,
  ) async {
    final pixels = (await tester.runAsync(_drawTurn))!;
    Color at(double x, double y) {
      final i = ((y.toInt() + 30) * 240 + x.toInt() + 20) * 4;
      return Color.fromARGB(
        pixels.getUint8(i + 3),
        pixels.getUint8(i),
        pixels.getUint8(i + 1),
        pixels.getUint8(i + 2),
      );
    }

    // Still flat: the page itself.
    expect(at(60, 150), _red);
    // On the curl: the back of the paper, light (the page's ink faint).
    final back = at(120, 150);
    expect(back.r, greaterThan(0.9));
    expect(back.g, greaterThan(0.6));
    // Past the fold: the page beneath.
    expect(at(190, 150), _green);
  });
}
