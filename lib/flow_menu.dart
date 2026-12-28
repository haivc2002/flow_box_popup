import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Default card of a menu or dropdown: white in light themes, dark grey in
/// dark ones.
BoxDecoration flowMenuDecoration(Brightness brightness) {
  final bool dark = brightness == Brightness.dark;
  return BoxDecoration(
    color: dark ? const Color(0xFF2A2A33) : Colors.white,
    borderRadius: const BorderRadius.all(Radius.circular(18)),
    boxShadow: [
      BoxShadow(
        color: dark ? Colors.black54 : const Color(0x29000000),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

/// Text color that stands out from [background]; the theme's when null.
Color _foregroundOn(Color? background, BuildContext context) {
  if (background == null) return Theme.of(context).colorScheme.onSurface;
  return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? Colors.white
      : Colors.black87;
}

/// One action of a `FlowBoxPopup.menu`.
@immutable
class FlowMenuItem {
  const FlowMenuItem({
    required this.label,
    this.onTap,
    this.leading,
    this.trailing,
    this.enabled = true,
  });

  /// Text of the item.
  final String label;

  /// Called when the item is tapped, as the menu starts closing.
  final VoidCallback? onTap;

  /// Widget before the label, usually an [Icon].
  final Widget? leading;

  /// Widget after the label, usually an [Icon].
  final Widget? trailing;

  /// Whether the item can be tapped.
  final bool enabled;
}

/// One value of a `FlowBoxPopup.dropdown`.
@immutable
class FlowDropDownItem<T> {
  const FlowDropDownItem({
    required this.value,
    required this.label,
    this.enabled = true,
  });

  /// Passed to `onSelect` when the item is picked. Compared with `==` to find
  /// the selected item.
  final T value;

  /// Text of the item, also shown in the default box while it is selected.
  final String label;

  /// Whether the item can be picked.
  final bool enabled;
}

/// Default box of a `FlowBoxPopup.dropdown`: the label and an arrow.
class FlowDropDownField extends StatelessWidget {
  const FlowDropDownField({
    super.key,
    required this.label,
    this.background,
  });

  final String label;

  /// Color behind the field, if known.
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = _foregroundOn(background, context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge?.copyWith(color: color),
          ),
        ),
        const SizedBox(width: 8),
        Icon(Icons.expand_more_rounded, size: 20, color: color),
      ],
    );
  }
}

/// Link between a dropdown's list and the card that places it: which row must
/// sit on the box. Rows are given by their centre, from the top of the list.
class FlowMenuAnchor extends ChangeNotifier {
  double? _openRow;
  double? _pickedRow;

  /// Row the dropdown opens on; null for a plain menu.
  double? get openRow => _openRow;

  /// Row that was tapped, if any.
  double? get pickedRow => _pickedRow;

  /// Where in the card the row's centre should be so that it can lie on the
  /// box without the card leaving the screen. Set while painting.
  double? idealRowCenter;

  void _open(double row) {
    _openRow = row;
    notifyListeners();
  }

  void _pick(double row) {
    _pickedRow = row;
    notifyListeners();
  }
}

/// Hands the route's [FlowMenuAnchor] to the list inside it.
class FlowMenuScope extends InheritedWidget {
  const FlowMenuScope({super.key, required this.anchor, required super.child});

  final FlowMenuAnchor anchor;

  @override
  bool updateShouldNotify(FlowMenuScope oldWidget) => false;
}

const double _listPadding = 6;
const double _rowInset = 6;
const double _rowPadding = 10;
const double _rowMinHeight = 48;

/// Closes the menu around [context]. Returns false, doing nothing, when it is
/// already flying back.
bool _closeMenu(BuildContext context) {
  if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;
  Navigator.of(context).pop();
  return true;
}

/// List of [FlowMenuItem]s shown inside the card of a menu.
class FlowMenuList extends StatelessWidget {
  const FlowMenuList({super.key, required this.items, this.background});

  final List<FlowMenuItem> items;

