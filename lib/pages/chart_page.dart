import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/market.dart';
import '../utils/format.dart';
import '../utils/theme.dart';

const _white = Color(0xFFFFFFFF);
const _blue = Color(0xFF3E95FF);
const _teal = Color(0xFF21999E);
const _red = Color(0xFFFF6250);
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const _frames = {
  'M1': 1,
  'M5': 5,
  'M15': 15,
  'M30': 30,
  'H1': 60,
  'H4': 240,
  'D1': 1440,
};
const _names = {
  'EURUSD': 'Euro vs US Dollar',
  'GBPUSD': 'Great Britain Pound vs US Dollar',
  'USDCHF': 'US Dollar vs Swiss Franc',
  'USDJPY': 'US Dollar vs Japanese Yen',
  'USDCNH': 'US Dollar vs Chinese Yuan',
  'USDRUB': 'US Dollar vs Russian Ruble',
  'AUDUSD': 'Australian Dollar vs US Dollar',
  'NZDUSD': 'New Zealand Dollar vs US Dollar',
};

class _Candle {
  _Candle(this.slot, this.open, this.high, this.low, this.close);
  final int slot; // timeframe periods since the epoch, local time
  final double open;
  double high, low, close;
}

/// Simulated history that ends at the live bid. Swap for real candles if you have them.
List<_Candle> _history(String key, int slot, double bid, int minutes) {
  final rnd = math.Random(key.hashCode);
  final size = bid * .0006 * math.sqrt(minutes / 60);
  final out = <_Candle>[];
  var close = bid;
  for (var i = 0; i < 80; i++) {
    final open = close + (rnd.nextDouble() - .5) * 2 * size;
    out.add(
      _Candle(
        slot - i,
        open,
        math.max(open, close) + rnd.nextDouble() * size * .8,
        math.min(open, close) - rnd.nextDouble() * size * .8,
        close,
      ),
    );
    close = open;
  }
  return out.reversed.toList();
}

class ChartPage extends StatefulWidget {
  const ChartPage(this.market, {super.key, this.onMenu});
  final Market market;
  final VoidCallback? onMenu;

  @override
  State<ChartPage> createState() => _ChartPageState();
}

class _ChartPageState extends State<ChartPage> {
  // Static, so the chart survives switching tabs.
  static final _cache = <String, List<_Candle>>{};
  static String _frame = 'H1';
  bool _trading = false;

  Market get market => widget.market;

