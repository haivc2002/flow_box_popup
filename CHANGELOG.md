## 0.0.3

- Initial release of FlowBoxPopup.
- Support for custom popup decoration, animation curve, and barrier color.

## 0.0.4
- patch interface errors

## 1.0.0
- Remove custom `curve` and `reverseCurve`.
- Improve the interface update in `BoxDecoration` when hot-reload.
- Remove `FlowPopupDecoration` and replace it with `BoxDecoration`.
- Change the name from `childDecoration` to `boxDecoration`.
- Change the name from `popDecoration` to `popupDecoration`.
- Change the name from `popBuilder` to `popupBuilder`.
- Change the name from `childPadding` to `boxPadding` and remove popPadding.

## 1.0.1
- Improve the animation effects for a more seamless experience.
- Optimize popup closing: support dismiss via Navigator.pop(context)

## 1.0.3
- Improved morph animation effects:
- Fixed text wrapping issues when the popup is activated by fixing the layout of the trigger widget.
- Synchronized alignment eliminates content jerking during size changes.
- Optimized transition experience, maintaining a consistent and smooth interface from box to popup state.

## 1.0.4
- Optimize memory release
- Resolving the overlay theme source issue

## 2.0.0

- Rewritten open/close transition.

### Breaking changes
- Removed `FlowPopupOverlay` (`flow_popup_overlay.dart`).
- Removed `measurePopupContent` (`flow_measure.dart`).

### Added
- `stretch` parameter (default `0.4`, `0` to disable): stretch effect on the edge facing the popup during the transition, scaled by the distance from the screen centre.
- `FlowSpringCurve`.
- Drag to dismiss: dragging the popup toward its box shrinks it back along with the finger; releasing past halfway closes it, otherwise it returns to the centre. Dragging in other directions is resisted (rubber band).

### Changed
- Spring-based motion with a light bounce for opening and closing, using `FlowSpringCurve`; also the new default curve of `FlowPopupAnimator`, which is no longer used by `FlowBoxPopup`.
- Improved responsiveness of the transition to user interaction.
- Transition starts on the first frame after the tap, without a measuring pass or fixed delay.
- Popup content is laid out at its final size during the transition.
- Closing animation returns to the current position of the source widget.
- Barrier fades in sync with the transition.
- Popup shrinks to fit above the keyboard instead of being cropped.
- Localized barrier label.
- Improved rendering performance during the transition.

### Fixed
- Popup content state reset halfway through the animation.
- Double tap opening two popups.
- Possible crash when the keyboard pushes the popup near the top of the screen.

## 3.0.0

### Breaking changes
- Removed `FlowPopupAnimator` and `FlowSpringCurve` (`flow_popup_animator.dart`), which `FlowBoxPopup` no longer uses.

### Added
- `FlowBoxPopup.menu()` and `FlowMenuItem`: list of actions that grows out of its box, each with its own `onTap`.
- `FlowBoxPopup.dropdown()` and `FlowDropDownItem`: picks one value of any type. Starts on the first item, remembers the picked one, and opens with it highlighted and lying on the box. Builds only the visible items. By default the box shows the current label.
- Both stay on screen, scroll when long, support disabled items, and have a default card style that follows the light or dark theme.

### Changed
- `FlowBoxPopup` takes an optional type argument, used by `dropdown()` and inferred from its items. Existing code needs no change.
- Closing animation shows the updated `child` when it changes while the popup is open.
- Dragging the popup on past its box shrinks it further, with resistance; releasing springs it back to the box.

### Fixed
- Flicking the open popup and releasing no longer throws it past its size before it springs back.

## 3.1.0

### Added
- `initialValue` parameter of `FlowBoxPopup.dropdown()`: value to start on, for example a saved setting. Defaults to the first item. Passing a different one later moves the dropdown to it, without calling `onSelect`.
