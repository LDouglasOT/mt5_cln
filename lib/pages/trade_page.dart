import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import '../components/mt_app_bar.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/market.dart';

const _white = Color(0xFFFFFFFF);
const _blue = Color(0xFF4A90F0);
const _red = Color(0xFFF25A57);
const _grey = Color(0xFF9A9DA3);
const _line = Color(0xFF3A3D42);
const _sheetColor = Color(0xFF2B2C2F);
const _condensed = 'sans-serif-condensed';

/// All sizes are in screenshot pixels; the page is scaled to fit the phone.
const _width = 746.0;

/// Converts sizes measured on the close-trade screenshots to page units.
const _ref = 1.4;

/// The trade page is laid out for a 746-wide screenshot while other app bars
/// assume a 423-wide base (mtUnit). Scale header sizes by this ratio so the
/// trade header matches the other app bars' physical size under the FittedBox.
const _barScale = 746 / 423;

// Money and prices are whole cents. Starting values are from the screenshot.
const _startBalance = 24590612;
const _marginPerPosition = 4.48 / 13;
const _startPrice = 4686646;

/// Open prices of the buy 0.01 positions, oldest first as listed.
const _opens = [
  4485075,
  4485075,
  4485075,
  4485075,
  4485075,
  4485075,
  4485075,
  4485065,
  4485065,
  4485065,
  4485065,
  4485065,
  4485065,
];

class _Position {
  const _Position(this.ticket, this.open, this.openedAt);
  final int ticket, open;
  final DateTime openedAt;
}

/// 500000000 cents -> "5 000 000.00"
String _amount(int cents) {
  final parts = (cents / 100).toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'(?<=\d)(?=(\d{3})+$)'),
    (_) => ' ',
  );
  return '$whole.${parts[1]}';
}

/// "2026.12.23 23:36:09"
String _date(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}.${two(d.month)}.${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}

TextStyle _style(
  double size, [
  Color color = _white,
  FontWeight weight = FontWeight.w700,
]) => TextStyle(
  fontFamily: _condensed,
  fontSize: size,
  color: color,
  fontWeight: weight,
  height: 1.15,
  fontFeatures: const [FontFeature.tabularFigures()],
);

/// "BTCUSDm, buy 0.01"
Widget _title(double size) => Text.rich(
  TextSpan(
    style: _style(size),
    children: const [
      TextSpan(text: 'BTCUSDm, '),
      TextSpan(
        text: 'buy 0.01',
        style: TextStyle(color: _blue, fontWeight: FontWeight.w500),
      ),
    ],
  ),
);

/// Ticket, open time, S/L, T/P and swap. [u] is one screenshot pixel.
Widget _details(_Position p, double u) {
  final style = _style(14 * u, _grey, FontWeight.w400);
  Widget pair(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: style),
      Text(value, style: style),
    ],
  );
  Widget line(Widget left, Widget right) => SizedBox(
    height: 23 * u,
    child: Row(
      children: [
        Expanded(child: left),
        SizedBox(width: 18 * u),
        Expanded(child: right),
      ],
    ),
  );

  return Column(
    children: [
      line(
        Text('#${p.ticket}', style: style),
        pair('Open:', _date(p.openedAt)),
      ),
      line(pair('S / L:', '—'), pair('Swap:', '0.00')),
      line(pair('T / P:', '—'), const SizedBox()),
    ],
  );
}

class TradePage extends StatefulWidget {
  const TradePage(
    this.market, {
    super.key,
    this.onNewOrder,
    this.onMenu,
    this.onDeposit,
    this.onWithdraw,
    this.onModify,
    this.onChart,
  });

  // Kept so existing callers don't break. Positions here are simulated.
  final Market market;
  final VoidCallback? onNewOrder, onMenu, onDeposit, onWithdraw;
  final VoidCallback? onModify, onChart;

  @override
  State<TradePage> createState() => _TradePageState();
}

class _TradePageState extends State<TradePage> {
  // Static, so price, balance and positions survive switching tabs.
  static int _price = _startPrice;
  static int _balance = _startBalance;
  static final List<_Position> _positions = List.generate(
    _opens.length,
    (i) => _Position(
      59946461241 + i,
      _opens[i],
      DateTime.now().subtract(Duration(minutes: _opens.length - i)),
    ),
  );

