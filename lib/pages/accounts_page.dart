import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'broker_badge.dart';
import '../models/market.dart';
import '../utils/format.dart';

const _white = Color(0xFFFFFFFF);
const _grey = Color(0xFF8B8E93);
const _card = Color(0xFF2A2C2F);

class AccountsPage extends StatelessWidget {
  const AccountsPage(this.market, {super.key, this.onTab});
  final Market market;
  final ValueChanged<int>? onTab;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: market,
    builder: (context, _) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Material(
      color: const Color(0xFF000000),
      child: MediaQuery.withNoTextScaling(
        child: SafeArea(
          child: Column(
            children: [
              _header(context),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(11, 8, 11, 8),
                  children: [
                    _main(),
                    for (final a in market.accounts)
                      if (a.id != market.accountId)
                        GestureDetector(
                          onTap: () => market.switchAccount(a.id),
                          child: _account(a),
                        ),
                  ],
                ),
              ),
              _bottomBar(context),
            ],
          ),
        ),
      ),
    ),
  ),
  );

  Widget _icon(
    IconData icon,
    String tip, [
    double size = 25,
    VoidCallback? onTap,
  ]) => IconButton(
    tooltip: tip,
    onPressed: onTap ?? () {},
    icon: Icon(icon, color: _white, size: size),
  );

  // The menu icon returns to the page that opened the drawer.
  Widget _header(BuildContext context) => SizedBox(
    height: 52,
    child: Row(
      children: [
        _icon(Icons.menu, 'Back', 25, () => Navigator.pop(context)),
        const Text(
          'Accounts',
          style: TextStyle(
            color: _white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFamily: 'sans-serif-condensed',
          ),
        ),
        const Spacer(),
        _icon(Icons.workspace_premium_outlined, 'Certificates'),
        _icon(Icons.add, 'Add account', 28),
        _icon(Icons.more_vert, 'More'),
      ],
    ),
  );

  BoxDecoration get _box =>
      BoxDecoration(color: _card, borderRadius: BorderRadius.circular(14));

  Widget _text(
    String s, [
    double size = 10.5,
    Color color = _grey,
    FontWeight weight = FontWeight.w400,
  ]) => Text(
    s,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(color: color, fontSize: size, fontWeight: weight),
  );

  Widget _number(String number, String server) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _text('$number — $server'),
      const SizedBox(width: 5),
      const Icon(Icons.info_outline, color: _grey, size: 12),
    ],
  );

  Widget _main() => Container(
    padding: const EdgeInsets.fromLTRB(9, 16, 9, 8),
    decoration: _box,
    child: Column(
      children: [
        BrokerBadge(size: 37, radius: 8, imageUrl: market.account?.imageUrl),
        const SizedBox(height: 8),
        _text(market.account?.name ?? 'Connecting…', 13.5, _white, FontWeight.w700),
        const SizedBox(height: 6),
        _text(market.account?.broker ?? '—', 11, const Color(0xFF5B9DF9)),
        const SizedBox(height: 7),
        _number(market.account?.number ?? '—', market.account?.server ?? '—'),
        _text('Demo account, ${market.account?.mode ?? 'Hedge'}'),
        Row(
          children: [
            _icon(Icons.qr_code, 'QR code', 18),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: money(market.balance),
                      style: const TextStyle(
                        color: _white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const TextSpan(
                      text: ' Demo',
                      style: TextStyle(color: _grey, fontSize: 11),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
            _icon(Icons.notifications_none, 'Notifications', 19),
          ],
        ),
      ],
    ),
  );

  Widget _account(AccountInfo a) => Container(
    margin: const EdgeInsets.only(top: 9),
    padding: const EdgeInsets.fromLTRB(13, 9, 13, 9),
    decoration: _box,
    child: Row(
      children: [
        BrokerBadge(size: 32, imageUrl: a.imageUrl),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _text(a.name, 11.5, _white, FontWeight.w700),
              const SizedBox(height: 5),
              _number(a.number, a.server),
              const SizedBox(height: 4),
              _text('${money(a.balance)} USD, ${a.mode == 'Hedge' ? 'Hedging' : a.mode}'),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF273F33),
                borderRadius: BorderRadius.circular(10),
              ),
              child: _text('Demo', 9.5, const Color(0xFF4CD080)),
            ),
            const SizedBox(height: 17),
            const Icon(Icons.qr_code, color: _white, size: 17),
          ],
        ),
      ],
    ),
  );

  Widget _bottomBar(BuildContext context) {
    const items = [
      (Icons.swap_vert, 'Quotes'),
      (Icons.candlestick_chart_outlined, 'Charts'),
      (Icons.show_chart, 'Trade'),
      (Icons.history, 'History'),
      (Icons.forum_outlined, 'Messages'),
    ];
    return SizedBox(
      height: 62,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: InkResponse(
                onTap: () {
                  Navigator.pop(context);
                  onTab?.call(i);
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(items[i].$1, color: _white, size: 22),
                    const SizedBox(height: 4),
                    i == 2
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              color: _card,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: _text(money(market.balance), 10, _grey),
                            ),
                          )
                        : _text(items[i].$2, 10.5, _white, FontWeight.w700),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}