  Widget _button(bool buy) {
    final q = market.selected;
    return Expanded(
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: buy ? up : down,
          foregroundColor: ink,
          padding: const EdgeInsets.all(12),
        ),
        onPressed: () => market.trade(buy),
        child: Text('${buy ? 'Buy' : 'Sell'} ${q.format(buy ? q.ask : q.bid)}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = market.selected;
    final quotes = market.quotes.toList();
    final bid = q.bid.toDouble();
    final ask = q.ask.toDouble();
    final minutes = _frames[_frame]!;

    final n = DateTime.now();
    final seconds =
        DateTime.utc(
          n.year,
          n.month,
          n.day,
          n.hour,
          n.minute,
          n.second,
        ).millisecondsSinceEpoch ~/
        1000;
    final slot = seconds ~/ (minutes * 60);

    final key = '${q.symbol} $_frame';
    var candles = _cache[key];
    if (candles == null || slot - candles.last.slot > 80) {
      candles = _cache[key] = _history(key, slot, bid, minutes);
    }
    while (candles.last.slot < slot) {
      final c = candles.last.close;
      candles.add(_Candle(candles.last.slot + 1, c, c, c, c));
      candles.removeAt(0);
    }
    final live = candles.last;
    live
      ..close = bid
      ..high = math.max(live.high, bid)
      ..low = math.min(live.low, bid);

    final left = (slot + 1) * minutes * 60 - seconds;
    String two(int v) => '$v'.padLeft(2, '0');
    final countdown = left >= 3600
        ? '${left ~/ 3600}:${two(left ~/ 60 % 60)}:${two(left % 60)}'
        : '${two(left ~/ 60)}:${two(left % 60)}';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: const Color(0xFF000000),
        child: MediaQuery.withNoTextScaling(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _header(),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _ChartPainter(
                            candles,
                            minutes,
                            bid,
                            ask,
                            q.format(bid),
                            countdown,
                            (v) => q.format(v),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 6,
                        top: 10,
                        child: PopupMenuButton<int>(
                          tooltip: 'Change symbol',
                          padding: EdgeInsets.zero,
                          onSelected: (i) => market.select(quotes[i]),
                          itemBuilder: (_) => [
                            for (var i = 0; i < quotes.length; i++)
                              PopupMenuItem(
                                value: i,
                                child: Text(quotes[i].symbol),
                              ),
                          ],
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _white,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: '${q.symbol} ▾ ',
                                      style: const TextStyle(
                                        color: _blue,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    TextSpan(text: _frame),
                                  ],
                                ),
                              ),
                              Text(
                                _names[q.symbol] ?? q.symbol,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: _white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Positioned(
                        right: 19,
                        bottom: 26,
                        child: Icon(Icons.more_horiz, color: _white, size: 26),
                      ),
                    ],
                  ),
                ),
                if (_trading) _tradePanel(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    Widget slot(Widget child, VoidCallback? onTap, String tip) => Expanded(
      child: Tooltip(
        message: tip,
        child: InkResponse(
          onTap: onTap ?? () {},
          child: Center(child: child),
        ),
      ),
    );
    Widget icon(int type) =>
        CustomPaint(size: const Size(26, 24), painter: _ToolIcon(type));

    return SizedBox(
      height: 60,
      child: Row(
        children: [
          slot(icon(0), null, 'Crosshair'),
          slot(icon(1), null, 'Indicators'),
          Expanded(
            child: PopupMenuButton<String>(
              tooltip: 'Timeframe',
              onSelected: (v) => setState(() => _frame = v),
              itemBuilder: (_) => [
                for (final f in _frames.keys)
                  PopupMenuItem(value: f, child: Text(f)),
              ],
              child: Center(
                child: Text(
                  _frame,
                  style: const TextStyle(
                    color: _white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          slot(icon(2), null, 'Sessions'),
          slot(icon(3), () => setState(() => _trading = !_trading), 'Trade'),
        ],
      ),
    );
  }

  Widget _tradePanel() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Fewer lots',
              onPressed: () => market.changeLots(-.01),
              icon: const Icon(Icons.remove_circle_outline, color: _white),
            ),
            Text(
              '${money(market.lots)} lots',
              style: const TextStyle(color: _white),
            ),
            IconButton(
              tooltip: 'More lots',
              onPressed: () => market.changeLots(.01),
              icon: const Icon(Icons.add_circle_outline, color: _white),
            ),
          ],
        ),
        Row(
          children: [_button(false), const SizedBox(width: 12), _button(true)],
        ),
      ],
    ),
  );
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(
    this.candles,
    this.minutes,
    this.bid,
    this.ask,
    this.bidText,
    this.countdown,
    this.format,
  );
  final List<_Candle> candles;
  final int minutes;
  final double bid, ask;
  final String bidText, countdown;
  final String Function(double) format;

  static const _step = 8.1, _axis = 70.0, _footer = 26.0;

  void _text(Canvas canvas, String s, Offset at, {bool centre = false}) {
    final t = TextPainter(
      text: TextSpan(
        text: s,
        style: const TextStyle(color: _white, fontSize: 11.5),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(canvas, at - Offset(centre ? t.width / 2 : 0, t.height / 2));
    t.dispose();
  }

  void _dashed(Canvas canvas, Offset a, Offset b) {
    final p = Paint()
      ..color = const Color(0xFF4A4D52)
      ..strokeWidth = .8;
    final length = (b - a).distance;
    final dir = (b - a) / length;
    for (var d = 0.0; d < length; d += 9) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + 5, length), p);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - _axis, h = size.height - _footer;
    if (w <= 0 || h <= 10) return;

    final count = math.min(candles.length, (w * .52 / _step).floor());
    final shown = candles.sublist(candles.length - count);
    var hi = math.max(ask, shown.map((c) => c.high).reduce(math.max));
    var lo = math.min(bid, shown.map((c) => c.low).reduce(math.min));
    if (hi == lo) {
      hi += hi * .001;
      lo -= lo * .001;
    }
    double y(double price) => 4 + (hi - price) / (hi - lo) * (h - 7);
    double x(int i) => 6 + i * _step;

    // Horizontal grid and price labels.
    for (var gy = 27.0; gy < h; gy += 37.2) {
      _dashed(canvas, Offset(0, gy), Offset(w, gy));
      _text(
        canvas,
        format(hi - (gy - 4) / (h - 7) * (hi - lo)),
        Offset(w + 4, gy),
      );
      canvas.drawLine(
        Offset(w, gy),
        Offset(w + 3, gy),
        Paint()..color = _white,
      );
    }

    // Vertical grid and time labels, continuing into the empty space.
    for (var i = -6; x(i) < w + 40; i++) {
      final slot = shown.first.slot + i;
      if (slot % 3 == 0 && x(i) >= 0 && x(i) <= w) {
        _dashed(canvas, Offset(x(i), 0), Offset(x(i), h));
      }
      if (slot % 12 == 3) {
        final t = DateTime.fromMillisecondsSinceEpoch(
          slot * minutes * 60000,
          isUtc: true,
        );
        final time =
            '${'${t.hour}'.padLeft(2, '0')}:${'${t.minute}'.padLeft(2, '0')}';
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(0, h, w, _footer));
        _text(
          canvas,
          '${t.day} ${_months[t.month - 1]} $time',
          Offset(x(i), h + 13),
          centre: true,
        );
        canvas.restore();
      }
    }

