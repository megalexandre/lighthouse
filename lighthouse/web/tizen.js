// A Samsung TV's remote, for the app inside a Tizen app (.wgt). Only that
// build loads this file (tool/build_tizen.sh), before flutter_bootstrap.js:
// Flutter's engine listens to the keys on the window too, and the listener
// put there first is the first to hear them.
//
// The TV's engine names some keys in a way Flutter does not know (Back is
// "XF86Back", play "XF86AudioPlay"), and gives the media keys only to an app
// that asked for each one by name. Each key below comes to Flutter again
// under its standard web name (UI Events), by its keyCode:
// - Back as BrowserBack, which the app reads as Android's Back
//   (lib/widgets/tizen_remote.dart).
// - The center comes as Enter, and the TV keyboard's Done ("Go", "Next")
//   as Select: the other way round from what the app reads, where Select is
//   the center (it presses, and on a text field brings the keyboard up) and
//   Enter in a text field sends it. They are swapped. While its keyboard is
//   up the TV keeps the center for it, so an Enter is always the remote's
//   (a keyboard plugged into the TV counts as the remote too).
(function () {
  'use strict';
  if (!window.tizen) return;

  var mediaKeys = {
    415: 'MediaPlay',
    19: 'MediaPause',
    10252: 'MediaPlayPause',
    413: 'MediaStop',
    417: 'MediaFastForward',
    412: 'MediaRewind',
    10233: 'MediaTrackNext',
    10232: 'MediaTrackPrevious',
  };
  var keys = { 10009: 'BrowserBack', 13: 'Select', 65376: 'Enter' };
  Object.keys(mediaKeys).forEach(function (code) {
    var name = mediaKeys[code];
    keys[code] = name;
    try {
      tizen.tvinputdevice.registerKey(name);
    } catch (e) {
      // This TV's remote has no such key.
    }
  });

  // A key sent again: its own listener lets it through. Dispatching is
  // synchronous, so a flag is enough.
  var resending = false;

  function translate(event) {
    var name = keys[event.keyCode];
    if (resending || !name) return;
    event.preventDefault();
    event.stopImmediatePropagation();
    // The keyCode is what makes a text field send itself on Enter.
    var keyCode = name === 'Enter' ? 13 : 0;
    var copy = new KeyboardEvent(event.type, {
      key: name,
      code: name,
      keyCode: keyCode,
      which: keyCode,
      repeat: event.repeat,
      bubbles: true,
      cancelable: true,
      composed: true,
    });
    resending = true;
    try {
      // Where it was going (a text field's element), and up from there.
      (event.target || window).dispatchEvent(copy);
    } finally {
      resending = false;
    }
  }

  window.addEventListener('keydown', translate, true);
  window.addEventListener('keyup', translate, true);
})();
