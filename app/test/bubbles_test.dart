import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onebox/ui/bubbles.dart';
import 'package:sui/sui.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    home: SuiTheme(darkTheme: true, child: Scaffold(body: child)),
  );

  testWidgets('bubble navigation selects tabs and animates', (tester) async {
    var selected = 0;
    await tester.pumpWidget(
      wrap(
        StatefulBuilder(
          builder: (context, setState) => BubbleNavigationBar(
            selectedIndex: selected,
            onSelected: (i) => setState(() => selected = i),
            items: const [
              BubbleNavEntry(icon: SuiIcons.home, label: 'Main'),
              BubbleNavEntry(icon: SuiIcons.globe, label: 'Servers'),
              BubbleNavEntry(icon: SuiIcons.settings, label: 'Settings'),
            ],
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 400));
    expect(selected, 0);
    expect(find.text('Main'), findsOneWidget);

    await tester.tap(find.byType(SuiIcon).at(1));
    await tester.pump(const Duration(milliseconds: 600));
    expect(selected, 1);
    expect(find.text('Servers'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('bubble field paints and keeps its child', (tester) async {
    await tester.pumpWidget(
      wrap(
        BubbleField(
          tint: Colors.green,
          active: true,
          child: const Center(child: Text('content')),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('content'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
