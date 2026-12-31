import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'flow_menu.dart';
import 'flow_popup_route.dart';

export 'flow_menu.dart' show FlowDropDownItem, FlowMenuItem;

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
///
/// See also [FlowBoxPopup.menu], for a list of actions, and
/// [FlowBoxPopup.dropdown], for picking one value of type [T]. The type
/// argument only matters for the dropdown, where it is inferred.
class FlowBoxPopup<T> extends StatefulWidget {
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
  })  : _isMenu = false,
        _enabled = true,
        _menuItems = null,
        _dropDown = null,
        _menuWidth = null,
        barrierColor = barrierColor ?? Colors.black.withValues(alpha: 0.6);

  const FlowBoxPopup._menu({
    super.key,
    required this.child,
    required this.popupBuilder,
    required this.boxDecoration,
    required this.popupDecoration,
    required this.boxPadding,
    required this.duration,
    required this.barrierColor,
    required this.stretch,
    required double? menuWidth,
    bool enabled = true,
    List<FlowMenuItem>? menuItems,
    _DropDown<T>? dropDown,
  })  : _isMenu = true,
        _enabled = enabled,
        _menuItems = menuItems,
        _dropDown = dropDown,
        _menuWidth = menuWidth;

  final bool _isMenu;
  final bool _enabled;
  final List<FlowMenuItem>? _menuItems;
  final _DropDown<T>? _dropDown;
  final double? _menuWidth;

  /// A box that opens into a list of actions.
  ///
  /// The menu grows out of the box where it stands, downward or upward
  /// depending on the room, and scrolls when it is too long. Tapping an item
  /// closes the menu and calls its [FlowMenuItem.onTap].
  ///
  /// Without a [popupDecoration] the menu is a rounded card with a shadow,
  /// white in light themes and dark grey in dark ones. The text is light or
  /// dark to stand out from the color of the card.
  ///
  /// ```dart
  /// FlowBoxPopup.menu(
  ///   items: [
  ///     FlowMenuItem(label: 'Edit', onTap: edit),
  ///     FlowMenuItem(label: 'Delete', onTap: delete),
  ///   ],
  ///   child: const Icon(Icons.more_horiz),
  /// )
  /// ```
  factory FlowBoxPopup.menu({
    Key? key,
    required Widget child,
    required List<FlowMenuItem> items,
    double? menuWidth,
    BoxDecoration? boxDecoration,
    BoxDecoration? popupDecoration,
    EdgeInsetsGeometry boxPadding =
        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    Duration duration = const Duration(milliseconds: 500),
    Color barrierColor = Colors.transparent,
    double stretch = 0.4,
  }) {
    return FlowBoxPopup._menu(
      key: key,
      boxDecoration: boxDecoration,
      popupDecoration: popupDecoration,
      boxPadding: boxPadding,
      duration: duration,
      barrierColor: barrierColor,
      stretch: stretch,
      menuWidth: menuWidth,
      enabled: items.isNotEmpty,
      menuItems: items,
      // Built by the state, which knows the color of the card.
      popupBuilder: (context) => const SizedBox.shrink(),
      child: child,
    );
  }

  /// A box that opens into a list of values to pick one from.
  ///
  /// The dropdown starts on the item whose value equals [initialValue], or on
  /// the first one when it is null or not in [items], without calling
  /// [onSelect]. It then remembers the picked item, until it is given a
  /// different [initialValue]. The list opens with that item lying on the
  /// box, inside a highlighted frame, and the other items above and below it.
  /// It shifts when it would leave the screen, and scrolls when it is too
  /// long. Tapping an item closes the list and calls [onSelect] with its value.
  ///
  /// The list is as wide as its longest label, or as the box if that is wider.
  /// Only the visible items are built, so long lists open quickly. Labels are
  /// kept on one line.
  ///
  /// Styled like [FlowBoxPopup.menu].
  ///
  /// Without a [child], the box shows the label of the current item next to an
  /// arrow. The dropdown does not open while [items] is empty.
  ///
  /// ```dart
  /// FlowBoxPopup<User>.dropdown(
  ///   initialValue: currentUser,
  ///   onSelect: (user) => print(user.id),
  ///   items: [
  ///     for (final user in users)
  ///       FlowDropDownItem(value: user, label: user.name),
  ///   ],
  /// )
  /// ```
  factory FlowBoxPopup.dropdown({
    Key? key,
    required List<FlowDropDownItem<T>> items,
    required ValueChanged<T> onSelect,
    T? initialValue,
    Widget? child,
    double? menuWidth,
    BoxDecoration? boxDecoration,
    BoxDecoration? popupDecoration,
    EdgeInsetsGeometry boxPadding =
        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    Duration duration = const Duration(milliseconds: 500),
    Color barrierColor = Colors.transparent,
    double stretch = 0.4,
  }) {
    return FlowBoxPopup._menu(
      key: key,
      boxDecoration: boxDecoration,
      popupDecoration: popupDecoration,
      boxPadding: boxPadding,
      duration: duration,
      barrierColor: barrierColor,
      stretch: stretch,
      menuWidth: menuWidth,
      enabled: items.isNotEmpty,
      dropDown: _DropDown<T>(
        items: items,
        onSelect: onSelect,
        initialValue: initialValue,
        showsLabel: child == null,
      ),
      // Both are built by the state, which knows the picked item.
      popupBuilder: (context) => const SizedBox.shrink(),
      child: child ?? const SizedBox.shrink(),
    );
  }

  @override
  State<FlowBoxPopup<T>> createState() => _FlowBoxPopupState<T>();
}

