# 🌀 FlowBoxPopup

**FlowBoxPopup** is a custom Flutter widget that turns a tappable box into a **popup that springs open from it** and flies back into it when closed.  
It provides fluid, iOS-like spring transitions, flexible decoration customization (radius, border, shadow, color, padding), and seamless keyboard handling.

---

## Demo

<p align="center">
  <img src="https://raw.githubusercontent.com/haivc2002/flow_box_popup/main/demo/demo.gif"
       width="300"
       style="border-radius:12px;" />
  <br><b>Auto-loop demo animation</b>
</p>

## 🚀 Features

✅ Spring transition from the source widget (child) into the popup and back, with a light bounce.  
✅ Stretch effect: while flying, the box is pulled from the edge facing the popup, with softly curved sides (adjustable or off).  
✅ Starts instantly on tap: no measuring delay, no flicker between the box and the popup.  
✅ Popup content keeps its real size during the transition (revealed, never squeezed).  
✅ Closing flies back to the box's current position, even after scrolling.  
✅ Drag to dismiss: drag the popup back toward its box to close it; other directions are resisted (rubber band).  
✅ Interruptible: close while opening, or tap the box again while it is flying back to reopen it.  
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
| `duration` | `Duration` | How long the spring takes to settle, opening or closing (Default: `350ms`). |
| `barrierColor` | `Color?` | The color of the dimmed background behind the popup (Default: black at 60% opacity). |
| `stretch` | `double` | Strength of the stretch effect while flying (Default: `0.4`). `0` disables it. |

#### Popup size

The popup is `80%` of the screen width. Its height follows its content, up to `60%` of the screen height; taller content is constrained to that height and should be scrollable (e.g. `SingleChildScrollView`, or `ListView` with `shrinkWrap: true`).

### `FlowSpringCurve`

The spring curve used by the transition, exposed as a regular `Curve` for use in other animations:

```dart
import 'package:flow_box_popup/flow_popup_animator.dart';

controller.animateTo(1, curve: const FlowSpringCurve(dampingRatio: 0.72));
```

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

## ⬆️ Migrating from 1.x

- Removed `FlowPopupOverlay` (`flow_popup_overlay.dart`) and `measurePopupContent` (`flow_measure.dart`).
- `FlowPopupAnimator` defaults to `FlowSpringCurve`.
- No other changes to the `FlowBoxPopup` API. Details in the [CHANGELOG](CHANGELOG.md).