  final _random = math.Random();
  final _tick = ValueNotifier(0); // refreshes open bottom sheets
  late final Timer _timer;
  bool _newestFirst = false;
  int? _expanded; // ticket of the row showing its details

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      setState(() => _price += _random.nextInt(601) - 300);
      _tick.value++;
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _tick.dispose();
    super.dispose();
  }

  // 0.01 lot: one cent of profit for every 100 cents above the open price.
  int _profit(_Position p) => ((_price - p.open) / 100).round();
  int get _floating => _positions.fold(0, (sum, p) => sum + _profit(p));

  void _close(bool Function(_Position) test) {
    setState(() {
      final closing = _positions.where(test).toList();
      for (final p in closing) {
        _balance += _profit(p);
        _positions.remove(p);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: const Color(0xFF000000),
        child: MediaQuery.withNoTextScaling(
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (_, box) => FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  width: _width,
                  height: box.maxHeight * _width / box.maxWidth,
                  child: _page(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page() {
    final list = _newestFirst ? _positions.reversed.toList() : _positions;
    final equity = _balance + _floating;
    final margin = (_positions.length * _marginPerPosition * 100).round();

    return Column(
      children: [
        _header(),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(25, 7, 26, 17),
                child: Column(
                  children: [
                    _summary('Balance:', _amount(_balance)),
                    _summary('Equity:', _amount(equity)),
                    if (margin > 0) _summary('Margin:', _amount(margin)),
                    _summary('Free margin:', _amount(equity - margin)),
                    if (margin > 0)
                      _summary(
                        'Margin Level (%):',
                        _amount((equity / margin * 10000).round()),
                      ),
                  ],
                ),
              ),
              if (list.isNotEmpty) _positionsBar(),
              for (final p in list) _position(p),
            ],
          ),
        ),
      ],
    );
  }

Widget _header() => MtAppBar(
  title: 'Trade',
  subtitle: _positions.isEmpty ? null : '${_amount(_floating)} USD',
  subtitleColor: _floating < 0 ? _red : _blue,
  titleSize: 14 * _barScale,
  subtitleSize: 19 * _barScale,
  onMenu: widget.onMenu,
  actions: [
    MtAction(const Icon(Icons.credit_card), 'Wallet', onTap: _showWallet, iconSize: 29 * _barScale),
    MtAction(
      Transform.flip(flipX: true, child: const Icon(Icons.swap_vert)),
      'Reverse order',
      onTap: () => setState(() => _newestFirst = !_newestFirst),
      iconSize: 29 * _barScale,
    ),
    MtAction(
      const Icon(Icons.note_add_outlined),
      'New order',
      onTap: widget.onNewOrder,
      iconSize: 29 * _barScale,
    ),
  ],
);

  Widget _tool(Widget icon, String tip, VoidCallback? onTap) => SizedBox(
    width: 72,
    child: Tooltip(
      message: tip,
      child: InkResponse(
        onTap: onTap ?? () {},
        child: Center(child: icon),
      ),
    ),
  );

  /// Shared bottom sheet. [u] converts screenshot pixels to phone size.
  void _sheet(List<Widget> Function(BuildContext sheet, double u) children) {
    final k = MediaQuery.sizeOf(context).width / _width;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true, // covers the bottom navigation bar too
      isScrollControlled: true,
      backgroundColor: _sheetColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30 * k)),
      ),
      builder: (sheet) {
        final u = _ref * MediaQuery.sizeOf(sheet).width / _width;
        return MediaQuery.withNoTextScaling(
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 5 * u),
                  Container(
                    width: 46 * u,
                    height: 5 * u,
                    decoration: BoxDecoration(
                      color: const Color(0xFF6A6C70),
                      borderRadius: BorderRadius.circular(3 * u),
                    ),
                  ),
                  ...children(sheet, u),
                  SizedBox(height: 10 * u),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sheetTitle(BuildContext sheet, double u, Widget title) => Padding(
    padding: EdgeInsets.fromLTRB(23 * u, 8 * u, 12 * u, 8 * u),
    child: Row(
      children: [
        Expanded(child: title),
        IconButton(
          tooltip: 'Close',
          onPressed: () => Navigator.pop(sheet),
          icon: Icon(Icons.close, color: _grey, size: 28 * u),
        ),
      ],
    ),
  );

  Widget _divider(double u) => Divider(
    height: 16 * u,
    thickness: 1,
    indent: 23 * u,
    endIndent: 23 * u,
    color: const Color(0xFF4A4C50),
  );

  /// A sheet row. Closes the sheet, then runs [action].
  Widget _option(
    BuildContext sheet,
    double u,
    Widget icon,
    String label,
    VoidCallback? action, {
    Color color = _white,
    bool chevron = false,
  }) => InkWell(
    onTap: () {
      Navigator.pop(sheet);
      action?.call();
    },
    child: Container(
      height: 65 * u,
      padding: EdgeInsets.symmetric(horizontal: 23 * u),
      child: Row(
        children: [
          SizedBox(width: 30 * u, child: Center(child: icon)),
          SizedBox(width: 17 * u),
          Text(label, style: _style(17 * u, color, FontWeight.w400)),
          const Spacer(),
          if (chevron) Icon(Icons.chevron_right, color: _grey, size: 28 * u),
        ],
      ),
    ),
  );

  void _showWallet() => _sheet(
    (sheet, u) => [
      _sheetTitle(sheet, u, Text('Balance', style: _style(20 * u))),
      _divider(u),
      for (final (up, label, action) in [
        (false, 'Deposit', widget.onDeposit),
        (true, 'Withdrawal', widget.onWithdraw),
      ])
        _option(
          sheet,
          u,
          CustomPaint(
            size: Size(28 * u, 28 * u),
            painter: _TransferIcon(up: up),
          ),
          label,
          action,
        ),
    ],
  );

  void _showBulk() => _sheet(
    (sheet, u) => [
      _sheetTitle(sheet, u, Text('Bulk Operations', style: _style(20 * u))),
      _divider(u),
      _option(
        sheet,
        u,
        Icon(Icons.layers_outlined, color: _red, size: 30 * u),
        'Close All Positions',
        () => _close((_) => true),
        color: _red,
      ),
      _option(
        sheet,
        u,
        Icon(Icons.trending_down, color: _grey, size: 30 * u),
        'Close Losing Positions',
        () => _close((p) => _profit(p) < 0),
      ),
    ],
  );

  void _showPosition(_Position p) {
    HapticFeedback.mediumImpact();
    _sheet((sheet, u) {
      Icon icon(IconData data, [Color color = _grey]) =>
          Icon(data, color: color, size: 28 * u);
      return [
        ValueListenableBuilder(
          valueListenable: _tick,
          builder: (_, _, _) => _sheetTitle(
            sheet,
            u,
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _title(17 * u),
                      Text(
                        '${_amount(p.open)} → ${_amount(_price)}',
                        style: _style(17 * u, _grey),
                      ),
                    ],
                  ),
                ),
                Text(
                  _amount(_profit(p)),
                  style: _style(19 * u, _profit(p) < 0 ? _red : _blue),
                ),
                SizedBox(width: 8 * u),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 25 * u),
          child: _details(p, u),
        ),
        _divider(u),
        _option(
          sheet,
          u,
          icon(Icons.logout, _red),
          'Close position',
          () => _close((other) => other.ticket == p.ticket),
          color: _red,
        ),
        _option(
          sheet,
          u,
          icon(Icons.tune),
          'Modify position',
          widget.onModify,
        ),
        _divider(u),
        _option(
          sheet,
          u,
          icon(Icons.note_add_outlined),
          'New order',
          widget.onNewOrder,
        ),
        _option(
          sheet,
          u,
          icon(Icons.candlestick_chart_outlined),
          'Chart',
          widget.onChart,
        ),
        _divider(u),
        _option(
          sheet,
          u,
          icon(Icons.checklist),
          'Bulk Operations',
          _showBulk,
          chevron: true,
        ),
      ];
    });
  }

  Widget _summary(String label, String value) => SizedBox(
    height: 38,
    child: Row(
      children: [
        Text(label, style: _style(23)),
        const Expanded(
          child: CustomPaint(size: Size(0, 4), painter: _Dots()),
        ),
        Text(value, style: _style(23)),
      ],
    ),
  );

  Widget _positionsBar() => Container(
    height: 51,
    padding: const EdgeInsets.only(left: 26, right: 6),
    decoration: const BoxDecoration(
      color: Color(0xFF2A2C2F),
      border: Border.symmetric(
        horizontal: BorderSide(color: _line, width: 1.5),
      ),
    ),
    child: Row(
      children: [
        Text('Positions', style: _style(23, _grey)),
        const Spacer(),
        IconButton(
          tooltip: 'Bulk operations',
          onPressed: _showBulk,
          icon: const Icon(Icons.more_horiz, color: _grey, size: 38),
        ),
      ],
    ),
  );

  /// Tap shows or hides the details; long press opens the actions sheet.
  Widget _position(_Position p) {
    final profit = _profit(p);
    final expanded = _expanded == p.ticket;
    return InkWell(
      key: ValueKey(p.ticket),
      onTap: () => setState(() => _expanded = expanded ? null : p.ticket),
      onLongPress: () => _showPosition(p),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _line, width: 1.5)),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 90,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _title(32),
                          Text(
                            '${_amount(p.open)} → ${_amount(_price)}',
                            style: _style(30, _grey),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _amount(profit),
                      style: _style(33, profit < 0 ? _red : _blue),
                    ),
                  ],
                ),
              ),
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: _details(p, 1.75),
              ),
          ],
        ),
      ),
    );
  }
}

/// Dotted leader between a summary label and its value.
class _Dots extends CustomPainter {
  const _Dots();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF5C5F64);
    for (var x = size.width - 14; x > 30; x -= 15.5) {
      canvas.drawCircle(Offset(x, size.height / 2 + 2), 1.8, p);
    }
  }

  @override
  bool shouldRepaint(_Dots old) => false;
}

/// A straight arrow over a flat line: down for deposit, up for withdrawal.
class _TransferIcon extends CustomPainter {
  const _TransferIcon({required this.up});
  final bool up;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 50);
    final p = Paint()
      ..color = _grey
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    final tip = up ? 8.0 : 32.0;
    final wing = up ? 18.0 : 22.0;
    canvas.drawLine(const Offset(25, 8), const Offset(25, 32), p);
    canvas.drawPath(
      Path()
        ..moveTo(15, wing)
        ..lineTo(25, tip)
        ..lineTo(35, wing),
      p,
    );
    canvas.drawLine(const Offset(10, 42), const Offset(40, 42), p);
  }

  @override
  bool shouldRepaint(_TransferIcon old) => old.up != up;
}