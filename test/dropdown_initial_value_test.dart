import 'package:flow_box_popup/flow_box_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final picked = <String>[];
  setUp(picked.clear);

  Widget app(String? initialValue) => MaterialApp(
        home: Center(
          child: FlowBoxPopup<String>.dropdown(
            initialValue: initialValue,
            onSelect: picked.add,
            items: const [
              FlowDropDownItem(value: 'a', label: 'A'),
              FlowDropDownItem(value: 'b', label: 'B'),
              FlowDropDownItem(value: 'c', label: 'C'),
            ],
          ),
        ),
      );

  testWidgets('starts on initialValue without calling onSelect', (tester) async {
    await tester.pumpWidget(app('b'));
    expect(find.text('B'), findsOneWidget);
    expect(find.text('A'), findsNothing);
    expect(picked, isEmpty);

    // The list keeps its order and highlights the initial item.
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('A').last).dy,
      lessThan(tester.getTopLeft(find.text('B').last).dy),
    );
    final selected = tester
        .widgetList<Semantics>(find.byType(Semantics))
        .where((s) => s.properties.selected == true);
    expect(selected, hasLength(1));
  });

  testWidgets('falls back to the first item', (tester) async {
    await tester.pumpWidget(app(null));
    expect(find.text('A'), findsOneWidget);
    await tester.pumpWidget(app('missing'));
    expect(find.text('A'), findsOneWidget);
  });

  testWidgets('keeps the pick until initialValue changes', (tester) async {
    await tester.pumpWidget(app('b'));
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('C').last);
    await tester.pumpAndSettle();
    expect(picked, ['c']);
    expect(find.text('C'), findsOneWidget);

    await tester.pumpWidget(app('b'));
    expect(find.text('C'), findsOneWidget);
    await tester.pumpWidget(app('a'));
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    expect(picked, ['c']);
  });
}
