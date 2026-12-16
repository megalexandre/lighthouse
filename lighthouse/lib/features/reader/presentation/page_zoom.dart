import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// How far a page is zoomed in: a point `p` of the page at rest shows at
/// `offset + p * scale`, in the view's coordinates. Never smaller than the
/// page at rest, and never moved so far that the desk shows past an edge
/// of the page (see [clampedTo]).
@immutable
class PageZoom {
  const PageZoom({this.scale = 1, this.offset = Offset.zero});

  /// The page at rest: as it is laid out, whole.
  static const none = PageZoom();

  /// As far in as it goes: a scan's speech balloon fills a phone's screen.
  static const maxScale = 4.0;

  /// A double tap, or the zoom button: in far enough to read a balloon,
  /// with the panel around it still in sight.
  static const tapScale = 2.5;

  /// One press of + or -, or one notch of Ctrl and the wheel, about.
  static const step = 1.5;

  final double scale;
  final Offset offset;

  /// Whether the page shows larger than at rest. A pinch let go a hair
  /// above 1 is not zoomed (see [settled]).
  bool get zoomed => scale > 1.001;

  /// [scale] times, keeping the point of the page under [focal] (in the
  /// view) where it is, within [view].
  PageZoom zoomTo(double scale, Offset focal, Size view) {
    final next = scale.clamp(1.0, maxScale);
    final under = (focal - offset) / this.scale;
    return PageZoom(scale: next, offset: focal - under * next).clampedTo(view);
  }

  /// A pinch that began on this zoom: the point of the page that was
  /// between the fingers at [from] is between them at [to], [factor] times
  /// as large (how much further apart they are), within [view].
  PageZoom pinch({
    required Offset from,
    required Offset to,
    required double factor,
    required Size view,
  }) {
    final next = (scale * factor).clamp(1.0, maxScale);
    final under = (from - offset) / scale;
    return PageZoom(scale: next, offset: to - under * next).clampedTo(view);
  }

  /// Moved by [delta] (the way a finger drags the page), within [view].
  PageZoom panBy(Offset delta, Size view) =>
      PageZoom(scale: scale, offset: offset + delta).clampedTo(view);

  /// The page kept over the whole [view]: an edge of the page stops at the
  /// same edge of the view.
  PageZoom clampedTo(Size view) {
    final s = scale.clamp(1.0, maxScale);
    return PageZoom(
      scale: s,
      offset: Offset(
        offset.dx.clamp(view.width * (1 - s), 0),
        offset.dy.clamp(view.height * (1 - s), 0),
      ),
    );
  }

  /// Let go of a pinch: barely in counts as not in at all.
  PageZoom get settled => scale < 1.05 ? none : this;

  /// Whether the page's left edge shows (nothing more to see to the left).
  bool atLeft(Size view) => !zoomed || clampedTo(view).offset.dx >= -0.5;

  /// Whether the page's right edge shows.
  bool atRight(Size view) =>
      !zoomed || clampedTo(view).offset.dx <= view.width * (1 - scale) + 0.5;

