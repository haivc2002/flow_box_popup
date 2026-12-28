import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flow_box_popup/flow_box_popup.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        // This is the theme of your application.
        //
        // TRY THIS: Try running your application with "flutter run". You'll see
        // the application has a purple toolbar. Then, without quitting the app,
        // try changing the seedColor in the colorScheme below to Colors.green
        // and then invoke "hot reload" (save your changes or press the "hot
        // reload" button in a Flutter-supported IDE, or press "r" if you used
        // the command line to start the app).
        //
        // Notice that the counter didn't reset back to zero; the application
        // state is not lost during the reload. To reset the state, use hot
        // restart instead.
        //
        // This works for code too, not just values: Most code changes can be
        // tested with just a hot reload.
        colorScheme: .fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyPopup(),
    );
  }
}

class MyPopup extends StatelessWidget {
  const MyPopup({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F15) : const Color(0xFFF2F2F7),
      appBar: AppBar(
        title: const Text('Flow Box Popup Demo'),
        backgroundColor: Colors.transparent,
        foregroundColor: colors.onSurface,
        elevation: 0,
        actions: const [
          ActionsMenu(),
          SizedBox(width: 16),
        ],
      ),
      body: Center(
        child: Column(
          children: [
            const ItemDropdown(),
            const SizedBox(height: 12),
            Text(
              'Tap the box to see the animation',
              style: TextStyle(color: colors.onSurface.withValues(alpha: 0.6), fontSize: 16),
            ),
            const SizedBox(height: 40),
            FlowBoxPopup(
              duration: const Duration(milliseconds: 500),
              boxDecoration: BoxDecoration(
                color: Colors.blueAccent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.5), width: 2),
              ),
              popupDecoration: BoxDecoration(
                color: isDark ? const Color(0xFF1F1F25) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.15),
                    blurRadius: 20,
                    spreadRadius: 5,
                  )
                ],
              ),
              popupBuilder: (context) => SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(
                        color: Colors.blueAccent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.star, color: Colors.white, size: 30),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Animation',
                      style: TextStyle(color: colors.onSurface, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'This popup uses the new "Flow" style which adds a stretching effect inspired by modern iOS transitions.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.onSurface.withValues(alpha: 0.7)),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
              child: const SizedBox(
                width: 100,
                height: 100,
                child: Center(
                  child: Icon(Icons.add, color: Colors.white, size: 40),
                ),
              ),
            ),
            FlowBoxPopup(
              boxDecoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(20),
              ),
              popupDecoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1F1F25) : Colors.white,
                  borderRadius: BorderRadius.circular(20)
              ),
              boxPadding: EdgeInsetsGeometry.all(100),
              popupBuilder: (context) {
                return Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text("A smooth animated popup that "
                      "automatically expands based on "
                      "its content and adjusts its position"
                      " when the keyboard appears.", style: TextStyle(color: colors.onSurface)),
                );
              },
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(CupertinoIcons.info, color: Colors.white),
                const SizedBox(width: 10),
                Text("Info Package", style: TextStyle(color: Colors.white)),
              ]),
            ),
            const Spacer(),
            // Near the bottom of the screen, so this menu opens upward.
            const SafeArea(
              minimum: EdgeInsets.all(24),
              child: SortMenu(),
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _menuBox(BuildContext context) => BoxDecoration(
      color: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF2A2A33)
          : Colors.white,
      borderRadius: const BorderRadius.all(Radius.circular(14)),
    );

/// Dropdown with its own box content.
class SortMenu extends StatefulWidget {
  const SortMenu({super.key});

  @override
  State<SortMenu> createState() => _SortMenuState();
}

class _SortMenuState extends State<SortMenu> {
  String _sort = 'Name';

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return FlowBoxPopup.dropdown(
      boxDecoration: _menuBox(context),
      onSelect: (value) => setState(() => _sort = value),
      items: const [
        FlowDropDownItem(
          value: 'Name',
          label: 'Name',
        ),
        FlowDropDownItem(
          value: 'Date modified',
          label: 'Date modified',
        ),
        FlowDropDownItem(
          value: 'Size',
          label: 'Size',
        ),
        FlowDropDownItem(
          value: 'Tags',
          label: 'Tags',
          enabled: false,
        ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Sort by: $_sort', style: TextStyle(color: color)),
          const SizedBox(width: 8),
          Icon(Icons.expand_more, color: color.withValues(alpha: 0.7), size: 20),
        ],
      ),
    );
  }
}

class Item {
  const Item({required this.id, required this.label});

  factory Item.fromJson(Map<String, dynamic> json) =>
      Item(id: json['id'] as int, label: json['label'] as String);

  final int id;
  final String label;
}

/// Dropdown of models read from a JSON list, with the default box.
class ItemDropdown extends StatefulWidget {
  const ItemDropdown({super.key});

  @override
  State<ItemDropdown> createState() => _ItemDropdownState();
}

class _ItemDropdownState extends State<ItemDropdown> {
  static final List<Map<String, dynamic>> _json = [
    for (int i = 1; i <= 100; i++) {"id": i, "label": "Item $i"},
  ];

  final List<Item> _items = [for (final e in _json) Item.fromJson(e)];

  @override
  Widget build(BuildContext context) {
    return FlowBoxPopup<Item>.dropdown(
      boxDecoration: _menuBox(context),
      onSelect: (item) => debugPrint('Picked ${item.id}'),
      items: [
        for (final item in _items)
          FlowDropDownItem(value: item, label: item.label),
      ],
    );
  }
}

/// Menu of actions.
class ActionsMenu extends StatelessWidget {
  const ActionsMenu({super.key});

  void _show(BuildContext context, String action) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$action tapped')));
  }

  @override
  Widget build(BuildContext context) {
    return FlowBoxPopup.menu(
      boxDecoration: _menuBox(context),
      boxPadding: const EdgeInsets.all(8),
      items: [
        FlowMenuItem(
          label: 'Edit',
          onTap: () => _show(context, 'Edit'),
          trailing: const Icon(Icons.edit_outlined),
        ),
        FlowMenuItem(
          label: 'Share',
          onTap: () => _show(context, 'Share'),
          trailing: const Icon(Icons.ios_share),
        ),
        FlowMenuItem(
          label: 'Delete',
          onTap: () => _show(context, 'Delete'),
          trailing: const Icon(Icons.delete_outline),
        ),
      ],
      child: Icon(Icons.more_horiz, color: Theme.of(context).colorScheme.onSurface),
    );
  }
}
