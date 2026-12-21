import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';

/// Popup route that morphs a source box into a centred popup card
/// (a container transform), and back into the source box when popped.
///
/// The card's rect is interpolated every frame between the *live* rect of the
/// source (read from [sourceKey]) and the popup's target rect, so closing
/// always lands on wherever the source is now, even if it scrolled or moved.
///
/// Both the copy of the source child and the popup content are laid out once
/// at their own final sizes and kept in [RepaintBoundary]s; each animation
/// frame only repaints the card (decoration, clip, opacity), never relayouts
/// or rebuilds the content.
class FlowPopupRoute<T> extends PopupRoute<T> {
  FlowPopupRoute({
    required this.sourceKey,
    required this.sourceSize,
    required this.sourceChild,
    required this.boxDecoration,
    required this.popupDecoration,
    required this.boxPadding,
    required this.popupBuilder,
    required this.duration,
    required this.capturedThemes,
    required this.stretch,
    required Color barrierColor,
    String? barrierLabel,
    this.initialValue = 0,
    this.initialVelocity = 0,
    super.settings,
  })  : _barrierColor = barrierColor,
        _barrierLabel = barrierLabel;

  /// Spring state to start from, for a popup reopened while the previous one
  /// was still flying back (see [handOff]).
  final double initialValue;
  final double initialVelocity;

  final ValueNotifier<bool> _handedOff = ValueNotifier<bool>(false);

  /// Whether the popup is flying back to its source.
  bool get isClosing => animation?.status == AnimationStatus.reverse;

  /// Stops drawing this (closing) popup and returns its current spring
  /// position and velocity, so a new route can carry on from exactly there.
  /// The route itself keeps running its reverse transition invisibly and is
  /// removed by the navigator as usual.
  ({double value, double velocity}) handOff() {
    final AnimationController morph = _morph!;
    final ({double value, double velocity}) state =
        (value: morph.value, velocity: morph.velocity);
    morph.stop();
    _handedOff.value = true;
    return state;
  }

  /// Key of the render box the popup flies out of and back into.
  final GlobalKey sourceKey;

  /// Size of the source box when the popup was opened.
  final Size sourceSize;

  /// The source's child, shown inside the card while it is still small.
  final Widget sourceChild;
  final BoxDecoration boxDecoration;
  final BoxDecoration popupDecoration;
  final EdgeInsetsGeometry boxPadding;
  final WidgetBuilder popupBuilder;
  final Duration duration;
  final CapturedThemes capturedThemes;

  /// Strength of the perspective pull toward the popup centre during flight
  /// (0 disables it).
  final double stretch;
  final Color _barrierColor;
  final String? _barrierLabel;

  /// Damping ratio of the morph spring (≈4% overshoot, one soft bounce).
  static const double _dampingRatio = 0.72;

  /// The morph is a real spring simulation rather than a curve over the
  /// route's timeline: every time the direction changes (open, close, close
  /// while still opening) it restarts from the card's *current* position and
  /// velocity, so an interrupted open still flies back with a spring bounce
  /// instead of replaying the opening curve backwards.
  AnimationController? _morph;

  /// Natural frequency (rad/s), sized so a spring released from rest settles
  /// to ~0.1% within [duration].
  double get _omega =>
      6.9 / (_dampingRatio * duration.inMicroseconds / Duration.microsecondsPerSecond);

