import 'package:flow_box_popup/flow_box_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget app({ScrollController? controller}) => MaterialApp(
        home: Scaffold(
          body: ListView(
            controller: controller,
            children: [
              const SizedBox(height: 200),
              FlowBoxPopup(
                popupBuilder: (context) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('popup body'),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('close'),
                    ),
                  ],
                ),
                child: const Text('source'),
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      );

  bool sourceVisible(WidgetTester tester) => tester
      .widget<Visibility>(find
          .ancestor(of: find.text('source'), matching: find.byType(Visibility))
          .first)
      .visible;

  testWidgets('hides source on the first frame and restores it on close',
      (tester) async {
    await tester.pumpWidget(app());
    expect(sourceVisible(tester), isTrue);

    await tester.tap(find.text('source'));
    await tester.pump();
    expect(sourceVisible(tester), isFalse);
    expect(find.text('popup body'), findsOneWidget);

    await tester.pumpAndSettle();
    await tester.tap(find.text('close'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(sourceVisible(tester), isFalse, reason: 'still flying back');
    await tester.pumpAndSettle();
    expect(sourceVisible(tester), isTrue);
    expect(find.text('popup body'), findsNothing);
  });

  testWidgets('flies back after the source scrolled, barrier dismisses',
      (tester) async {
    final controller = ScrollController();
    await tester.pumpWidget(app(controller: controller));
    await tester.tap(find.text('source'));
    await tester.pumpAndSettle();

    controller.jumpTo(150);
    await tester.pump();
    await tester.tapAt(const Offset(5, 5)); // barrier
    await tester.pumpAndSettle();

    expect(find.text('popup body'), findsNothing);
    expect(sourceVisible(tester), isTrue);
    expect(tester.takeException(), isNull);
    controller.dispose();
  });

  testWidgets('double tap opens a single popup', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('source'));
    await tester.tap(find.text('source'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('popup body'), findsOneWidget);
  });

  testWidgets('tapping the box while it flies back reopens the popup',
      (tester) async {
    await tester.pumpWidget(app());
    final Offset box = tester.getCenter(find.byType(FlowBoxPopup));
    await tester.tap(find.text('source'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('close'));
    // Let it fly most of the way back (spring bounce near the box).
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tapAt(box);
    await tester.pumpAndSettle();
    expect(find.text('popup body'), findsOneWidget);
    expect(sourceVisible(tester), isFalse);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('close'));
    await tester.pumpAndSettle();
    expect(find.text('popup body'), findsNothing);
    expect(sourceVisible(tester), isTrue);
  });

  group('dragging the open popup', () {
    Future<Offset> openPopup(WidgetTester tester) async {
      await tester.pumpWidget(app());
      await tester.tap(find.text('source'));
      await tester.pumpAndSettle();
      return tester.getCenter(find.text('popup body'));
    }

    testWidgets('past halfway back to the box closes it', (tester) async {
      await openPopup(tester);
      // The box sits above the popup centre; drag well past it.
      await tester.drag(find.text('popup body'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.text('popup body'), findsNothing);
      expect(sourceVisible(tester), isTrue);
    });

    testWidgets('less than halfway springs back to the centre', (tester) async {
      final Offset start = await openPopup(tester);
      // The box is ~80px above the popup centre and the card moves at most
      // as far as the finger, so 30px stays under halfway.
      await tester.drag(find.text('popup body'), const Offset(0, -30));
      await tester.pumpAndSettle();
      expect(find.text('popup body'), findsOneWidget);
      expect((tester.getCenter(find.text('popup body')) - start).distance, lessThan(0.5));
    });

    testWidgets('sideways drag resists and springs back', (tester) async {
      final Offset start = await openPopup(tester);
      final TestGesture gesture =
          await tester.startGesture(tester.getCenter(find.text('popup body')));
      for (var i = 0; i < 30; i++) {
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final double moved = tester.getCenter(find.text('popup body')).dx - start.dx;
      expect(moved, greaterThan(0));
      expect(moved, lessThan(30), reason: 'rubber band resists strongly');
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('popup body'), findsOneWidget);
      expect((tester.getCenter(find.text('popup body')) - start).distance, lessThan(0.5));
    });

    testWidgets('crossing the close threshold gives a haptic tick',
        (tester) async {
      final List<String?> haptics = [];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String?);
          }
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await openPopup(tester);
      final TestGesture gesture =
          await tester.startGesture(tester.getCenter(find.text('popup body')));
      for (var i = 0; i < 12; i++) {
        await gesture.moveBy(const Offset(0, -10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(haptics, ['HapticFeedbackType.mediumImpact']);
      for (var i = 0; i < 12; i++) {
        await gesture.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(haptics, [
        'HapticFeedbackType.mediumImpact',
        'HapticFeedbackType.lightImpact',
      ]);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('popup body'), findsOneWidget);
    });
  });
}