  /// Color of the card, if known.
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final Color foreground = _foregroundOn(background, context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: _listPadding),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final FlowMenuItem item in items)
              _FlowMenuRow(
                label: item.label,
                leading: item.leading,
                trailing: item.trailing,
                enabled: item.enabled,
                foreground: foreground,
                onTap: () {
                  if (_closeMenu(context)) item.onTap?.call();
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// List of [FlowDropDownItem]s shown inside the card of a dropdown.
///
/// Only the visible rows are built, so opening costs the same however long
/// the list is. For that, all rows have the same height and labels are kept
/// on one line.
class FlowDropDownList<T> extends StatefulWidget {
  const FlowDropDownList({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    this.background,
  });

  final List<FlowDropDownItem<T>> items;

  /// Item drawn in a highlighted frame, lying on the box when the list opens.
  final int selectedIndex;
  final ValueChanged<T> onSelect;

  /// Color of the card, if known.
  final Color? background;

  @override
  State<FlowDropDownList<T>> createState() => _FlowDropDownListState<T>();
}

class _FlowDropDownListState<T> extends State<FlowDropDownList<T>> {
  final ScrollController _scroll = ScrollController();
  FlowMenuAnchor? _anchor;
  double _width = 0;
  double _rowHeight = _rowMinHeight;

  double _rowCenter(int index) => _listPadding + (index + 0.5) * _rowHeight;

  @override
  void initState() {
    super.initState();
    _anchor = context.getInheritedWidgetOfExactType<FlowMenuScope>()?.anchor;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToAnchor());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _measure();
    if (_anchor != null && _anchor!.openRow == null) {
      _anchor!._open(_rowCenter(widget.selectedIndex));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Finds the row height and the list width without building the rows:
  /// measures only the labels with the most characters.
  void _measure() {
    const int samples = 8;
    final List<String> longest = [];
    for (final item in widget.items) {
      final String label = item.label;
      if (longest.length == samples && label.length <= longest.last.length) {
        continue;
      }
      int at = longest.length;
      while (at > 0 && longest[at - 1].length < label.length) {
        at--;
      }
      longest.insert(at, label);
      if (longest.length > samples) longest.removeLast();
    }

    TextStyle style = DefaultTextStyle.of(context)
        .style
        .merge(Theme.of(context).textTheme.bodyLarge);
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final TextPainter painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    double width = 0;
    double height = 0;
    for (final String label in longest) {
      painter
        ..text = TextSpan(text: label, style: style)
        ..layout();
      width = math.max(width, painter.width);
      height = math.max(height, painter.height);
    }
    painter.dispose();
    _width = width.ceilToDouble() + 1 + 2 * (_rowInset + _rowPadding);
    _rowHeight = math.max(_rowMinHeight, height.ceilToDouble() + 16);
  }

  /// Scrolls a long list so that the anchor row can lie on the box.
  void _scrollToAnchor() {
    if (!mounted || !_scroll.hasClients) return;
    final ScrollPosition position = _scroll.position;
    if (position.maxScrollExtent <= 0) return;
    final double row = _rowCenter(widget.selectedIndex);
    final double center =
        _anchor?.idealRowCenter ?? position.viewportDimension / 2;
    position.jumpTo((row - center).clamp(0.0, position.maxScrollExtent));
    _anchor?._open(row - position.pixels);
  }

  void _select(int index) {
    if (!_closeMenu(context)) return;
    _anchor?._pick(_rowCenter(index) - _scroll.offset);
    widget.onSelect(widget.items[index].value);
  }

  @override
  Widget build(BuildContext context) {
    final Color foreground = _foregroundOn(widget.background, context);
    final int count = widget.items.length;
    return SizedBox(
      width: _width,
      height: count * _rowHeight + 2 * _listPadding,
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(vertical: _listPadding),
        itemExtent: _rowHeight,
        itemCount: count,
        itemBuilder: (context, i) => _FlowMenuRow(
          label: widget.items[i].label,
          enabled: widget.items[i].enabled,
          selected: i == widget.selectedIndex,
          singleLine: true,
          foreground: foreground,
          onTap: () => _select(i),
        ),
      ),
    );
  }
}

/// One row of a menu or dropdown.
class _FlowMenuRow extends StatelessWidget {
  const _FlowMenuRow({
    required this.label,
    required this.enabled,
    required this.foreground,
    required this.onTap,
    this.leading,
    this.trailing,
    this.selected = false,
    this.singleLine = false,
  });

  final String label;
  final bool enabled;
  final Color foreground;
  final VoidCallback onTap;
  final Widget? leading;
  final Widget? trailing;
  final bool selected;

  /// Keeps the label on a single line.
  final bool singleLine;

  @override
  Widget build(BuildContext context) {
    final Color color =
        enabled ? foreground : foreground.withValues(alpha: 0.38);
    // Concentric with the default card: its radius less the inset.
    const BorderRadius radius = BorderRadius.all(Radius.circular(12));

    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        selected: selected,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _rowInset),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? foreground.withValues(alpha: 0.14) : null,
              borderRadius: radius,
            ),
            child: InkWell(
              borderRadius: radius,
              splashColor: foreground.withValues(alpha: 0.1),
              highlightColor: foreground.withValues(alpha: 0.08),
              hoverColor: foreground.withValues(alpha: 0.05),
              onTap: enabled ? onTap : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _rowMinHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _rowPadding,
                    vertical: 8,
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(size: 20, color: color),
                    child: Row(
                      children: [
                        if (leading != null) ...[
                          leading!,
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Text(
                            label,
                            maxLines: singleLine ? 1 : null,
                            overflow: singleLine ? TextOverflow.ellipsis : null,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(color: color),
                          ),
                        ),
                        if (trailing != null) ...[
                          const SizedBox(width: 16),
                          trailing!,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
