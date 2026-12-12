// A Samsung TV's remote in the web build, in Chrome: web/tizen.js gives its
// keys the standard names (see "S — Samsung TV" in docs/PLAN.md), and
// Flutter's web engine reads those as the keys the app expects. The TV is
// a fake `window.tizen` in a page of its own (an iframe), so the listeners
// tizen.js leaves behind stay out of the app's page and of the tests that
// share its run.
import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:web/web.dart' as web;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('tizen.js renames the remote\'s keys and asks for the media '
      'ones', (tester) async {
    final tv = (await tester.runAsync(_samsungTv))!;
    // The web compiler takes no tear-off of a JavaScript member.
    // ignore: unnecessary_lambdas
    addTearDown(() => tv.frame.remove());
    final seen = <String>[];
    tv.document.addEventListener(
      'keydown',
      (web.KeyboardEvent e) {
        seen.add('${e.key} ${e.code} ${e.keyCode}');
      }.toJS,
    );

    // As the TV's engine sends them (measured on the emulator).
    void press(int keyCode, String key, [web.Element? target]) =>
        (target ?? tv.document.body!).dispatchEvent(
          web.KeyboardEvent(
            'keydown',
            web.KeyboardEventInit(
              key: key,
              keyCode: keyCode,
              which: keyCode,
              bubbles: true,
              cancelable: true,
            ),
          ),
        );
    press(10009, 'XF86Back');
    press(415, 'XF86AudioPlay');
    press(19, 'XF86AudioPause');
    press(10252, 'XF86PlayBack');
    press(413, 'XF86AudioStop');
    press(417, 'XF86AudioNext');
    press(412, 'XF86AudioRewind');
    press(10233, 'XF86AudioNext');
    press(10232, 'XF86AudioPrev');
    // The center.
    press(13, 'Enter');
    // The TV keyboard's Done, in a text field.
    press(65376, 'Select', tv.document.getElementById('field'));
    press(38, 'ArrowUp');

    expect(seen, [
      'BrowserBack BrowserBack 0',
      'MediaPlay MediaPlay 0',
      'MediaPause MediaPause 0',
      'MediaPlayPause MediaPlayPause 0',
      'MediaStop MediaStop 0',
      'MediaFastForward MediaFastForward 0',
      'MediaRewind MediaRewind 0',
      'MediaTrackNext MediaTrackNext 0',
      'MediaTrackPrevious MediaTrackPrevious 0',
      'Select Select 0',
      // The keyCode is what makes a text field send itself.
      'Enter Enter 13',
      // What has a standard name already goes through as it came.
      'ArrowUp  38',
    ]);
    expect(
      tv.registered,
      unorderedEquals([
        'MediaPlay',
        'MediaPause',
        'MediaPlayPause',
        'MediaStop',
        'MediaFastForward',
        'MediaRewind',
        'MediaTrackNext',
        'MediaTrackPrevious',
      ]),
    );
  });

  testWidgets('Flutter reads the standard names as the app\'s keys', (
    tester,
  ) async {
    // Takes every key, so none reaches anything else.
    await tester.pumpWidget(
      Focus(
        autofocus: true,
        onKeyEvent: (_, _) => KeyEventResult.handled,
        child: const SizedBox(),
      ),
    );
    final read = <LogicalKeyboardKey>[];
    bool record(KeyEvent event) {
      if (event is KeyDownEvent) read.add(event.logicalKey);
      return false;
    }

    HardwareKeyboard.instance.addHandler(record);
    addTearDown(() => HardwareKeyboard.instance.removeHandler(record));

    const names = {
      'BrowserBack': LogicalKeyboardKey.browserBack,
      'MediaPlay': LogicalKeyboardKey.mediaPlay,
      'MediaPause': LogicalKeyboardKey.mediaPause,
      'MediaPlayPause': LogicalKeyboardKey.mediaPlayPause,
      'MediaStop': LogicalKeyboardKey.mediaStop,
      'MediaFastForward': LogicalKeyboardKey.mediaFastForward,
      'MediaRewind': LogicalKeyboardKey.mediaRewind,
      'MediaTrackNext': LogicalKeyboardKey.mediaTrackNext,
      'MediaTrackPrevious': LogicalKeyboardKey.mediaTrackPrevious,
      'Select': LogicalKeyboardKey.select,
    };
    for (final name in names.keys) {
      for (final type in ['keydown', 'keyup']) {
        web.document.body!.dispatchEvent(
          web.KeyboardEvent(
            type,
            web.KeyboardEventInit(
              key: name,
              code: name,
              bubbles: true,
              cancelable: true,
            ),
          ),
        );
      }
      await tester.pump();
    }
    expect(read, names.values.toList());
  });
}

/// A page with a fake Samsung TV's `window.tizen`, with web/tizen.js loaded
/// into it as the TV app loads it, before anything else.
Future<_SamsungTv> _samsungTv() async {
  final tizenJs = Uri.base.resolve('tizen.js');
  final frame = web.HTMLIFrameElement()
    ..style.display = 'none'
    ..srcdoc =
        '''
<!DOCTYPE html>
<body>
  <input id="field">
  <script>
    window.registered = [];
    window.tizen = {
      tvinputdevice: {registerKey: function (name) { registered.push(name); }},
    };
  </script>
  <script src="$tizenJs"></script>
</body>'''
            .toJS;
  final loaded = Completer<void>();
  frame.onload = (web.Event _) {
    loaded.complete();
  }.toJS;
  web.document.body!.appendChild(frame);
  await loaded.future.timeout(const Duration(seconds: 10));
  return _SamsungTv(frame);
}

class _SamsungTv {
  _SamsungTv(this.frame);

  final web.HTMLIFrameElement frame;

  web.Document get document => frame.contentDocument!;

  /// The keys tizen.js asked the TV for. Joined in the TV's page: an
  /// array from another page is no JSArray to Dart.
  List<String> get registered => (frame.contentWindow! as JSObject)
      .getProperty<JSObject>('registered'.toJS)
      .callMethod<JSString>('join'.toJS, ' '.toJS)
      .toDart
      .split(' ');
}