  SpringSimulation _spring(double from, double to, double velocity) {
    final double omega = _omega;
    return SpringSimulation(
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: omega * omega,
        ratio: _dampingRatio,
      ),
      from,
      to,
      velocity,
      tolerance: const Tolerance(distance: 0.0005, velocity: 0.01),
    );
  }

  void _handleRouteStatus(AnimationStatus status) {
    final AnimationController morph = _morph!;
    if (_handedOff.value) return;
    switch (status) {
      case AnimationStatus.forward:
        final double velocity = morph.isAnimating ? morph.velocity : initialVelocity;
        morph.animateWith(_spring(morph.value, 1, velocity));
      case AnimationStatus.reverse:
        morph.animateBackWith(_spring(morph.value, 0, morph.velocity));
      case AnimationStatus.completed:
      case AnimationStatus.dismissed:
        break;
    }
  }

  @override
  void install() {
    super.install();
    _morph = AnimationController.unbounded(
      value: initialValue,
      vsync: navigator!,
    );
    animation!.addStatusListener(_handleRouteStatus);
  }

  @override
  bool didPop(T? result) {
    final bool popped = super.didPop(result);
    // The route stays on screen for a full reverse duration even when popped
    // mid-open, giving the spring time to fly back and settle on the source.
    controller?.animateBack(0, duration: reverseTransitionDuration);
    return popped;
  }

  // The dim is painted by the morph itself so it follows the same spring as
  // the card; the route's own barrier stays transparent and only handles
  // taps (dismiss) and semantics.
  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => _barrierLabel ?? 'Dismiss';

  @override
  Duration get transitionDuration => duration;

  @override
  Duration get reverseTransitionDuration => duration;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return capturedThemes.wrap(
      _FlowMorph(
        animation: _morph!,
        hidden: _handedOff,
        sourceKey: sourceKey,
        sourceSize: sourceSize,
        boxDecoration: boxDecoration,
        popupDecoration: popupDecoration,
        barrierColor: _barrierColor,
        stretch: stretch,
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
        keyboardInset: MediaQuery.viewInsetsOf(context).bottom,
        textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
        children: [
          RepaintBoundary(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: Padding(padding: boxPadding, child: sourceChild),
              ),
            ),
          ),
          RepaintBoundary(
            child: Material(
              type: MaterialType.transparency,
              child: Builder(builder: popupBuilder),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    animation?.removeStatusListener(_handleRouteStatus);
    _morph?.dispose();
    _handedOff.dispose();
    super.dispose();
  }
}

class _FlowMorph extends MultiChildRenderObjectWidget {
  const _FlowMorph({
    required this.animation,
    required this.hidden,
    required this.sourceKey,
    required this.sourceSize,
    required this.boxDecoration,
    required this.popupDecoration,
    required this.barrierColor,
    required this.stretch,
    required this.devicePixelRatio,
    required this.keyboardInset,
    required this.textDirection,
    required super.children,
  });

  final AnimationController animation;

  /// True once this popup has handed its motion over to a reopened one.
  final ValueListenable<bool> hidden;
  final GlobalKey sourceKey;
  final Size sourceSize;
  final BoxDecoration boxDecoration;
  final BoxDecoration popupDecoration;
  final Color barrierColor;
  final double stretch;
  final double devicePixelRatio;
  final double keyboardInset;
  final TextDirection textDirection;

  @override
  _RenderFlowMorph createRenderObject(BuildContext context) {
    return _RenderFlowMorph(
      animation: animation,
      hidden: hidden,
      sourceKey: sourceKey,
      sourceSize: sourceSize,
      boxDecoration: boxDecoration,
      popupDecoration: popupDecoration,
      barrierColor: barrierColor,
      stretch: stretch,
      devicePixelRatio: devicePixelRatio,
      keyboardInset: keyboardInset,
      textDirection: textDirection,
    );
  }

  @override
  void updateRenderObject(BuildContext context, _RenderFlowMorph renderObject) {
    renderObject
      ..animation = animation
      ..hidden = hidden
      ..sourceKey = sourceKey
      ..boxDecoration = boxDecoration
      ..popupDecoration = popupDecoration
      ..barrierColor = barrierColor
      ..stretch = stretch
      ..devicePixelRatio = devicePixelRatio
      ..keyboardInset = keyboardInset
      ..textDirection = textDirection;
  }
}

class _MorphParentData extends ContainerBoxParentData<RenderBox> {}

/// Lays out the source copy (first child) at the source size and the popup
/// content (last child) at the popup size, then paints both inside a card
/// whose rect, decoration and clip follow [animation].
///
/// Animation ticks only call [markNeedsPaint]; child offsets are updated in
/// [paint] (like [RenderFlow]) so hit testing and [applyPaintTransform] stay
/// correct without a layout pass per frame.
class _RenderFlowMorph extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _MorphParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _MorphParentData> {
  _RenderFlowMorph({
    required AnimationController animation,
    required ValueListenable<bool> hidden,
    required GlobalKey sourceKey,
    required Size sourceSize,
    required BoxDecoration boxDecoration,
    required BoxDecoration popupDecoration,
    required Color barrierColor,
    required double stretch,
    required double devicePixelRatio,
    required double keyboardInset,
    required TextDirection textDirection,
  })  : _animation = animation,
        _hidden = hidden,
        _sourceKey = sourceKey,
        _sourceSize = sourceSize,
        _boxDecoration = boxDecoration,
        _popupDecoration = popupDecoration,
        _barrierColor = barrierColor,
        _stretch = stretch,
        _devicePixelRatio = devicePixelRatio,
        _keyboardInset = keyboardInset,
        _textDirection = textDirection;

  // Same layout rules as the previous implementation.
  static const double _widthFactor = 0.8;
  static const double _heightFactor = 0.6;
  static const double _verticalReserve = 140;
  static const double _keyboardGap = 20;
  static const double _minTop = 100;

  ValueListenable<bool> _hidden;
  set hidden(ValueListenable<bool> value) {
    if (value == _hidden) return;
    if (attached) _unlisten();
    _hidden = value;
    if (attached) _listen();
    markNeedsPaint();
  }

  AnimationController _animation;
  set animation(AnimationController value) {
    if (value == _animation) return;
    if (attached) _unlisten();
    _animation = value;
    if (attached) _listen();
    markNeedsPaint();
  }

  GlobalKey _sourceKey;
  set sourceKey(GlobalKey value) {
    if (value == _sourceKey) return;
    _sourceKey = value;
    markNeedsPaint();
  }

  BoxDecoration _boxDecoration;
  set boxDecoration(BoxDecoration value) {
    if (value == _boxDecoration) return;
    _boxDecoration = value;
    markNeedsPaint();
  }

  BoxDecoration _popupDecoration;
  set popupDecoration(BoxDecoration value) {
    if (value == _popupDecoration) return;
    _popupDecoration = value;
    markNeedsPaint();
  }

  Color _barrierColor;
  set barrierColor(Color value) {
    if (value == _barrierColor) return;
    _barrierColor = value;
    markNeedsPaint();
  }

  double _stretch;
  set stretch(double value) {
    if (value == _stretch) return;
    _stretch = value;
    markNeedsPaint();
  }

  double _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (value == _devicePixelRatio) return;
    _devicePixelRatio = value;
    markNeedsPaint();
  }

  double _keyboardInset;
  set keyboardInset(double value) {
    if (value == _keyboardInset) return;
    _keyboardInset = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsPaint();
  }

  /// Size the source copy is laid out at; refreshed when the animation
  /// changes direction so a resized source (e.g. rotation) is matched.
  Size _sourceSize;

  /// Last known source rect in this box's coordinates; used as a fallback if
  /// the source is no longer in the tree.
  Rect? _lastSourceRect;
  Rect _targetRect = Rect.zero;

  // Geometry of the last painted frame, used for hit testing.
  RRect? _cardRRect;
  Path? _cardPath;

  /// Raster of the card for the current frame while it is being warped, and
  /// the shader sampling it. Kept until the next frame, then released.
  ui.Image? _warpImage;
  ui.ImageShader? _warpShader;

  void _releaseWarpImage() {
    _warpShader?.dispose();
    _warpShader = null;
    _warpImage?.dispose();
    _warpImage = null;
  }

  BoxPainter? _decorationPainter;
  BoxDecoration? _paintedDecoration;
  final LayerHandle<ClipRRectLayer> _clipRRectLayer =
      LayerHandle<ClipRRectLayer>();
  final LayerHandle<ClipPathLayer> _clipPathLayer = LayerHandle<ClipPathLayer>();
  final LayerHandle<OpacityLayer> _sourceOpacityLayer =
      LayerHandle<OpacityLayer>();
  final LayerHandle<OpacityLayer> _contentOpacityLayer =
      LayerHandle<OpacityLayer>();

  void _listen() {
    _animation.addListener(markNeedsPaint);
    _animation.addStatusListener(_handleStatus);
    _hidden.addListener(markNeedsPaint);
  }

  void _unlisten() {
    _animation.removeListener(markNeedsPaint);
    _animation.removeStatusListener(_handleStatus);
    _hidden.removeListener(markNeedsPaint);
  }

  void _handleStatus(AnimationStatus status) {
    // Called from the ticker, outside layout/paint, so reading the source's
    // size is allowed here.
    final RenderBox? box = _sourceBox;
    if (box != null && box.size != _sourceSize) {
      _sourceSize = box.size;
      markNeedsLayout();
    }
  }

  RenderBox? get _sourceBox {
    final RenderObject? box = _sourceKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.attached && box.hasSize) return box;
    return null;
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _MorphParentData) {
      child.parentData = _MorphParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _listen();
  }

  @override
  void detach() {
    _unlisten();
    super.detach();
  }

  @override
  void dispose() {
    _decorationPainter?.dispose();
    _decorationPainter = null;
    _releaseWarpImage();
    _clipRRectLayer.layer = null;
    _clipPathLayer.layer = null;
    _sourceOpacityLayer.layer = null;
    _contentOpacityLayer.layer = null;
    super.dispose();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    final RenderBox source = firstChild!;
    final RenderBox content = lastChild!;

    source.layout(BoxConstraints.tight(_sourceSize));

    final double width = size.width * _widthFactor;
    final double maxHeight = math.max(
      0.0,
      math.min(
        size.height * _heightFactor,
        size.height - _verticalReserve - _keyboardInset,
      ),
    );

    // Natural height first (the popup hugs its content), then clamp. The
    // content only relayouts when these constraints change (keyboard, size),
    // never during the morph itself.
    content.layout(
      BoxConstraints.tightFor(width: width),
      parentUsesSize: true,
    );
    if (content.size.height > maxHeight) {
      content.layout(
        BoxConstraints.tightFor(width: width, height: maxHeight),
        parentUsesSize: true,
      );
    }
    final double height = content.size.height;

    double top = (size.height - height) / 2;
    if (_keyboardInset > 0) {
      final double overlap = top + height - (size.height - _keyboardInset);
      if (overlap > 0) {
        top = math.min(top, math.max(_minTop, top - overlap - _keyboardGap));
      }
    }
    _targetRect = Rect.fromLTWH((size.width - width) / 2, top, width, height);
  }

  /// Live rect of the source box in this render box's coordinate space.
  Rect _sourceRect() {
    final RenderBox? box = _sourceBox;
    if (box != null) {
      final Offset topLeft = globalToLocal(box.localToGlobal(Offset.zero));
      final Offset bottomRight = globalToLocal(
        box.localToGlobal(box.size.bottomRight(Offset.zero)),
      );
      _lastSourceRect = Rect.fromPoints(topLeft, bottomRight);
    }
    return _lastSourceRect ??
        Rect.fromCenter(
          center: _targetRect.center,
          width: _sourceSize.width,
          height: _sourceSize.height,
        );
  }

  static double _interval(double t, double begin, double end) =>
      ((t - begin) / (end - begin)).clamp(0.0, 1.0);

  void _paintFaded(
    PaintingContext context,
    Offset offset,
    RenderBox child,
    double opacity,
    LayerHandle<OpacityLayer> handle,
  ) {
    final int alpha = (opacity * 255).round();
    final Offset childOffset = (child.parentData! as _MorphParentData).offset;
    if (alpha == 0) {
      handle.layer = null;
      return;
    }
    if (alpha == 255) {
      handle.layer = null;
      context.paintChild(child, offset + childOffset);
      return;
    }
    handle.layer = context.pushOpacity(
      offset + childOffset,
      alpha,
      (PaintingContext context, Offset offset) =>
          context.paintChild(child, offset),
      oldLayer: handle.layer,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_hidden.value) {
      _releaseWarpImage();
      _cardRRect = null;
      _cardPath = null;
      return;
    }
    final RenderBox source = firstChild!;
    final RenderBox content = lastChild!;
    final double t = _animation.value;
    final double tc = t.clamp(0.0, 1.0);

    // Rect follows the (possibly overshooting) spring; decoration and fades
    // use the clamped value.
    final Rect sourceRect = _sourceRect();
    final Rect rect = Rect.lerp(sourceRect, _targetRect, t)!;
    final BoxDecoration decoration =
        BoxDecoration.lerp(_boxDecoration, _popupDecoration, tc)!;

    // Both children stay at their own laid-out size, centred in the card; the
    // only deformation is the warp below, applied to the rendered card as a
    // whole (shape and content alike).
    final Offset center = rect.center;
    (source.parentData! as _MorphParentData).offset =
        center - source.size.center(Offset.zero);
    (content.parentData! as _MorphParentData).offset =
        center - content.size.center(Offset.zero);

    final double dim = _barrierColor.a * tc;
    if (dim > 0) {
      context.canvas.drawRect(
        offset & size,
        Paint()..color = _barrierColor.withValues(alpha: dim),
      );
    }

    final _Warp? warp = _computeWarp(sourceRect, rect, t);
    if (warp == null) {
      _releaseWarpImage();
      _paintCard(context, offset, rect, decoration, tc);
      return;
    }

    // Render the card (decoration, shadow, clip, faded children) into an
    // offscreen image, then draw that image through a deformed mesh. This is
    // the same snapshot technique SnapshotWidget uses for page transitions,
    // and only runs while the card is in flight.
    final Rect bounds = _cardBounds(rect, decoration);
    final OffsetLayer layer = OffsetLayer();
    final PaintingContext snapshotContext = PaintingContext(layer, bounds);
    _paintCard(snapshotContext, -bounds.topLeft, rect, decoration, tc);
    // ignore: invalid_use_of_protected_member
    snapshotContext.stopRecordingIfNeeded();
    final ui.Image image = layer.toImageSync(
      Offset.zero & bounds.size,
      pixelRatio: _devicePixelRatio,
    );
    layer.dispose();

    _releaseWarpImage();
    _warpImage = image;
    final ui.ImageShader shader = ui.ImageShader(
      image,
      TileMode.decal,
      TileMode.decal,
      Matrix4.diagonal3Values(
        1 / _devicePixelRatio,
        1 / _devicePixelRatio,
        1,
      ).storage,
      filterQuality: FilterQuality.low,
    );
    _warpShader = shader;

    final ui.Vertices vertices = _warpMesh(bounds, rect, warp);
    final Canvas canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx + bounds.left, offset.dy + bounds.top);
    canvas.drawVertices(vertices, BlendMode.srcOver, Paint()..shader = shader);
    canvas.restore();
    vertices.dispose();
  }

  /// The card rect grown to include its shadows, so they are rasterised too.
  Rect _cardBounds(Rect rect, BoxDecoration decoration) {
    double extent = 1;
    for (final BoxShadow shadow in decoration.boxShadow ?? const <BoxShadow>[]) {
      extent = math.max(
        extent,
        shadow.blurSigma * 3 + shadow.spreadRadius + shadow.offset.distance,
      );
    }
    final double borderWidth = decoration.border?.dimensions
            .resolve(_textDirection)
            .collapsedSize
            .longestSide ??
        0;
    final Rect r = rect.inflate(extent + borderWidth);
    return Rect.fromLTRB(
      r.left.floorToDouble(),
      r.top.floorToDouble(),
      r.right.ceilToDouble(),
      r.bottom.ceilToDouble(),
    );
  }

  /// Describes how the card is pulled this frame, or null when it is at rest.
  ///
  /// The amount depends only on *where* the card is on its trip (the same
  /// spring value that interpolates its rect), so at any given position the
  /// card has exactly the same shape whether it is opening or closing:
  /// closing is the opening played back, and a close that interrupts an
  /// open changes shape continuously. The pulse 6.75·t·(1−t)² is 0 at the
  /// source, peaks while the card is still small (a third of the way) and
  /// lands flat on the popup, so the spring's bounce there barely shows.
  ///
  /// Exactly one edge is pulled: whichever of top, bottom, left or right
  /// faces the popup centre (never a corner). That edge grows toward the
  /// side the centre lies on (both ways when it is straight ahead), more the
  /// farther the source is from the centre, and leads slightly toward it.
  /// The two adjacent sides bow inward evenly, most in the middle of the
  /// side. The growth is capped so the card never leaves the screen.
  _Warp? _computeWarp(Rect sourceRect, Rect rect, double t) {
    if (_stretch <= 0 || rect.width <= 0 || rect.height <= 0) return null;
    if (!_animation.isAnimating) return null;
    final double p = t.clamp(0.0, 1.0);
    final double envelope = 6.75 * p * (1 - p) * (1 - p);
    if (envelope < 0.002) return null;

    final Offset towardCenter = _targetRect.center - sourceRect.center;
    final double nx = towardCenter.dx / (size.width / 2);
    final double ny = towardCenter.dy / (size.height / 2);
    final double strength = math.min(1.0, math.sqrt(nx * nx + ny * ny));
    if (strength < 0.001) return null;

    final bool vertical = towardCenter.dy.abs() >= towardCenter.dx.abs();
    final bool positive = vertical ? towardCenter.dy > 0 : towardCenter.dx > 0;
    final double cross = vertical ? nx : ny;
    // Share of the growth on the positive (right / down) end of the edge.
    final double share = (0.5 + 0.75 * cross).clamp(0.0, 1.0);
    final double amount = _stretch * envelope * strength;
    final double edgeLength = vertical ? rect.width : rect.height;
    final double depth = vertical ? rect.height : rect.width;

    // Room between the card and the screen edges along the pulled edge.
    final double roomMinus = math.max(
      0.0,
      (vertical ? rect.left : rect.top) - _screenMargin,
    );
    final double roomPlus = math.max(
      0.0,
      (vertical ? size.width - rect.right : size.height - rect.bottom) -
          _screenMargin,
    );
    return _Warp(
      vertical: vertical,
      positive: positive,
      growPlus: math.min(amount * edgeLength * share, roomPlus),
      growMinus: math.min(amount * edgeLength * (1 - share), roomMinus),
      lead: amount * depth * 0.18,
    );
  }

  /// Gap kept between the deformed card and the screen edges.
  static const double _screenMargin = 8;

  static const int _meshColumns = 24;
  static const int _meshRows = 24;
  static Uint16List? _meshIndices;

  static Uint16List _indices() {
    return _meshIndices ??= () {
      final Uint16List indices = Uint16List(_meshColumns * _meshRows * 6);
      int i = 0;
      for (int r = 0; r < _meshRows; r++) {
        for (int c = 0; c < _meshColumns; c++) {
          final int a = r * (_meshColumns + 1) + c;
          final int b = a + 1;
          final int d = a + _meshColumns + 1;
          final int e = d + 1;
          indices
            ..[i++] = a
            ..[i++] = b
            ..[i++] = d
            ..[i++] = b
            ..[i++] = e
            ..[i++] = d;
        }
      }
      return indices;
    }();
  }

  /// Grid over [bounds] (in bounds-local coordinates) whose texture
  /// coordinates are the undeformed points and whose positions are warped.
  ui.Vertices _warpMesh(Rect bounds, Rect rect, _Warp warp) {
    const int count = (_meshColumns + 1) * (_meshRows + 1);
    final Float32List positions = Float32List(count * 2);
    final Float32List texture = Float32List(count * 2);
    int i = 0;
    for (int r = 0; r <= _meshRows; r++) {
      final double y = bounds.height * r / _meshRows;
      for (int c = 0; c <= _meshColumns; c++) {
        final double x = bounds.width * c / _meshColumns;
        texture[i] = x;
        texture[i + 1] = y;
        final Offset moved = warp.displace(
          Offset(x + bounds.left, y + bounds.top),
          rect,
        );
        positions[i] = moved.dx - bounds.left;
        positions[i + 1] = moved.dy - bounds.top;
        i += 2;
      }
    }
    return ui.Vertices.raw(
      VertexMode.triangles,
      positions,
      textureCoordinates: texture,
      indices: _indices(),
    );
  }

  void _paintCard(
    PaintingContext context,
    Offset offset,
    Rect rect,
    BoxDecoration decoration,
    double tc,
  ) {
    final RenderBox source = firstChild!;
    final RenderBox content = lastChild!;
    if (_paintedDecoration != decoration) {
      _decorationPainter?.dispose();
      _decorationPainter = decoration.createBoxPainter(markNeedsPaint);
      _paintedDecoration = decoration;
    }
    _decorationPainter!.paint(
      context.canvas,
      offset + rect.topLeft,
      ImageConfiguration(size: rect.size, textDirection: _textDirection),
    );

    void paintCard(PaintingContext context, Offset offset) {
      _paintFaded(
        context,
        offset,
        source,
        1 - _interval(tc, 0.0, 0.3),
        _sourceOpacityLayer,
      );
      _paintFaded(
        context,
        offset,
        content,
        _interval(tc, 0.1, 0.55),
        _contentOpacityLayer,
      );
    }

    if (decoration.shape == BoxShape.circle) {
      final Path path = decoration.getClipPath(rect, _textDirection);
      _cardPath = path;
      _cardRRect = null;
      _clipRRectLayer.layer = null;
      _clipPathLayer.layer = context.pushClipPath(
        needsCompositing,
        offset,
        rect,
        path,
        paintCard,
        oldLayer: _clipPathLayer.layer,
      );
    } else {
      final RRect rrect =
          (decoration.borderRadius?.resolve(_textDirection) ??
                  BorderRadius.zero)
              .toRRect(rect);
      _cardRRect = rrect;
      _cardPath = null;
      _clipPathLayer.layer = null;
      _clipRRectLayer.layer = context.pushClipRRect(
        needsCompositing,
        offset,
        rect,
        rrect,
        paintCard,
        oldLayer: _clipRRectLayer.layer,
      );
    }
  }

  bool _cardContains(Offset position) =>
      _cardRRect?.contains(position) ?? _cardPath?.contains(position) ?? false;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // Outside the card the barrier below receives the event. (While the card
    // is warped mid-flight, hits use its undeformed shape.)
    if (!_cardContains(position)) return false;
    if (_animation.status.isForwardOrCompleted) {
      final RenderBox content = lastChild!;
      result.addWithPaintOffset(
        offset: (content.parentData! as _MorphParentData).offset,
        position: position,
        hitTest: (BoxHitTestResult result, Offset transformed) =>
            content.hitTest(result, position: transformed),
      );
    }
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}

