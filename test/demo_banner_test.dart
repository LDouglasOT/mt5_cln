import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mt5/components/demo_banner.dart';

void main() {
  testWidgets('the demo banner stays visible on pushed screens', (tester) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: nav,
      builder: (_, child) => DemoBanner(child: child!),
      home: const Scaffold(body: Text('home')),
    ));
    expect(find.textContaining('DEMO'), findsOneWidget);
    nav.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('second'))));
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
    expect(find.textContaining('DEMO').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