/// What [FlowBoxPopup.dropdown] adds to a menu.
class _DropDown<T> {
  const _DropDown({
    required this.items,
    required this.onSelect,
    required this.initialValue,
    required this.showsLabel,
  });

  final List<FlowDropDownItem<T>> items;
  final ValueChanged<T> onSelect;

  /// Value to start on; null for the first item.
  final T? initialValue;

  /// Whether the box shows the picked label instead of a custom child.
  final bool showsLabel;
}

/// Manages popup lifecycle: pushes a [FlowPopupRoute] that morphs the box into
/// the popup, and hides the box for exactly as long as that route is visible.
class _FlowBoxPopupState<T> extends State<FlowBoxPopup<T>> {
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

  /// Item picked in a dropdown, wrapped so that null can be a value too.
  ({T value})? _picked;

  /// Item the dropdown is on: the picked one, else the initial one, else the
  /// first (also when the wanted one is gone). -1 when there are no items.
  int get _currentIndex {
    final items = widget._dropDown!.items;
    if (items.isEmpty) return -1;
    final picked = _picked;
    final initial = widget._dropDown!.initialValue;
    if (picked == null && initial == null) return 0;
    final T? value = picked == null ? initial : picked.value;
    return math.max(0, items.indexWhere((item) => item.value == value));
  }

  /// Content of the box.
  Widget get _child {
    final dropDown = widget._dropDown;
    if (dropDown == null || !dropDown.showsLabel) return widget.child;
    final int index = _currentIndex;
    return FlowDropDownField(
      label: index < 0 ? '' : dropDown.items[index].label,
      background: widget.boxDecoration?.color,
    );
  }

  /// Content of the popup. For a menu or dropdown, fixed when it opens.
  WidgetBuilder _popupBuilder() {
    final Color? background = _popDecoration.color;
    final menuItems = widget._menuItems;
    if (menuItems != null) {
      return (context) => FlowMenuList(items: menuItems, background: background);
    }
    final dropDown = widget._dropDown;
    if (dropDown == null) return widget.popupBuilder;
    final int index = _currentIndex;
    return (context) => FlowDropDownList<T>(
          items: dropDown.items,
          selectedIndex: index,
          background: background,
          onSelect: (value) {
            if (mounted) {
              setState(() => _picked = (value: value));
              _refreshSource();
            }
            dropDown.onSelect(value);
          },
        );
  }

  /// The box changed under an open popup (typically: the picked value). Waits
  /// for its new layout, then lets the card fly back as the new box.
  void _refreshSource() {
    if (_route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _childKey.currentContext?.findRenderObject();
      if (mounted && box is RenderBox && box.hasSize) {
        _route?.updateSource(_child, box.size);
      }
    });
  }

  @override
  void didUpdateWidget(covariant FlowBoxPopup<T> oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.boxDecoration != widget.boxDecoration ||
        oldWidget.popupDecoration != widget.popupDecoration) {
      _resolveDecorations(context);
    }

    // A new initial value comes from outside and replaces the picked one.
    final bool initialChanged =
        oldWidget._dropDown?.initialValue != widget._dropDown?.initialValue;
    if (initialChanged) _picked = null;

    if (initialChanged || oldWidget.child != widget.child) _refreshSource();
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
        (widget._isMenu
            ? flowMenuDecoration(theme.brightness)
            : BoxDecoration(
                color: defaultColor,
                borderRadius: defaultRadius,
              ));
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
    FlowDragPull initialPull = (offset: Offset.zero, shrink: 0);
    final previous = _route;
    if (previous != null) {
      if (!previous.isClosing) return;
      final state = previous.handOff();
      initialValue = state.value;
      initialVelocity = state.velocity;
      initialPull = state.pull;
      previous.animation?.removeStatusListener(_handleRouteStatus);
      _route = null;
    }

    final navigator = Navigator.of(context);
    final route = FlowPopupRoute<void>(
      sourceKey: _childKey,
      sourceSize: box.size,
      sourceChild: _child,
      boxDecoration: _childDecoration,
      popupDecoration: _popDecoration,
      boxPadding: widget.boxPadding,
      popupBuilder: _popupBuilder(),
      duration: widget.duration,
      stretch: widget.stretch,
      barrierColor: widget.barrierColor,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      initialValue: initialValue,
      initialVelocity: initialVelocity,
      initialPull: initialPull,
      isMenu: widget._isMenu,
      menuWidth: widget._menuWidth,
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
      onTap: widget._enabled ? _showPopup : null,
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
              child: _child,
            ),
          ),
        ),
      ),
    );
  }
}
