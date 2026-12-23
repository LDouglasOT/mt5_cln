import 'package:material_ui/material_ui.dart';

import '../models/market.dart';
import '../utils/format.dart';
import 'app_menu.dart';
import 'trade_bottom_bar.dart';
import 'history_page.dart';
import 'chart_page.dart';
import 'messages_page.dart';
import 'quotes_page.dart';
import 'trade_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final market = Market();
  int tab = 0;

  @override
  void dispose() {
    market.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: market,
    builder: (context, _) => Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => showAppMenu(
            context,
            market,
            onTab: (i) => setState(() => tab = i),
          ),
        ),
        title: Text(['Quotes', 'Chart', 'Trade', 'History', 'Messages'][tab]),
      ),
      body: switch (tab) {
        0 => QuotesPage(
          market,
          onMenu: () => showAppMenu(
            context,
            market,
            onTab: (i) => setState(() => tab = i),
          ),
        ),
        1 => ChartPage(market),
        2 => TradePage(
          market,
          onDeposit: () {
            /* open your deposit screen */
          },
          onWithdraw: () {
            /* open your withdrawal screen */
          },
        ),
        3 => HistoryPage(market),
        _ => MessagesPage(market),
      },
      bottomNavigationBar: TradeBottomBar(
        selectedIndex: tab,
        onSelected: (i) => setState(() => tab = i),
        tradeValue: market.open.isEmpty
            ? compact(market.balance)
            : signed(market.floating),
      ),
    ),
  );
}
