import 'package:flow_box_popup/flow_box_popup.dart';
import 'package:flutter/material.dart';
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
}