/// One frame's pull of a single card edge; see `_computeWarp`.
class _Warp {
  const _Warp({
    required this.vertical,
    required this.positive,
    required this.growPlus,
    required this.growMinus,
    required this.lead,
  });

  /// Whether the pulled edge is top/bottom (true) or left/right (false).
  final bool vertical;

  /// Whether it is the bottom/right edge (true) or the top/left one.
  final bool positive;

  /// How far the edge's right/bottom end and left/top end extend.
  final double growPlus;
  final double growMinus;

  /// How far the pulled edge moves ahead in the pull direction.
  final double lead;

  /// How far the sides bow in: the middle of a side lags the straight line
  /// between its ends by `_curviness / 4` of the edge growth.
  static const double _curviness = 0.5;

  /// Even bow from the far edge (0) to the pulled edge (1): a parabola, so
  /// the curvature is the same all along the side and deepest in its middle,
  /// with no kinks near either end.
  double _bend(double a) {
    final double t = a.clamp(0.0, 1.0);
    return t - _curviness * t * (1 - t);
  }

  Offset displace(Offset p, Rect rect) {
    final double u = (p.dx - rect.left) / rect.width;
    final double v = (p.dy - rect.top) / rect.height;
    // a: 0 on the far edge, 1 on the pulled edge. c: position along it.
    final double a = vertical ? (positive ? v : 1 - v) : (positive ? u : 1 - u);
    final double c = (vertical ? u : v).clamp(0.0, 1.0);
    final double f = _bend(a);
    final double along = f * (c * (growPlus + growMinus) - growMinus);
    final double ahead = f * lead * (positive ? 1 : -1);
    return vertical
        ? Offset(p.dx + along, p.dy + ahead)
        : Offset(p.dx + ahead, p.dy + along);
  }
}
