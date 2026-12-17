import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'tizen.dart';

/// A Samsung TV when the page has `window.tizen`, which only Tizen's web
/// engine gives (to the apps it runs, not to its browser).
TizenTv? platformTizenTv() {
  final tizen = globalContext['tizen'];
  return tizen.isA<JSObject>() ? _Tizen(tizen! as _TizenApi) : null;
}

extension type _TizenApi._(JSObject _) implements JSObject {
  external _Applications get application;
}

extension type _Applications._(JSObject _) implements JSObject {
  external _Application getCurrentApplication();
}

extension type _Application._(JSObject _) implements JSObject {
  external void exit();
}

class _Tizen implements TizenTv {
  _Tizen(this._api);

  final _TizenApi _api;

  @override
  void exit() => _api.application.getCurrentApplication().exit();
}