    for (var i = 0; i < shown.length; i++) {
      final c = shown[i];
      final flat = (y(c.open) - y(c.close)).abs() < .5;
      final p = Paint()
        ..color = flat ? _white : (c.close > c.open ? _teal : _red)
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(x(i), y(c.high)), Offset(x(i), y(c.low)), p);
      final top = math.min(y(c.open), y(c.close));
      canvas.drawRect(
        Rect.fromLTWH(
          x(i) - 2.5,
          top,
          5,
          math.max(1, (y(c.open) - y(c.close)).abs()),
        ),
        p,
      );
    }

    final border = Paint()
      ..color = const Color(0xFF8A8D91)
      ..strokeWidth = 1;
    canvas.drawLine(Offset.zero, Offset(w, 0), border);
    canvas.drawLine(Offset(w, 0), Offset(w, h), border);
    canvas.drawLine(Offset(0, h), Offset(w, h), border);

    canvas.drawLine(
      Offset(0, y(ask)),
      Offset(w, y(ask)),
      Paint()..color = _red,
    );
    canvas.drawLine(
      Offset(0, y(bid)),
      Offset(w, y(bid)),
      Paint()..color = _teal,
    );
    canvas.drawRect(
      Rect.fromLTWH(w + 2, y(ask) - 9, 61, 16),
      Paint()..color = _red,
    );
    _text(canvas, format(ask), Offset(w + 6, y(ask) - 1));
    final top = math.min(y(bid) - 7, h - 33);
    canvas.drawRect(Rect.fromLTWH(w + 2, top, 61, 33), Paint()..color = _teal);
    _text(canvas, bidText, Offset(w + 6, top + 8));
    _text(canvas, countdown, Offset(w + 6, top + 24));
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}

/// Toolbar icons: 0 crosshair, 1 indicators, 2 clock, 3 trade.
class _ToolIcon extends CustomPainter {
  const _ToolIcon(this.type);
  final int type;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final p = Paint()
      ..color = _white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    void line(double a, double b, double c, double d) =>
        canvas.drawLine(Offset(a, b), Offset(c, d), p);

    switch (type) {
      case 0:
        line(-11, 0, -3, 0);
        line(3, 0, 11, 0);
        line(0, -11, 0, -3);
        line(0, 3, 0, 11);
      case 1:
        canvas.drawPath(
          Path()
            ..moveTo(-11, 7)
            ..cubicTo(-5, -5, -2, -3, -1, 2)
            ..cubicTo(1, 8, 5, -4, 11, -7),
          p,
        );
        line(1, -8, -3, 10);
        line(-4, -1, 4, -1);
      case 2:
        p.strokeWidth = 3.4;
        final ring = Rect.fromCircle(center: Offset.zero, radius: 8.5);
        canvas.drawArc(ring, math.pi / 2, math.pi, false, p..color = _red);
        canvas.drawArc(ring, -math.pi / 2, math.pi, false, p..color = _blue);
        p
          ..color = _white
          ..strokeWidth = 1.8;
        line(0, -4, 0, 0);
        line(0, 0, 3, 2);
      default:
        p.style = PaintingStyle.fill;
        const r = Radius.circular(3);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTRB(-12, -8, 0, 8),
            topLeft: r,
            bottomLeft: r,
          ),
          p..color = _red,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTRB(0, -8, 12, 8),
            topRight: r,
            bottomRight: r,
          ),
          p..color = _blue,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTRB(-6, -2, 6, 2), r),
          p..color = _white,
        );
    }
  }

  @override
  bool shouldRepaint(_ToolIcon old) => false;
}
