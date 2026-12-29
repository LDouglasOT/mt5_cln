import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import '../components/mt_app_bar.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/market.dart';
import '../models/quote.dart';

const _white = Color(0xFFFFFFFF);
const _grey = Color(0xFF8E9196);
const _blue = Color(0xFF4A90F0);
const _red = Color(0xFFF25A57);

/// All sizes below are in screenshot pixels; the page is scaled to fit the phone.
const _width = 746.0;

enum _Coin { btc, gold, bch, eurUsd, usdCad, usdJpy }

/// A price split the way it is drawn: small digits, big digits, raised digit.
typedef _Price = (String, String, String);

/// A server quote expressed in whole points, the way the rows draw it.
class _Quote {
  _Quote(this.source);
  final Quote source;

  int _points(double v) => (v * math.pow(10, digits)).round();
  int get digits => source.digits;
  int get bid => _points(source.bid);
  int get ask => _points(source.ask);
  int get spread => ask - bid;
  int get low => _points(source.low);
  int get high => _points(source.high);
  int get change => source.open == 0 ? 0 : bid - _points(source.open);
  double get percent => source.change;
  bool get rising => source.rising;
  String get time {
    final t = source.time;
    if (t == null) return '--:--:--';
    String two(int v) => '$v'.padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  String text(int points) =>
      (points / math.pow(10, digits)).toStringAsFixed(digits);

  _Price price(int points) {
    final s = text(points);
    final end = digits.isOdd ? s.length - 1 : s.length;
    return (
      s.substring(0, end - 2),
      s.substring(end - 2, end),
      s.substring(end),
    );
  }

  /// Low and high use a space between thousands, as MT5 does.
  String grouped(int points) =>
      text(points).replaceFirst(RegExp(r'(?<=\d)(?=\d{3}\.)'), ' ');
}

class _Row {
  const _Row(this.coin, this.symbol, this.quote, {this.dim = false});
  final _Coin coin;
  final String symbol;
  final _Quote quote;
  final bool dim; // grey symbol name
}

class QuotesPage extends StatefulWidget {
  const QuotesPage(this.market, {super.key, this.onMenu});

  final Market market;
  final VoidCallback? onMenu;

