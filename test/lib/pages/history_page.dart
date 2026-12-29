import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../components/mt_app_bar.dart';
import '../models/market.dart';
import '../models/position.dart';

const _white = Color(0xFFFFFFFF);
const _blue = Color(0xFF4A90F0);
const _red = Color(0xFFF25A57);
const _grey = Color(0xFF9A9DA3);
const _line = Color(0xFF3A3D42);
const _orange = Color(0xFFF2740F);
const _condensed = 'sans-serif-condensed';

/// All sizes are in screenshot pixels; the page is scaled to fit the phone.
const _width = 746.0;

class _Trade {
  const _Trade(
    this.side,
    this.lots,
    this.open,
    this.close,
    this.time,
    this.profit, {
    required this.symbol,
    this.marked = false,
  });
  final String side, lots, open, close, time, profit, symbol;
  final bool marked; // orange bar on the left
}

/// -2823452.5 -> "-2 823 452.50"
String _spaced(double v, [int digits = 2]) => v
    .toStringAsFixed(digits)
    .replaceAll(RegExp(r'(?<=\d)(?=(\d{3})+\.)'), ' ');

_Trade _toTrade(Position p) {
  final t = p.closedAt!;
  String two(int v) => '$v'.padLeft(2, '0');
  return _Trade(
    p.buy ? 'buy' : 'sell',
    p.lots.toStringAsFixed(2),
    _spaced(p.entry, p.quote.digits),
    _spaced(p.current, p.quote.digits),
    '${t.year}.${two(t.month)}.${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)}',
    _spaced(p.profit),
    symbol: '${p.quote.symbol}m',
    marked: p.bot,
  );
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
);

class HistoryPage extends StatefulWidget {
  const HistoryPage(this.market, {super.key, this.onMenu});

