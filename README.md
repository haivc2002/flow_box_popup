# 🌀 FlowBoxPopup

**FlowBoxPopup** is a custom Flutter widget that turns a tappable box into a **popup that springs open from it** and flies back into it when closed.  
It provides fluid, iOS-like spring transitions, flexible decoration customization (radius, border, shadow, color, padding), and seamless keyboard handling.

---

## Demo

<table align="center">
  <tr>
    <td align="center">
      <img src="https://raw.githubusercontent.com/haivc2002/flow_box_popup/main/demo/demo.gif" width="300" />
      <br><b>Popup</b>
    </td>
    <td align="center">
      <img src="https://raw.githubusercontent.com/haivc2002/flow_box_popup/main/demo/demo2.gif" width="300" />
      <br><b>Menu and dropdown</b>
    </td>
  </tr>
</table>

## 🚀 Features

✅ Spring transition from the source widget (child) into the popup and back, with a light bounce.  
✅ Stretch effect: while flying, the box is pulled from the edge facing the popup, with softly curved sides (adjustable or off).  
✅ Starts instantly on tap: no measuring delay, no flicker between the box and the popup.  
✅ Popup content keeps its real size during the transition (revealed, never squeezed).  
✅ Closing flies back to the box's current position, even after scrolling.  
✅ Drag to dismiss: drag the popup back toward its box to close it, and past the box to squeeze it smaller; other directions are resisted (rubber band).  
✅ Interruptible: close while opening, or tap the box again while it is flying back to reopen it.  
✅ `FlowBoxPopup.menu()`: a list of actions that grows out of its box.  
✅ `FlowBoxPopup.dropdown()`: picks one value of any type, with the current item opening right on the box.  
✅ Fully customizable appearance using standard `BoxDecoration`.  
✅ Automatically sizes the popup to its content and centers it on screen.  
✅ Supports closing via back button, tapping the barrier, or `Navigator.pop(context)`.  
✅ Handles keyboard visibility gracefully (shifts and shrinks to fit). 

---

## 📦 Class Overview

### `FlowBoxPopup`

The main widget that manages the popup display and animation.

#### Parameters

| Name | Type | Description |
|------|------|-------------|
| `child` | `Widget` | **Required.** The base widget that triggers the popup when tapped. |
| `popupBuilder` | `Widget Function(BuildContext)` | **Required.** Builder for the popup content. |
| `boxDecoration` | `BoxDecoration?` | Custom style for the child widget in its resting state. |
| `popupDecoration` | `BoxDecoration?` | Custom style for the popup window in its expanded state. |
| `boxPadding` | `EdgeInsetsGeometry` | Inner padding for the child widget content (Default: `EdgeInsets.all(8.0)`). |
| `duration` | `Duration` | How long the spring takes to settle, opening or closing (Default: `650ms`). |
| `barrierColor` | `Color?` | The color of the dimmed background behind the popup (Default: black at 60% opacity). |
| `stretch` | `double` | Strength of the stretch effect while flying (Default: `0.4`). `0` disables it. |

#### Popup size

The popup is `80%` of the screen width. Its height follows its content, up to `60%` of the screen height; taller content is constrained to that height and should be scrollable (e.g. `SingleChildScrollView`, or `ListView` with `shrinkWrap: true`).

### `FlowBoxPopup.menu()`

A list of actions that grows out of its box. It opens downward, or upward when there is no room below, and scrolls when it is too long.

```dart
FlowBoxPopup.menu(
  items: [
    FlowMenuItem(label: 'Edit', trailing: const Icon(Icons.edit_outlined), onTap: edit),
    FlowMenuItem(label: 'Delete', trailing: const Icon(Icons.delete_outline), onTap: delete),
  ],
  child: const Icon(Icons.more_horiz),
)
```

| Name | Type | Description |
|------|------|-------------|
| `child` | `Widget` | **Required.** The box that opens the menu. |
| `items` | `List<FlowMenuItem>` | **Required.** Actions: `label`, and optional `onTap`, `leading`, `trailing`, `enabled`. |
| `menuWidth` | `double?` | Fixed menu width. By default the menu fits its content (`160` to `320`, or the box width if wider). |

### `FlowBoxPopup.dropdown()`

Picks one value from a list. The dropdown starts on `initialValue`, or on the first item without one, and remembers the picked one: the list opens with it lying on the box, in a highlighted frame, and the other items above and below it. It shifts to stay on screen and scrolls when it is too long. Only the visible items are built, so long lists open quickly; labels are kept on one line. Values can be of any type, such as a model.

```dart
FlowBoxPopup<User>.dropdown(
  initialValue: currentUser,
  onSelect: (user) => print(user.id),
  items: [
    for (final user in users)
      FlowDropDownItem(value: user, label: user.name),
  ],
)
```

| Name | Type | Description |
|------|------|-------------|
| `items` | `List<FlowDropDownItem<T>>` | **Required.** Values: `value`, `label`, and optional `enabled`. The dropdown does not open while the list is empty. |
| `onSelect` | `ValueChanged<T>` | **Required.** Called with the picked value. |
| `initialValue` | `T?` | Value to start on, compared with `==`. By default, or when it is not in `items`, the first item. Passing a different one later moves the dropdown to it. `onSelect` is not called. |
| `child` | `Widget?` | Content of the box. By default, the current label and an arrow. |
| `menuWidth` | `double?` | Fixed list width. By default the list fits its longest label (up to `320`), or the box if wider. |

### Menu and dropdown style

Without a `popupDecoration`, both open as a card with a radius of `18` and a shadow: white in light themes, `#2A2A33` in dark ones. With a custom one, the text turns light or dark to suit its color.

`boxDecoration`, `boxPadding` (Default: `16` horizontal, `12` vertical), `duration` (Default: `500ms`), `barrierColor` (Default: transparent) and `stretch` work as in `FlowBoxPopup`. Drag to dismiss is not available on them.

---

## 💡 Example Usage

```dart
FlowBoxPopup(
  duration: const Duration(milliseconds: 500),
  boxDecoration: BoxDecoration(
    color: Colors.blueAccent,
    borderRadius: BorderRadius.circular(16),
  ),
  popupDecoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(24),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.2),
        blurRadius: 20,
        spreadRadius: 5,
      )
    ],
  ),
  boxPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
  stretch: 0.4,
  popupBuilder: (context) => Padding(
    padding: const EdgeInsets.all(20.0),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Animated Popup',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        const Text('This popup expands smoothly from the trigger widget.'),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  ),
  child: const Text(
    "Tap to Expand",
    style: TextStyle(color: Colors.white),
  ),
)
```

---

## ⬆️ Migrating from 2.x

- Removed `FlowPopupAnimator` and `FlowSpringCurve` (`flow_popup_animator.dart`). If you used them, replace them with your own `CurvedAnimation` and `Curve`.
- No other changes are needed for `FlowBoxPopup`.

## ⬆️ Migrating from 1.x

- Removed `FlowPopupOverlay` (`flow_popup_overlay.dart`) and `measurePopupContent` (`flow_measure.dart`).
- Everything listed under 2.x above.
- No other changes to the `FlowBoxPopup` API. Details in the [CHANGELOG](CHANGELOG.md).
