import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onebox/ui/bubbles.dart';
import 'package:onebox/ui/desktop_sidebar.dart';
import 'package:onebox/ui/motion.dart';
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

  testWidgets('bubble navigation renders without animations', (tester) async {
    final previous = Motion.enabled;
    Motion.enabled = false;
    addTearDown(() => Motion.enabled = previous);
    await tester.pumpWidget(
      wrap(
        BubbleNavigationBar(
          selectedIndex: 1,
          onSelected: (_) {},
          items: const [
            BubbleNavEntry(icon: SuiIcons.home, label: 'Main'),
            BubbleNavEntry(icon: SuiIcons.globe, label: 'Servers'),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Servers'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('desktop sidebar collapses', (tester) async {
    var collapsed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: SuiTheme(
          darkTheme: true,
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Row(
                children: [
                  DesktopSidebar(
                    items: const [
                      BubbleNavEntry(icon: SuiIcons.home, label: 'Main'),
                      BubbleNavEntry(icon: SuiIcons.globe, label: 'Servers'),
                    ],
                    selectedIndex: 0,
                    onSelected: (_) {},
                    collapsed: collapsed,
                    onToggle: () => setState(() => collapsed = !collapsed),
                    toggleTooltip: collapsed ? 'Show' : 'Hide',
                  ),
                  const Expanded(child: SizedBox()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.getSize(find.byType(DesktopSidebar)).width,
      closeTo(240, 0.01),
    );
    await tester.tap(find.byTooltip('Hide'));
    await tester.pumpAndSettle();
    expect(collapsed, isTrue);
    expect(
      tester.getSize(find.byType(DesktopSidebar)).width,
      closeTo(78, 0.01),
    );
    expect(tester.takeException(), isNull);
  });
}
