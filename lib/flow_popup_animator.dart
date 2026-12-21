import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A [CurvedAnimation] preset for the `flow_box_popup` morph transition.
///
/// Wraps a parent [AnimationController] with configurable forward and reverse
/// easing curves. By default it uses [FlowSpringCurve] (a lightly
/// under-damped, iOS-like spring) when opening and its
/// [Curve.flipped] counterpart when closing, so both directions start moving
/// immediately and settle softly at their end point.
///
/// Example:
/// ```dart
/// final animator = FlowPopupAnimator(
///   parent: controller,
///   curve: Curves.easeInOutQuart,
///   reverseCurve: Curves.easeOutCubic,
/// );
/// ```
class FlowPopupAnimator extends CurvedAnimation {
  /// Creates a [FlowPopupAnimator].
  ///
  /// - [parent]: The [AnimationController] driving the popup animation.
  /// - [curve]: Forward easing curve. Defaults to [FlowSpringCurve].
  /// - [reverseCurve]: Reverse easing curve. Defaults to the flipped spring,
  ///   so closing also behaves like a spring released toward the source.
  FlowPopupAnimator({
    required super.parent,
    super.curve = const FlowSpringCurve(),
    Curve reverseCurve = const FlippedCurve(FlowSpringCurve()),
  }) : super(reverseCurve: reverseCurve);
}

/// Step response of a damped spring, normalised to the unit interval.
///
/// The spring is sized so that it settles (to within ~0.1%) exactly at the
/// end of the animation's duration, which means the duration only changes how
/// fast the spring is, never its shape. With the default [dampingRatio] the
/// motion overshoots by roughly 4% and settles with one soft bounce.
class FlowSpringCurve extends Curve {
  /// Creates a spring curve. [dampingRatio] must be in the open range (0, 1).
  const FlowSpringCurve({this.dampingRatio = 0.72})
      : assert(dampingRatio > 0 && dampingRatio < 1);

  /// Damping ratio (ζ) of the spring: lower values overshoot more.
  final double dampingRatio;

  // ζ·ω·T, chosen so the envelope has decayed to e^-6.9 ≈ 0.1% at t = 1.
  static const double _decay = 6.9;

  double _raw(double t) {
    final double a = _decay * t;
    final double ratio =
        math.sqrt(1 - dampingRatio * dampingRatio) / dampingRatio;
    final double b = a * ratio;
    return 1 - math.exp(-a) * (math.cos(b) + math.sin(b) / ratio);
  }

  @override
  double transformInternal(double t) {
    // Remove the tiny residual at t = 1 linearly so the curve ends exactly on
    // 1 without a visible jump on the last frame.
    return _raw(t) - t * (_raw(1) - 1);
  }
}
