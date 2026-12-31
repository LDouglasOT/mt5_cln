import 'package:material_ui/material_ui.dart';
import '../models/market.dart';
import '../pages/accounts_page.dart';
import 'broker_badge.dart';

/// Slides the side menu in from the left. [onTab] receives the bottom bar
/// index tapped here or on the Accounts page (2 = Trade).
void showAppMenu(BuildContext context, Market market, {ValueChanged<int>? onTab}) {
  final navigator = Navigator.of(context);
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close menu',
    barrierColor: const Color(0x99000000),
    transitionDuration: const Duration(milliseconds: 250),
    transitionBuilder: (_, animation, __, child) => SlideTransition(
      position: Tween(begin: const Offset(-1, 0), end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    ),
    pageBuilder: (menuContext, _, __) => Align(
      alignment: Alignment.centerLeft,
      child: _Menu(
        name: market.account?.name ?? 'Connecting…',
        number: market.account?.number ?? '—',
        server: market.account?.server ?? '—',
        imageUrl: market.account?.imageUrl,
        onTrade: () {
          Navigator.pop(menuContext);
          onTab?.call(2);
        },
        onAccounts: () {
          Navigator.pop(menuContext);
          navigator.push(MaterialPageRoute(
              builder: (_) => AccountsPage(market, onTab: onTab)));
        },
      ),
    ),
  );
}

class _Menu extends StatelessWidget {
  const _Menu({
    required this.name,
    required this.number,
    required this.server,
    required this.imageUrl,
    required this.onTrade,
    required this.onAccounts,
  });
  final String name, number, server;
  final String? imageUrl;
  final VoidCallback onTrade, onAccounts;

  static const _white = Color(0xFFFFFFFF);

  Widget _item(IconData icon, String label,
          {VoidCallback? onTap, bool selected = false, Widget? extra}) =>
      Padding(
        padding: const EdgeInsets.only(left: 6, right: 6),
        child: Material(
          color: selected ? const Color(0xFF2C2E31) : Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap ?? () {},
            child: SizedBox(
              height: 41,
              child: Row(children: [
                const SizedBox(width: 19),
                Icon(icon, color: const Color(0xFFD6D6D6), size: 21),
                const SizedBox(width: 24),
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ),
                if (extra != null) ...[const SizedBox(width: 11), extra],
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => GestureDetector(
        onHorizontalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -200) Navigator.pop(context);
        },
        child: Material(
          color: const Color(0xFF000000),
          child: MediaQuery.withNoTextScaling(
            child: SizedBox(
              width: MediaQuery.sizeOf(context).width * .777,
              height: double.infinity,
              child: SafeArea(
                right: false,
                child: ListView(padding: EdgeInsets.zero, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(30, 6, 12, 0),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BrokerBadge(size: 30, imageUrl: imageUrl),
                          const SizedBox(width: 22),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name,
                                    style: TextStyle(color: _white, fontSize: 13)),
                                Text('$number - $server (Demo)',
                                    style: TextStyle(
                                        color: Color(0xFF9A9DA3), fontSize: 11)),
                                const SizedBox(height: 14),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: onAccounts,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 6),
                                    child: Text('Manage accounts',
                                        style: TextStyle(
                                            color: Color(0xFF4A90F0),
                                            fontSize: 13)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ]),
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: Color(0xFF3A3F47)),
                  const SizedBox(height: 9),
                  _item(Icons.show_chart, 'Trade', selected: true, onTap: onTrade),
                  _item(Icons.newspaper_outlined, 'News'),
                  _item(Icons.mail_outline, 'Mailbox',
                      extra: const Expanded(
                        child: Align(
                          alignment: Alignment(.7, 0),
                          child: CircleAvatar(
                              radius: 8,
                              backgroundColor: Color(0xFFEB4D4D),
                              child: Text('8',
                                  style:
                                      TextStyle(color: _white, fontSize: 9))),
                        ),
                      )),
                  _item(Icons.menu_book_outlined, 'Journal'),
                  _item(Icons.settings_outlined, 'Settings'),
                  _item(Icons.calendar_today_outlined, 'Economic calendar',
                      extra: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFF4A90F0)),
                            borderRadius: BorderRadius.circular(9)),
                        child: const Text('Ads',
                            style: TextStyle(
                                color: Color(0xFF4A90F0), fontSize: 9)),
                      )),
                  _item(Icons.people_outline, 'Traders Community'),
                  _item(Icons.send_outlined, 'MQL5 Algo Trading'),
                  _item(Icons.help_outline, 'User guide'),
                  _item(Icons.info_outline, 'About'),
                ]),
              ),
            ),
          ),
        ),
      );
}