  // Closed trades come from the server's database.
  final Market market;
  final VoidCallback? onMenu;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  bool _reversed = false;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: ThemeData.dark(),
        child: Material(
          color: const Color(0xFF000000),
          child: MediaQuery.withNoTextScaling(
            child: SafeArea(
              bottom: false,
              child: Column(
  children: [
    _header(),
    Expanded(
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
  ],
),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page() {
    final all = [for (final p in widget.market.closed) _toTrade(p)];
    final trades = _reversed ? all.reversed.toList() : all;

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          // _header(),
          TabBar(
            indicatorColor: _blue,
            indicatorWeight: 3,
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: const Color(0x00000000),
            labelColor: _white,
            unselectedLabelColor: _grey,
            labelStyle: _style(24),
            unselectedLabelStyle: _style(24),
            tabs: const [
              Tab(height: 84, text: 'POSITIONS'),
              Tab(height: 84, text: 'ORDERS'),
              Tab(height: 84, text: 'DEALS'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _summaryBlock(),
                    for (final t in trades) _tradeRow(t),
                  ],
                ),
                const _EmptyHistory(),
                ListView(padding: EdgeInsets.zero, children: [_summaryBlock()]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryBlock() => Container(
    padding: const EdgeInsets.fromLTRB(25, 16, 26, 16),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: _line, width: 1.5)),
    ),
    child: Column(
      children: [
        for (final (label, value) in [
          for (final (label, key) in const [
            ('Profit:', 'profit'),
            ('Deposit', 'deposit'),
            ('Withdrawal:', 'withdrawal'),
            ('Swap:', 'swap'),
            ('Commission:', 'commission'),
            ('Balance:', 'balance'),
          ])
            (label, _spaced(widget.market.summary[key] ?? 0)),
        ])
          SizedBox(
            height: 38,
            child: Row(
              children: [
                Text(label, style: _style(23)),
                const Expanded(
                  child: CustomPaint(size: Size(0, 4), painter: _Dots()),
                ),
                Text(
                  value,
                  style: _style(
                    23,
                    label == 'Profit:' && value.startsWith('-') ? _red : _white,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _tradeRow(_Trade t) {
    final sideColor = t.side == 'buy' ? _blue : _red;
    return Container(
      height: 90,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _line, width: 1.5)),
      ),
      child: Stack(
        children: [
          if (t.marked)
            const Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 6,
              child: ColoredBox(color: _orange),
            ),
          Positioned(
            left: 22,
            top: 14,
            child: Text.rich(
              TextSpan(
                style: _style(32),
                children: [
                  TextSpan(text: '${t.symbol}, '),
                  TextSpan(
                    text: '${t.side} ${t.lots}',
                    style: TextStyle(
                      color: sideColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 22,
            top: 52,
            child: Text('${t.open} → ${t.close}', style: _style(30, _grey)),
          ),
          Positioned(
            right: 22,
            top: 18,
            child: Text(t.time, style: _style(24, _grey, FontWeight.w500)),
          ),
          Positioned(
            right: 22,
            top: 54,
            child: Text(
              t.profit,
              style: _style(30, t.profit.startsWith('-') ? _red : _blue),
            ),
          ),
        ],
      ),
    );
  }

 Widget _header() => MtAppBar(
  title: 'History',
  subtitle: 'All symbols',
  onMenu: widget.onMenu,
  actions: [
    const MtAction(Icon(Icons.currency_exchange), 'Currency'),
    MtAction(
      Transform.flip(flipX: true, child: const Icon(Icons.swap_vert)),
      'Reverse order',
      onTap: () => setState(() => _reversed = !_reversed),
    ),
    const MtAction(Icon(Icons.calendar_month_outlined), 'Period'),
    const MtAction(
      CustomPaint(size: Size(26, 26), painter: _ReportIcon()),
      'Report',
    ),
  ],
);

  Widget _tool(Widget icon, String tip, [VoidCallback? onTap]) => SizedBox(
    width: 72,
    child: Tooltip(
      message: tip,
      child: InkResponse(
        onTap: onTap ?? () {},
        child: Center(child: icon),
      ),
    ),
  );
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

/// Solid calendar showing the period, "3".
class _CalendarIcon extends CustomPainter {
  const _CalendarIcon();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = _white;
    canvas.drawRRect(
      RRect.fromLTRBR(1, 6, 41, 41, const Radius.circular(6)),
      p,
    );
    canvas.drawRRect(RRect.fromLTRBR(9, 0, 15, 8, const Radius.circular(2)), p);
    canvas.drawRRect(
      RRect.fromLTRBR(27, 0, 33, 8, const Radius.circular(2)),
      p,
    );
    final t = TextPainter(
      text: TextSpan(text: '3', style: _style(26, const Color(0xFF000000))),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(canvas, Offset(21 - t.width / 2, 24 - t.height / 2));
    t.dispose();
  }

  @override
  bool shouldRepaint(_CalendarIcon old) => false;
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const CustomPaint(size: Size(270, 260), painter: _TrayIcon()),
      const SizedBox(height: 56),
      Text(
        'Empty history',
        style: _style(29, const Color(0xFFB8B8B8), FontWeight.w500),
      ),
    ],
  );
}

class _TrayIcon extends CustomPainter {
  const _TrayIcon();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 139, size.height / 134);
    final body = Path()
      ..moveTo(16, 9)
      ..quadraticBezierTo(21, 0, 31, 0)
      ..lineTo(108, 0)
      ..quadraticBezierTo(118, 0, 123, 9)
      ..lineTo(137, 58)
      ..quadraticBezierTo(139, 64, 139, 70)
      ..lineTo(139, 120)
      ..quadraticBezierTo(139, 134, 125, 134)
      ..lineTo(14, 134)
      ..quadraticBezierTo(0, 134, 0, 120)
      ..lineTo(0, 70)
      ..quadraticBezierTo(0, 64, 2, 58)
      ..close();
    final opening = Path()
      ..moveTo(33, 16)
      ..quadraticBezierTo(35, 11, 41, 11)
      ..lineTo(98, 11)
      ..quadraticBezierTo(104, 11, 106, 16)
      ..lineTo(124, 65)
      ..quadraticBezierTo(126, 71, 120, 71)
      ..lineTo(94, 71)
      ..cubicTo(94, 87, 83, 100, 69.5, 100)
      ..cubicTo(56, 100, 45, 87, 45, 71)
      ..lineTo(19, 71)
      ..quadraticBezierTo(13, 71, 15, 65)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFF323232));
    canvas.drawPath(opening, Paint()..color = const Color(0xFF000000));
  }

  @override
  bool shouldRepaint(_TrayIcon old) => false;
}

/// Bars with a rising arrow.
class _ReportIcon extends CustomPainter {
  const _ReportIcon();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final p = Paint()
      ..color = _white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (final (x, top) in [(4.0, 16.0), (10.0, 13.0), (16.0, 16.0)]) {
      canvas.drawLine(Offset(x, top), Offset(x, 22), p);
    }
    canvas.drawPath(
      Path()
        ..moveTo(2, 12)
        ..lineTo(9, 5)
        ..lineTo(13, 10)
        ..lineTo(21, 3),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(16, 3)
        ..lineTo(21.5, 2.5)
        ..lineTo(21, 8),
      p,
    );
  }

  @override
  bool shouldRepaint(_ReportIcon old) => false;
}