  @override
  State<QuotesPage> createState() => _QuotesPageState();
}

class _QuotesPageState extends State<QuotesPage> {
  List<_Row> get _rows => [
    for (final q in widget.market.quotes)
      q.symbol == 'BTCUSD'
          ? _Row(_Coin.btc, 'BTCUSDm', _Quote(q))
          : _Row(_Coin.gold, 'XAUUSDm', _Quote(q)),
  ];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: const Color(0xFF000000),
        child: MediaQuery.withNoTextScaling(
          child: SafeArea(
            bottom: false,
            child: Column(
  children: [
    MtAppBar(
      title: 'Quotes',
      onMenu: widget.onMenu,
      actions: const [
        MtAction(Icon(Icons.add, size: 36), 'Add symbol'),
        MtAction(Icon(Icons.edit_outlined), 'Edit list'),
      ],
    ),
    Expanded(
      child: SingleChildScrollView(
        child: FittedBox(
          fit: BoxFit.fitWidth,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: _width,
            child: Column(
              children: [for (final row in _rows) _rowView(row)],
            ),
          ),
        ),
      ),
    ),
  ],
),
          ),
        ),
      ),
    );
  }

  Widget _header() => SizedBox(
    height: 85,
    child: Stack(
      children: [
        _action(left: 572, type: 0, tip: 'Add symbol'),
        _action(left: 666, type: 1, tip: 'Edit list'),
      ],
    ),
  );

  Widget _action({
    required double left,
    required int type,
    required String tip,
  }) => Positioned(
    left: left,
    top: 3,
    width: 64,
    height: 64,
    child: Tooltip(
      message: tip,
      child: InkResponse(
        onTap: () {},
        child: CustomPaint(painter: _ActionPainter(type)),
      ),
    ),
  );

  static TextStyle _style(
    double size, [
    Color color = _white,
    FontWeight weight = FontWeight.w500,
  ]) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.2,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  Widget _rowView(_Row r) {
    Widget at(double centre, Widget child, {double? left, double? right}) =>
        Positioned(
          left: left,
          right: right,
          top: centre - 26,
          height: 52,
          child: Center(widthFactor: 1, child: child),
        );

    final q = r.quote;
    final color = q.rising ? _blue : _red;

    return SizedBox(
      height: 126,
      child: Stack(
        children: [
          Positioned(
            left: 29,
            top: 34,
            width: 58,
            height: 58,
            child: CustomPaint(painter: _CoinPainter(r.coin)),
          ),
          if (r.coin == _Coin.btc || r.coin == _Coin.bch)
            Positioned(
              left: 29,
              top: 34,
              width: 58,
              height: 58,
              child: Transform.rotate(
                angle: r.coin == _Coin.btc ? .22 : -.22,
                child: const Icon(
                  Icons.currency_bitcoin,
                  color: _white,
                  size: 42,
                ),
              ),
            ),
          at(
            28,
            left: 108,
            Text.rich(
              TextSpan(
                style: _style(21, _grey),
                children: [
                  TextSpan(
                    text: '${q.percent.toStringAsFixed(2)}%  ',
                    style: TextStyle(color: q.change > 0 ? _blue : _red),
                  ),
                  TextSpan(text: '${q.change > 0 ? '+' : ''}${q.change}'),
                ],
              ),
            ),
          ),
          at(
            62,
            left: 108,
            Text(
              r.symbol,
              style: _style(29, r.dim ? _grey : _white, FontWeight.w700),
            ),
          ),
          at(
            98,
            left: 108,
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${q.time} ', style: _style(21, _grey)),
                const CustomPaint(
                  size: Size(20, 16),
                  painter: _SpreadPainter(),
                ),
                Text(' ${q.spread}', style: _style(21, _grey)),
              ],
            ),
          ),
          at(57, right: 163, _price(q.price(q.bid), color)),
          at(57, right: 22, _price(q.price(q.ask), color)),
          at(
            98,
            right: 163,
            Text('L: ${q.grouped(q.low)}', style: _style(19.5, _grey)),
          ),
          at(
            98,
            right: 22,
            Text('H: ${q.grouped(q.high)}', style: _style(19.5, _grey)),
          ),
        ],
      ),
    );
  }

  Widget _price(_Price p, Color color) {
    final (small, big, raised) = p;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            style: _style(27, color, FontWeight.w600),
            children: [
              TextSpan(text: small),
              TextSpan(text: big, style: const TextStyle(fontSize: 37)),
            ],
          ),
        ),
        if (raised.isNotEmpty)
          Text(raised, style: _style(19, color, FontWeight.w600)),
      ],
    );
  }
}

/// Header buttons: 0 plus, 1 pencil.
class _ActionPainter extends CustomPainter {
  const _ActionPainter(this.type);
  final int type;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final p = Paint()
      ..color = _white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeJoin = StrokeJoin.round;
    if (type == 0) {
      canvas.drawLine(const Offset(-18, 0), const Offset(18, 0), p);
      canvas.drawLine(const Offset(0, -18), const Offset(0, 18), p);
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(-15, 15)
          ..lineTo(-12, 5)
          ..lineTo(7, -14)
          ..quadraticBezierTo(11, -18, 15, -14)
          ..quadraticBezierTo(18, -10, 14, -6)
          ..lineTo(-5, 12)
          ..close(),
        p,
      );
      canvas.drawLine(const Offset(3, -10), const Offset(10, -3), p);
    }
  }

  @override
  bool shouldRepaint(_ActionPainter old) => false;
}

