import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mt5/models/market.dart';
import 'package:mt5/pages/accounts_page.dart';

void main() {
  testWidgets('shows the details set in the admin panel, always as demo', (tester) async {
    final market = Market();
    market.accounts = [
      AccountInfo({'id': 1, 'name': 'First', 'number': '11', 'balance': 25, 'broker': 'My Broker', 'server': 'My-Server', 'mode': 'Netting', 'image': 7}),
      AccountInfo({'id': 2, 'name': 'Second', 'number': '22', 'balance': 5, 'broker': 'B', 'server': 'Other-Server', 'mode': 'Hedge', 'image': 0}),
    ];
    market.accountId = 1;
    expect(market.account!.imageUrl, '$serverUrl/account-images/1?v=7');
    expect(market.accounts.last.imageUrl, isNull);
    await tester.pumpWidget(MaterialApp(home: AccountsPage(market)));
    await tester.pump(const Duration(seconds: 1));
    for (final text in ['First', 'My Broker', '11 — My-Server', 'Demo account, Netting', 'Second', '22 — Other-Server', 'Demo']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tester.pumpWidget(const SizedBox());
    market.dispose();
    await tester.pump(const Duration(seconds: 30));
  });
}
