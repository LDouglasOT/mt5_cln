import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/market.dart';

const _blue = Color(0xFF3E95FF);
const _red = Color(0xFFFF6856);
const _grey = Color(0xFF999DA1);
const _white = Color(0xFFFFFFFF);

// One knob for every text size on this page. Lower means smaller.
const _textScale = 0.85;

TextStyle _font(double size,
        [Color color = _grey, FontWeight weight = FontWeight.w400]) =>
    TextStyle(
      fontFamily: 'sans-serif-condensed',
      fontFamilyFallback: const ['Roboto Condensed', 'Roboto'],
      fontSize: size * _textScale,
      height: 1.15,
      color: color,
      fontWeight: weight,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

class QuotesPage extends StatefulWidget {
  const QuotesPage(this.market,
      {super.key, required this.onOpen, this.onMenu, this.onAdd, this.onEdit});

  final Market market;
  final VoidCallback onOpen;
  final VoidCallback? onMenu, onAdd, onEdit;

  @override
  State<QuotesPage> createState() => _QuotesPageState();
}

class _QuotesPageState extends State<QuotesPage> {
  // Last price and direction, so bid and ask colour independently per tick.
  final _last = <String, (num, bool)>{};

  Color _tick(String key, num price, bool startUp) {
    final old = _last[key];
    final up = old == null
        ? startUp
        : price == old.$1
            ? old.$2
            : price > old.$1;
    _last[key] = (price, up);
    return up ? _blue : _red;
  }

  @override
  Widget build(BuildContext context) {
    final quotes = widget.market.quotes.toList();
    final now = DateTime.now();
    final time = [now.hour, now.minute, now.second]
        .map((v) => '$v'.padLeft(2, '0'))
        .join(':');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: const Color(0xFF000000),
        child: MediaQuery.withNoTextScaling(
          child: SafeArea(
            bottom: false,
            child: Column(children: [
              _header(),
              const SizedBox(height: 7),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  itemExtent: 83.3,
                  itemCount: quotes.length,
                  itemBuilder: (context, i) {
                    final q = quotes[i];
                    final bid = q.format(q.bid);
                    final dot = bid.indexOf('.');
                    final digits = dot < 0 ? 0 : bid.length - dot - 1;
                    final point = math.pow(10, digits);
                    final move = q.bid - q.bid / (1 + q.change / 100);
                    final points = (move * point).round();

                    return _QuoteRow(
                      symbol: q.symbol,
                      percent: '${q.change.toStringAsFixed(2)}%',
                      percentColor: q.change < 0 ? _red : _blue,
                      points: points > 0 ? '+$points' : '$points',
                      time: time,
                      spread: '${(q.spread * point).round()}',
                      bid: bid,
                      ask: q.format(q.ask),
                      low: q.format(q.low),
                      high: q.format(q.high),
                      bidColor: _tick('${q.symbol} bid', q.bid, q.change >= 0),
                      askColor: _tick('${q.symbol} ask', q.ask, q.change >= 0),
                      onTap: () {
                        widget.market.select(q);
                        widget.onOpen();
                      },
                    );
                  },
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    Widget button(IconData icon, double size, VoidCallback? onTap, String tip) =>
        IconButton(
          onPressed: onTap ?? () {},
          tooltip: tip,
          padding: EdgeInsets.zero,
          icon: Icon(icon, color: _white, size: size),
        );

    return SizedBox(
      height: 50,
      
      child: Row(children: [
        button(Icons.menu, 28, widget.onMenu, 'Menu'),
        Text('quotes', style: _font(20, _white, FontWeight.w500)),
        const Spacer(),
        button(Icons.add, 34, widget.onAdd, 'Add symbol'),
        const SizedBox(width: 12),
        button(Icons.edit_outlined, 27, widget.onEdit, 'Edit'),
        const SizedBox(width: 5),
      ]),
    );
  }
}

class _QuoteRow extends StatelessWidget {
  const _QuoteRow({
    required this.symbol,
    required this.percent,
    required this.percentColor,
    required this.points,
    required this.time,
    required this.spread,
    required this.bid,
    required this.ask,
    required this.low,
    required this.high,
    required this.bidColor,
    required this.askColor,
    required this.onTap,
  });

  final String symbol, percent, points, time, spread, bid, ask, low, high;
  final Color percentColor, bidColor, askColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(left: 20, right: 19),
          child: Row(children: [
            SizedBox(
              width: 51,
              height: 83.3,
              child: CustomPaint(painter: _PairFlags(symbol)),
            ),
            Expanded(
              child: Stack(children: [
                _line(
                  10,
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: percent, style: _font(14, percentColor)),
                      TextSpan(text: ' $points', style: _font(14)),
                    ]),
                    maxLines: 1,
                  ),
                ),
                _line(
                  30,
                  Text(symbol,
                      maxLines: 1,
                      style: _font(19, _white, FontWeight.w700)),
                ),
                _line(
                  55,
                  Row(children: [
                    Text('$time ', style: _font(14)),
                    const CustomPaint(
                        size: Size(11, 9), painter: _SpreadIcon()),
                    Text(' $spread', style: _font(14)),
                  ]),
                ),
              ]),
            ),
            _priceColumn(bid, bidColor, 'L: $low'),
            _priceColumn(ask, askColor, 'H: $high'),
          ]),
        ),
      );

  Widget _line(double top, Widget child) =>
      Positioned(top: top, left: 0, right: 0, child: child);

  Widget _priceColumn(String price, Color color, String range) => SizedBox(
        width: 88,
        height: 83.3,
        child: Stack(children: [
          Positioned(
            top: 18,
            right: 0,
            width: 85,
            height: 34,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: _price(price, color),
            ),
          ),
          Positioned(
              top: 57, right: 0, child: Text(range, style: _font(14))),
        ]),
      );

  /// 1.06878 is drawn as small "1.06", large "87", raised "8".
  Widget _price(String price, Color color) {
    final dot = price.indexOf('.');
    final digits = dot < 0 ? 0 : price.length - dot - 1;
    final pipette = digits == 3 || digits == 5;
    final end = pipette ? price.length - 1 : price.length;
    final start = math.max(0, end - 2);

    return Text.rich(
      TextSpan(style: _font(20, color, FontWeight.w500), children: [
        TextSpan(text: price.substring(0, start)),
        TextSpan(
            text: price.substring(start, end),
            style: _font(29, color, FontWeight.w500)),
        if (pipette)
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Transform.translate(
              offset: const Offset(0, -11 * _textScale),
              child: Text(price.substring(end),
                  style: _font(14, color, FontWeight.w500)),
            ),
          ),
      ]),
      maxLines: 1,
    );
  }
}

