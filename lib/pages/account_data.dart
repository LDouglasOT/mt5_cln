import 'package:material_ui/material_ui.dart';

class Account {
  const Account(this.name, this.number, this.server, this.balance);
  final String name, number, server, balance;
}

// Sample data only. Every account here is a demo account.
const activeAccount = Account('My Demo Account', '100000001', 'Demo-Server1', '');

const otherAccounts = [
  Account('Gold Practice', '100000002', 'Demo-Server1', '10 000.00 USD'),
  Account('Main Practice', '100000003', 'Demo-Server2', '5 000.00 USD'),
  Account('Scalping Test', '100000004', 'Demo-Server2', '50 000 UGX'),
];

/// Placeholder broker tile. Swap in your own app's logo.
class BrokerLogo extends StatelessWidget {
  const BrokerLogo({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFFFDE02),
          borderRadius: BorderRadius.circular(size * 0.16),
        ),
        child: Text('demo',
            style: TextStyle(
                color: Colors.black,
                fontSize: size * 0.24,
                fontWeight: FontWeight.w800)),
      );
}