class _SpreadPainter extends CustomPainter {
  const _SpreadPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = _grey
      ..strokeWidth = 1.8;
    canvas.drawLine(const Offset(2, 0), Offset(2, size.height), p);
    canvas.drawLine(Offset(18, 0), Offset(18, size.height), p);
    canvas.drawLine(Offset(2, size.height / 2), Offset(18, size.height / 2), p);
  }

  @override
  bool shouldRepaint(_SpreadPainter old) => false;
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter(this.coin);
  final _Coin coin;

  static const _usAt = Offset(38, 38), _topAt = Offset(19, 19);

  @override
  void paint(Canvas canvas, Size size) {
    const c = Offset(29, 29);
    Paint fill(int v) => Paint()..color = Color(v);

    switch (coin) {
      case _Coin.btc:
        canvas.drawCircle(c, 29, fill(0xFFF7931A));
      case _Coin.bch:
        canvas.drawCircle(c, 29, fill(0xFF0AC18E));
      case _Coin.gold:
        canvas.drawCircle(c, 29, fill(0xFFF7C948));
        canvas.drawCircle(c, 20, fill(0xFFEC8B2F));
        canvas.drawPath(
          Path()
            ..moveTo(22, 22)
            ..lineTo(36, 22)
            ..lineTo(41, 36)
            ..lineTo(17, 36)
            ..close(),
          fill(0xFFFFE3A3),
        );
      case _Coin.eurUsd:
        _eu(canvas, _topAt);
        _us(canvas, _usAt);
      case _Coin.usdCad:
        _us(canvas, _topAt);
        _canada(canvas, _usAt);
      case _Coin.usdJpy:
        _us(canvas, _topAt);
        _flag(canvas, _usAt, () {
          canvas.drawPaint(fill(0xFFF2F2F2));
          canvas.drawCircle(_usAt, 8, fill(0xFFD80027));
        });
    }
  }

  /// Draws a round flag with a black ring that separates overlapping flags.
  void _flag(Canvas canvas, Offset c, VoidCallback draw) {
    canvas.drawCircle(c, 20, Paint()..color = const Color(0xFF000000));
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: 18)));
    draw();
    canvas.restore();
  }

  void _us(Canvas canvas, Offset c) => _flag(canvas, c, () {
    canvas.drawPaint(Paint()..color = const Color(0xFFF2F2F2));
    final red = Paint()..color = const Color(0xFFD80027);
    for (var i = 0; i < 4; i++) {
      canvas.drawRect(
        Rect.fromLTWH(c.dx - 18, c.dy - 18 + i * 10.3, 36, 5.1),
        red,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(c.dx - 18, c.dy - 18, 19, 18),
      Paint()..color = const Color(0xFF0052B4),
    );
  });

  void _eu(Canvas canvas, Offset c) => _flag(canvas, c, () {
    canvas.drawPaint(Paint()..color = const Color(0xFF0052B4));
    final gold = Paint()..color = const Color(0xFFFFDA44);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * 11, 2, gold);
    }
  });

  void _canada(Canvas canvas, Offset c) => _flag(canvas, c, () {
    canvas.drawPaint(Paint()..color = const Color(0xFFF2F2F2));
    final red = Paint()..color = const Color(0xFFD80027);
    canvas.drawRect(Rect.fromLTWH(c.dx - 18, c.dy - 18, 9, 36), red);
    canvas.drawRect(Rect.fromLTWH(c.dx + 9, c.dy - 18, 9, 36), red);
    const leaf = [
      Offset(0, -10),
      Offset(3, -4),
      Offset(7, -5),
      Offset(5, 1),
      Offset(8, 4),
      Offset(1, 4),
      Offset(1, 9),
      Offset(-1, 9),
      Offset(-1, 4),
      Offset(-8, 4),
      Offset(-5, 1),
      Offset(-7, -5),
      Offset(-3, -4),
    ];
    canvas.drawPath(
      Path()..addPolygon([for (final o in leaf) c + o], true),
      red,
    );
  });

  @override
  bool shouldRepaint(_CoinPainter old) => old.coin != coin;
}
