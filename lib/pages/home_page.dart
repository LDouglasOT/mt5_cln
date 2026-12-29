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

  void _menu() => showAppMenu(
    context,
    market,
    onTab: (i) => setState(() => tab = i),
  );

  // No AppBar here: each page draws its own.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: market,
    builder: (context, _) => Scaffold(
      backgroundColor: Colors.black,
      body: switch (tab) {
        0 => QuotesPage(market, onMenu: _menu),
        1 => ChartPage(market, onMenu: _menu),
        2 => TradePage(
          market,
          onMenu: _menu,
          onNewOrder: () => setState(() => tab = 1),
          onChart: () => setState(() => tab = 1),
          onDeposit: () {
            /* open your deposit screen */
          },
          onWithdraw: () {
            /* open your withdrawal screen */
          },
        ),
        3 => HistoryPage(market, onMenu: _menu),
        _ => MessagesPage(market, onMenu: _menu),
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