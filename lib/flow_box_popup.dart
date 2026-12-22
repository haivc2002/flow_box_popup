import 'package:flutter/material.dart';

import 'flow_popup_route.dart';

/// A smart animated popup widget that morphs from a child widget into
/// a floating overlay with smooth decoration transitions.
///
/// Ideal for contextual menus, tooltips, or detail previews that expand
/// above existing content with animated size, position, and decoration
/// interpolation. Automatically adjusts when the keyboard appears.
///
/// Uses [BoxDecoration] for styling both the child and popup states,
/// enabling seamless lerp transitions via [BoxDecoration.lerp].
///
/// Example:
/// ```dart
/// FlowBoxPopup(
///   child: Text("Tap Me"),
///   popupBuilder: (context) => ListView(
///     shrinkWrap: true,
///     children: [TextField(), SizedBox(height: 300)],
///   ),
/// );
/// ```
class FlowBoxPopup extends StatefulWidget {
  /// The child widget that triggers the popup when tapped.
  final Widget child;

  /// The [BoxDecoration] applied to the child widget in its resting state.
  /// Falls back to a theme-based default if `null`.
  final BoxDecoration? boxDecoration;

  /// The [BoxDecoration] applied to the popup in its fully expanded state.
  /// Falls back to a theme-based default if `null`.
  final BoxDecoration? popupDecoration;

  /// Inner padding for the child widget content.
  final EdgeInsetsGeometry boxPadding;

  /// The duration of the popup animation.
  final Duration duration;

  /// Builder that constructs the popup's inner content when expanded.
  final Widget Function(BuildContext context) popupBuilder;
  /// The color of the dimmed background behind the popup overlay.
  final Color barrierColor;

  /// How strongly the box is pulled toward the popup centre while flying:
  /// the one edge (top, bottom, left or right) facing the centre is pulled
  /// longer, scaled by how far the box is from that centre. `0` disables it.
  final double stretch;

  FlowBoxPopup({
    super.key,
    required this.child,
    this.boxDecoration,
    this.popupDecoration,
    this.boxPadding = const EdgeInsets.all(8.0),
    this.duration = const Duration(milliseconds: 650),
    required this.popupBuilder,
    Color? barrierColor,
    this.stretch = 0.4,
  }) : barrierColor = barrierColor ?? Colors.black.withValues(alpha: 0.6);

  @override
  State<FlowBoxPopup> createState() => _FlowBoxPopupState();
}

/// Manages popup lifecycle: pushes a [FlowPopupRoute] that morphs the box into
/// the popup, and hides the box for exactly as long as that route is visible.
class _FlowBoxPopupState extends State<FlowBoxPopup> {
  /// Global key used to locate the child widget's render box.
  final GlobalKey _childKey = GlobalKey();

  /// Resolved [BoxDecoration] for the child (resting) state.
  late BoxDecoration _childDecoration;

  /// Resolved [BoxDecoration] for the popup (expanded) state.
  late BoxDecoration _popDecoration;

  /// Whether the child is hidden during popup display.
  bool _isChildHidden = false;

  /// The popup route currently shown from this box, if any.
  FlowPopupRoute<void>? _route;

  @override
  void didUpdateWidget(covariant FlowBoxPopup oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.boxDecoration != widget.boxDecoration ||
        oldWidget.popupDecoration != widget.popupDecoration) {
      _resolveDecorations(context);
    }
  }

  @override
  void dispose() {
    _route?.animation?.removeStatusListener(_handleRouteStatus);
    _route = null;
    super.dispose();
  }

  /// Resolves [BoxDecoration]s by applying widget overrides or theme-based defaults.
  void _resolveDecorations(BuildContext context) {
    final theme = Theme.of(context);
    final defaultColor = theme.colorScheme.surfaceDim;
    const defaultRadius = BorderRadius.all(Radius.circular(10));

    _childDecoration = widget.boxDecoration ??
        BoxDecoration(
          color: defaultColor,
          borderRadius: defaultRadius,
        );

    _popDecoration = widget.popupDecoration ??
        BoxDecoration(
          color: defaultColor,
          borderRadius: defaultRadius,
        );
  }

  /// Pushes the morph route. The box is hidden in the same frame the route
  /// first paints (no delay) and shown again in the frame its reverse
  /// animation is dismissed, so exactly one of the two is ever visible.
  void _showPopup() {
    final RenderObject? box = _childKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;

    // Tapped again while the previous popup is still flying back (or
    // bouncing on the box): take over its spring state so the new popup
    // springs open from exactly where the old one is, without a jump.
    double initialValue = 0;
    double initialVelocity = 0;
    Offset initialOffset = Offset.zero;
    final previous = _route;
    if (previous != null) {
      if (!previous.isClosing) return;
      final state = previous.handOff();
      initialValue = state.value;
      initialVelocity = state.velocity;
      initialOffset = state.offset;
      previous.animation?.removeStatusListener(_handleRouteStatus);
      _route = null;
    }

    final navigator = Navigator.of(context);
    final route = FlowPopupRoute<void>(
      sourceKey: _childKey,
      sourceSize: box.size,
      sourceChild: widget.child,
      boxDecoration: _childDecoration,
      popupDecoration: _popDecoration,
      boxPadding: widget.boxPadding,
      popupBuilder: widget.popupBuilder,
      duration: widget.duration,
      stretch: widget.stretch,
      barrierColor: widget.barrierColor,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      initialValue: initialValue,
      initialVelocity: initialVelocity,
      initialOffset: initialOffset,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
    );
    _route = route;
    navigator.push(route);
    route.animation!.addStatusListener(_handleRouteStatus);
    // Safety net for routes removed without a reverse animation.
    route.completed.whenComplete(() => _releaseRoute(route));
    setState(() => _isChildHidden = true);
  }

  void _handleRouteStatus(AnimationStatus status) {
    final route = _route;
    if (status.isDismissed && route != null) _releaseRoute(route);
  }

  void _releaseRoute(FlowPopupRoute<void> route) {
    if (!identical(route, _route)) return;
    route.animation?.removeStatusListener(_handleRouteStatus);
    _route = null;
    if (mounted) setState(() => _isChildHidden = false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveDecorations(context);
  }

  /// Safely extracts [BorderRadius] from a [BoxDecoration], returning [BorderRadius.zero] if unresolvable.
  BorderRadius _extractBorderRadius(BoxDecoration decoration) {
    final br = decoration.borderRadius;
    if (br is BorderRadius) return br;
    return BorderRadius.zero;
  }

  @override
  Widget build(BuildContext context) {
    _resolveDecorations(context);

    return GestureDetector(
      key: _childKey,
      // Opaque so the box still takes taps while hidden behind a closing
      // popup (to reopen it mid-bounce).
      behavior: HitTestBehavior.opaque,
      onTap: _showPopup,
      child: Visibility(
        visible: !_isChildHidden,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: ClipRRect(
          borderRadius: _extractBorderRadius(_childDecoration),
          clipBehavior: Clip.none,
          child: DecoratedBox(
            decoration: _childDecoration,
            child: Padding(
              padding: widget.boxPadding,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}