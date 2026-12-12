import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tizen_stub.dart' if (dart.library.js_interop) 'tizen_web.dart';

/// A Samsung TV, where the app is the web build inside a Tizen app (`.wgt`,
/// tool/build_tizen.sh): what its web engine adds to a browser's. Its
/// remote's keys come as standard ones, put so by web/tizen.js (Back as
/// `LogicalKeyboardKey.browserBack`, the center as Select).
abstract interface class TizenTv {
  /// Closes the app: Back on its first screen.
  void exit();
}

/// The TV the app runs on, or null: anywhere but a Samsung TV.
final TizenTv? tizenTv = platformTizenTv();

/// Whether the app runs on a Samsung TV ([tizenTv]).
bool get onTizen => tizenTv != null;

/// [tizenTv], which tests replace with a fake.
final tizenTvProvider = Provider<TizenTv?>((_) => tizenTv);