class _SpreadIcon extends CustomPainter {
  const _SpreadIcon();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = _grey
      ..strokeWidth = 1.2;
    for (final x in [0.6, size.width - 0.6]) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (final y in [3.3, 5.8]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_SpreadIcon old) => false;
}

/// Two overlapping round flags: base currency on top, quote currency behind.
class _PairFlags extends CustomPainter {
  const _PairFlags(this.symbol);
  final String symbol;

  static const _r = 11.3;

  @override
  void paint(Canvas canvas, Size size) {
    if (symbol.length < 6) {
      _flag(canvas, const Offset(18, 41), symbol);
      return;
    }
    _flag(canvas, const Offset(24, 47.5), symbol.substring(3, 6));
    canvas.drawCircle(
        const Offset(12, 35), _r + 1.5, Paint()..color = const Color(0xFF000000));
    _flag(canvas, const Offset(12, 35), symbol.substring(0, 3));
  }

  void _flag(Canvas canvas, Offset centre, String code) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.clipPath(Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: _r)));

    void box(double l, double t, double r, double b, int c) =>
        canvas.drawRect(Rect.fromLTRB(l, t, r, b), Paint()..color = Color(c));
    void fill(int c) => box(-_r, -_r, _r, _r, c);
    void dot(double x, double y, double radius, int c) => canvas.drawCircle(
        Offset(x, y), radius, Paint()..color = Color(c));
    void line(Offset a, Offset b, double w, int c) => canvas.drawLine(
        a,
        b,
        Paint()
          ..color = Color(c)
          ..strokeWidth = w);

    void unionJack(double cx, double cy, double h) {
      box(cx - h, cy - h, cx + h, cy + h, 0xFF0A3D91);
      for (final (w, c) in [(h * .4, 0xFFFFFFFF), (h * .16, 0xFFE0182D)]) {
        line(Offset(cx - h, cy - h), Offset(cx + h, cy + h), w, c);
        line(Offset(cx - h, cy + h), Offset(cx + h, cy - h), w, c);
      }
      for (final (w, c) in [(h * .55, 0xFFFFFFFF), (h * .3, 0xFFE0182D)]) {
        line(Offset(cx - h, cy), Offset(cx + h, cy), w, c);
        line(Offset(cx, cy - h), Offset(cx, cy + h), w, c);
      }
    }

    switch (code) {
      case 'EUR':
        fill(0xFF0552B5);
        for (var i = 0; i < 10; i++) {
          final a = i * math.pi / 5;
          dot(6.2 * math.cos(a), 6.2 * math.sin(a), 1, 0xFFFFD43B);
        }
      case 'USD':
        fill(0xFFF5F5F5);
        for (var i = 0; i < 4; i++) {
          final y = -_r + i * 6.45;
          box(-_r, y, _r, y + 3.2, 0xFFE0182D);
        }
        box(-_r, -_r, 1, 0, 0xFF1F4591);
        for (final x in [-7.0, -4.0, -1.0]) {
          for (final y in [-7.5, -4.5, -1.8]) {
            dot(x, y, .6, 0xFFFFFFFF);
          }
        }
      case 'GBP':
        unionJack(0, 0, _r);
      case 'CHF':
        fill(0xFFE0182D);
        box(-2, -7, 2, 7, 0xFFFFFFFF);
        box(-7, -2, 7, 2, 0xFFFFFFFF);
      case 'JPY':
        fill(0xFFF5F5F5);
        dot(0, 0, 5.2, 0xFFE0182D);
      case 'CNH' || 'CNY':
        fill(0xFFE0182D);
        dot(-4, -3, 3, 0xFFFFD43B);
        for (final o in const [(1.5, -7.0), (3.8, -4.0), (3.8, -0.5), (1.5, 2.5)]) {
          dot(o.$1, o.$2, 1, 0xFFFFD43B);
        }
      case 'RUB':
        fill(0xFFF5F5F5);
        box(-_r, -3.8, _r, 3.8, 0xFF1F5BC4);
        box(-_r, 3.8, _r, _r, 0xFFE0182D);
      case 'AUD' || 'NZD':
        fill(0xFF0A3D91);
        unionJack(-5.5, -5.5, 5.8);
        final star = code == 'NZD' ? 0xFFE0182D : 0xFFFFFFFF;
        dot(5, -4, 1.3, star);
        dot(8, 1, 1.3, star);
        dot(3, 2, 1.3, star);
        dot(5, 7, 1.5, star);
        if (code == 'AUD') dot(-5, 5, 2.2, 0xFFFFFFFF);
      default:
        fill(0xFF3A3D45);
        final text = TextPainter(
          text: TextSpan(
              text: code.substring(0, math.min(3, code.length)),
              style: _font(8, _white, FontWeight.w700)),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
        text.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PairFlags old) => old.symbol != symbol;
}