  static PageZoom lerp(PageZoom a, PageZoom b, double t) => PageZoom(
    scale: a.scale + (b.scale - a.scale) * t,
    offset: Offset.lerp(a.offset, b.offset, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is PageZoom && other.scale == scale && other.offset == offset;

  @override
  int get hashCode => Object.hash(scale, offset);

  @override
  String toString() => 'PageZoom($scale, $offset)';
}

/// [child], the page at rest, shown as [zoom] says, and clipped to the
/// space it gets. Once the zoom stops changing, the page is laid out again
/// at that size, not only drawn larger: a PDF's page is drawn by PDFium
/// for the size it is laid out at, and blown up it would be blurred.
class ZoomedView extends StatefulWidget {
  const ZoomedView({super.key, required this.zoom, required this.child});

  final PageZoom zoom;
  final Widget child;

  /// How long the zoom stays still before the page is laid out for it:
  /// laid out at every step of a pinch, PDFium would draw the page anew
  /// for each.
  static const settleTime = Duration(milliseconds: 200);

  @override
  State<ZoomedView> createState() => _ZoomedViewState();
}

class _ZoomedViewState extends State<ZoomedView> {
  /// The scale the page is laid out at; the rest of [PageZoom.scale] is
  /// drawn.
  late double _layoutScale;
  Timer? _settle;

  @override
  void initState() {
    super.initState();
    _layoutScale = widget.zoom.scale;
  }

  @override
  void didUpdateWidget(ZoomedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final scale = widget.zoom.scale;
    if (scale == oldWidget.zoom.scale) return;
    _settle?.cancel();
    if (!widget.zoom.zoomed) {
      // Back at rest: the page as it always is, at once (and the large
      // layout's memory freed).
      _layoutScale = 1;
      return;
    }
    _settle = Timer(ZoomedView.settleTime, () {
      if (mounted) setState(() => _layoutScale = widget.zoom.scale);
    });
  }

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Zoomed(
    zoom: widget.zoom,
    layoutScale: widget.zoom.zoomed ? _layoutScale : 1,
    child: widget.child,
  );
}

class _Zoomed extends SingleChildRenderObjectWidget {
  const _Zoomed({
    required this.zoom,
    required this.layoutScale,
    required super.child,
  });

  final PageZoom zoom;
  final double layoutScale;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderZoomed(zoom, layoutScale);

  @override
  void updateRenderObject(BuildContext context, _RenderZoomed renderObject) =>
      renderObject
        ..zoom = zoom
        ..layoutScale = layoutScale;
}

class _RenderZoomed extends RenderProxyBox {
  _RenderZoomed(this._zoom, this._layoutScale);

  PageZoom _zoom;

  set zoom(PageZoom value) {
    if (value == _zoom) return;
    _zoom = value;
    markNeedsPaint();
  }

  double _layoutScale;

  set layoutScale(double value) {
    if (value == _layoutScale) return;
    _layoutScale = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    child?.layout(BoxConstraints.tight(size * _layoutScale));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  /// The child's coordinates to this box's: it is laid out [_layoutScale]
  /// times the size, and drawn at the zoom's scale. Kept within the box
  /// whatever its size now (the window changed since the zoom was set).
  Matrix4 get _transform {
    final zoom = _zoom.clampedTo(size);
    return Matrix4.translationValues(zoom.offset.dx, zoom.offset.dy, 0)
      ..scaleByDouble(
        zoom.scale / _layoutScale,
        zoom.scale / _layoutScale,
        1,
        1,
      );
  }

  bool get _identity => !_zoom.zoomed && _layoutScale == 1;

  final _clip = LayerHandle<ClipRectLayer>();
  final _transformLayer = LayerHandle<TransformLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (_identity) {
      _clip.layer = null;
      _transformLayer.layer = null;
      context.paintChild(child, offset);
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      (context, offset) {
        _transformLayer.layer = context.pushTransform(
          needsCompositing,
          offset,
          _transform,
          (context, offset) => context.paintChild(child, offset),
          oldLayer: _transformLayer.layer,
        );
      },
      oldLayer: _clip.layer,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (_identity) {
      return super.hitTestChildren(result, position: position);
    }
    if (!(Offset.zero & size).contains(position)) return false;
    return result.addWithPaintTransform(
      transform: _transform,
      position: position,
      hitTest: (result, position) =>
          child?.hitTest(result, position: position) ?? false,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (!_identity) transform.multiply(_transform);
  }

  @override
  void dispose() {
    _clip.layer = null;
    _transformLayer.layer = null;
    super.dispose();
  }
}

/// The scale one notch of Ctrl and the wheel moves by [dy] logical pixels
/// of scroll: down zooms out, up in, by about [PageZoom.step] a notch.
double wheelZoomFactor(double dy) =>
    math.pow(PageZoom.step, -dy / 100).toDouble();
