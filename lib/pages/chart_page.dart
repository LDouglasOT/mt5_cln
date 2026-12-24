import 'dart:async';
import 'dart:math' as math;
import '../components/mt_app_bar.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../components/mt_app_bar.dart';
import '../models/market.dart';
import '../utils/format.dart';
import 'indicators_page.dart';

const _white = Color(0xFFFFFFFF);
const _blue = Color(0xFF2F86FF);
const _teal = Color(0xFF21999E);
const _red = Color(0xFFFF6250);
const _grey = Color(0xFF8A8D91);
const _panel = Color(0xFF2B2F33);
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _frames = {
  'M1': 1, 'M5': 5, 'M15': 15, 'M30': 30, 'H1': 60,
  'H4': 240, 'D1': 1440, 'W1': 10080, 'MN': 43200,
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
const _orderTypes = [
  'Market Execution', 'Buy Limit', 'Sell Limit', 'Buy Stop', 'Sell Stop',
];

class _Candle {
  _Candle(this.slot, this.open, this.high, this.low, this.close);
  final int slot; // timeframe periods since the epoch, local time
  final double open;
  double high, low, close;
}

/// An open trade or pending order drawn on the chart.
class _Order {
  _Order(this.symbol, this.type, this.lots, this.price, this.sl, this.tp);
  final String symbol, type; // 'Buy', 'Sell' or a pending type
  final double lots, price;
  final double? sl, tp;
  bool get pending => type != 'Buy' && type != 'Sell';
}

class _Line {
  const _Line(this.price, this.label, this.color, {this.solid = false, this.tag = false});
  final double price;
  final String label;
  final Color color;
  final bool solid, tag;
}

/// Maps prices to pixels, shared by the painter and the drag gestures.
class _Scale {
  const _Scale(this.hi, this.lo, this.h);
  final double hi, lo, h;
  double y(double p) => 4 + (hi - p) / (hi - lo) * (h - 7);
  double price(double y) => hi - (y - 4) / (h - 7) * (hi - lo);
}

/// Simulated history that ends at the live bid. Swap for real candles if you have them.
List<_Candle> _history(String key, int slot, double bid, int minutes) {
  final rnd = math.Random(key.hashCode);
  final size = bid * .0006 * math.sqrt(minutes / 60);
  final out = <_Candle>[];
  var close = bid;
  for (var i = 0; i < 400; i++) {
    final open = close + (rnd.nextDouble() - .5) * 2 * size;
    out.add(_Candle(
      slot - i,
      open,
      math.max(open, close) + rnd.nextDouble() * size * .8,
      math.min(open, close) - rnd.nextDouble() * size * .8,
      close,
    ));
    close = open;
  }
  return out.reversed.toList();
}

class ChartPage extends StatefulWidget {
  const ChartPage(this.market, {super.key, this.onMenu, this.onSheet});
  final Market market;
  final VoidCallback? onMenu;

  /// Lets the shell hide its bottom nav while the order sheet is open.
  final ValueChanged<bool>? onSheet;

  @override
  State<ChartPage> createState() => _ChartPageState();
}

class _ChartPageState extends State<ChartPage> {
  // Static, so the chart survives switching tabs.
  static final _cache = <String, List<_Candle>>{};
  static final _orders = <_Order>[];
  static String _frame = 'M5';
  static bool _priceBar = true;

  bool _picking = false, _sheet = false;
  String _type = _orderTypes.first;
  double? _pending, _sl, _tp;
  String? _drag;
  double _lastBid = 0, _lastAsk = 0;
  Color _bidColor = _blue, _askColor = _blue;
  final _popups = <(int, String, String, String)>[];
  var _popupId = 0;

  // Zoom and view state, kept across tab switches.
  static double _step = 8.1, _zoom = 1, _offset = 0;
  static final _shownBid = <String, double>{};
  static final _shownAt = <String, DateTime>{};

  double _bid = 0, _ask = 0, _startStep = 8.1;
  bool _crossOn = false;
  double? _crossX;
  Timer? _clock;

  Market get market => widget.market;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  /// The simulated market jumps too fast for real candles, so the chart moves
  /// towards it at most once a second, by about a tenth of a pip.
  double _calm(String symbol, double target) {
    final now = DateTime.now();
    final last = _shownBid[symbol];
    if (last != null &&
        now.difference(_shownAt[symbol]!) < const Duration(seconds: 1)) {
      return last;
    }
    final most = target * .000008;
    final next =
        last == null ? target : last + (target - last).clamp(-most, most);
    _shownAt[symbol] = now;
    return _shownBid[symbol] = next;
  }

  Future<void> _typeLots() async {
    var text = money(market.lots);
    final typed = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lot size'),
        content: TextFormField(
          initialValue: text,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (v) => text = v,
          onFieldSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, text),
            child: const Text('Set'),
          ),
        ],
      ),
    );
    final lots = double.tryParse((typed ?? '').replaceAll(',', '.'));
    if (!mounted || lots == null || lots < .01) return;
    market.changeLots(lots - market.lots.toDouble());
    setState(() {});
  }

  void _popup(String side, String status) {
    final id = _popupId++;
    setState(() => _popups.add(
        (id, side, '${money(market.lots)}  ${market.selected.symbol}', status)));
    Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _popups.removeWhere((p) => p.$1 == id));
    });
  }

  void _trade(bool buy) {
    final q = market.selected;
    market.trade(buy);
    _orders.add(_Order(q.symbol, buy ? 'Buy' : 'Sell', market.lots.toDouble(),
        buy ? _ask : _bid, _sl, _tp));
    _sl = _tp = null;
    _popup(buy ? 'Buy' : 'Sell', 'done');
  }

  void _setSheet(bool open) {
    setState(() {
      _sheet = open;
      if (!open) {
        _type = _orderTypes.first;
        _pending = _sl = _tp = null;
      }
    });
    widget.onSheet?.call(open);
  }

  void _setType(String type) {
    final gap = _bid * .0004;
    final above = type == 'Sell Limit' || type == 'Buy Stop';
    setState(() {
      _type = type;
      _pending = type == _orderTypes.first
          ? null
          : (above ? _ask + gap : _bid - gap);
    });
  }

  void _send() {
    final price = _pending;
    if (price == null) {
      // Market execution: the Sell and Buy buttons place the trade.
      setState(() => _priceBar = true);
      return;
    }
    final q = market.selected;
    final valid = switch (_type) {
      'Buy Limit' => price < _ask,
      'Sell Limit' => price > _bid,
      'Buy Stop' => price > _ask,
      _ => price < _bid,
    };
    if (valid) {
      _orders.add(_Order(
          q.symbol, _type, market.lots.toDouble(), price, _sl, _tp));
    }
    _popup(_type, valid ? 'placed' : 'invalid price');
    if (valid) _setSheet(false);
  }

  double _profit(_Order o) {
    final now = o.type == 'Buy' ? _bid : _ask;
    final raw = (o.type == 'Buy' ? now - o.price : o.price - now) *
        o.lots *
        100000;
    return o.symbol.startsWith('USD') ? raw / now : raw;
  }

  List<_Line> _lines() {
    final out = <_Line>[];
    for (final o in _orders.where((o) => o.symbol == market.selected.symbol)) {
      var label = '${o.type.toUpperCase()} ${money(o.lots)}';
      if (!o.pending && !_sheet) {
        final p = _profit(o);
        label += ',  ${p >= 0 ? '+' : ''}${p.toStringAsFixed(2)} USD';
      }
      out.add(_Line(o.price, label, _sheet ? _grey : _blue, tag: !_sheet));
      if (o.sl != null) out.add(_Line(o.sl!, 'SL', _red));
      if (o.tp != null) out.add(_Line(o.tp!, 'TP', _teal));
    }
    if (_pending != null) {
      out.add(_Line(_pending!, '${_type.toUpperCase()} ${money(market.lots)}',
          _blue, solid: true, tag: true));
    }
    if (_sl != null) out.add(_Line(_sl!, 'SL', _red, solid: true, tag: true));
    if (_tp != null) out.add(_Line(_tp!, 'TP', _teal, solid: true, tag: true));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final q = market.selected;
    final quotes = market.quotes.toList();
    final bid = _bid = _calm(q.symbol, q.bid.toDouble());
    final ask = _ask = bid + q.ask.toDouble() - q.bid.toDouble();
    final minutes = _frames[_frame]!;

    if (_lastBid != 0 && bid != _lastBid) {
      _bidColor = bid > _lastBid ? _blue : _red;
    }
    if (_lastAsk != 0 && ask != _lastAsk) {
      _askColor = ask > _lastAsk ? _blue : _red;
    }
    _lastBid = bid;
    _lastAsk = ask;

    final n = DateTime.now();
    final seconds = DateTime.utc(
                n.year, n.month, n.day, n.hour, n.minute, n.second)
            .millisecondsSinceEpoch ~/
        1000;
    final slot = seconds ~/ (minutes * 60);

    final key = '${q.symbol} $_frame';
    var candles = _cache[key];
    if (candles == null || slot - candles.last.slot > 400) {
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
    final data = candles; // non-null inside the layout closure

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
                SizedBox(
                  height: 56,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: _picking ? _frameRow() : _header(),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  child: _priceBar
                      ? _bar(q.format(bid), q.format(ask))
                      : const SizedBox(width: double.infinity),
                ),
                Expanded(child: LayoutBuilder(builder: (_, box) {
                  final w = box.maxWidth - _ChartPainter.axis;
                  final h = box.maxHeight - _ChartPainter.footer;
                  final count = math.max(
                      1,
                      math.min(data.length,
                          (w * .88 / _step).floor()));
                  _offset = _offset.clamp(0.0, (data.length - count).toDouble());
                  final end = data.length - _offset.round();
                  final shown = data.sublist(end - count, end);
                  var hi = math.max(
                      ask, shown.map((c) => c.high).reduce(math.max));
                  var lo = math.min(
                      bid, shown.map((c) => c.low).reduce(math.min));
                  if (hi == lo) {
                    hi += hi * .001;
                    lo -= lo * .001;
                  }
                  // Squeeze the prices towards the middle line, or stretch them.
                  final mid = (hi + lo) / 2, half = (hi - lo) / 2 / _zoom;
                  final scale = _Scale(mid + half, mid - half, h);
                  return Stack(children: [
                    Positioned.fill(
                      child: GestureDetector(
                        onScaleStart: (d) {
                          _startStep = _step;
                          final at = d.localFocalPoint;
                          _drag = at.dx > w
                              ? 'price'
                              : at.dy > h
                                  ? 'time'
                                  : null;
                          if (_drag != null) return;
                          var best = 24.0;
                          for (final e in {
                            'pending': _pending,
                            'sl': _sl,
                            'tp': _tp,
                          }.entries) {
                            if (e.value == null) continue;
                            final gap = (scale.y(e.value!) - at.dy).abs();
                            if (gap < best) {
                              best = gap;
                              _drag = e.key;
                            }
                          }
                          if (_drag == null &&
                              _crossOn &&
                              ((_crossX ?? w / 2) - at.dx).abs() < 24) {
                            _drag = 'cross';
                          }
                        },
                        onScaleUpdate: (d) {
                          final at = d.localFocalPoint;
                          final move = d.focalPointDelta;
                          final p = scale.price(at.dy.clamp(4.0, h - 3));
                          setState(() {
                            if (d.pointerCount > 1) {
                              _step = (_startStep * d.scale).clamp(2.0, 32.0);
                              return;
                            }
                            switch (_drag) {
                              case 'price' || 'time':
                                // Down on prices or left on times squeezes.
                                final by =
                                    _drag == 'price' ? -move.dy : move.dx;
                                _zoom = (_zoom * math.exp(by * .015))
                                    .clamp(.005, 6.0);
                              case 'pending':
                                _pending = p;
                              case 'sl':
                                _sl = p;
                              case 'tp':
                                _tp = p;
                              case 'cross':
                                _crossX = at.dx.clamp(0.0, w);
                              default:
                                _offset += move.dx / _step;
                            }
                          });
                        },
                        onDoubleTap: () => setState(() {
                          _zoom = 1;
                          _step = 8.1;
                          _offset = 0;
                        }),
                        // Long press a line to remove it from the chart.
                        onLongPressStart: (d) {
                          for (final o in _orders.reversed) {
                            if (o.symbol == q.symbol &&
                                (scale.y(o.price) - d.localPosition.dy).abs() <
                                    14) {
                              setState(() => _orders.remove(o));
                              break;
                            }
                          }
                        },
                        child: CustomPaint(
                          painter: _ChartPainter(data, shown, scale,
                              minutes, bid, ask, countdown, _lines(),
                              (v) => q.format(v), _step, end - count,
                              _crossOn ? _crossX ?? w / 2 : null),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 6,
                      top: 8,
                      child: PopupMenuButton<int>(
                        tooltip: 'Change symbol',
                        padding: EdgeInsets.zero,
                        onSelected: (i) {
                          market.select(quotes[i]);
                          setState(() {
                            _pending = _sl = _tp = null;
                            _type = _orderTypes.first;
                            _lastBid = _lastAsk = 0;
                          });
                        },
                        itemBuilder: (_) => [
                          for (var i = 0; i < quotes.length; i++)
                            PopupMenuItem(
                                value: i, child: Text(quotes[i].symbol)),
                        ],
                        child: Text.rich(TextSpan(
                          style:
                              const TextStyle(fontSize: 13, color: _white),
                          children: [
                            TextSpan(
                              text: '${q.symbol} ▾ ',
                              style: const TextStyle(
                                  color: _blue, fontWeight: FontWeight.w700),
                            ),
                            TextSpan(
                                text:
                                    '$_frame\n${_names[q.symbol] ?? q.symbol}'),
                          ],
                        )),
                      ),
                    ),
                    const Positioned(
                      right: 19,
                      bottom: 26,
                      child: Icon(Icons.more_horiz, color: _white, size: 26),
                    ),
                    Positioned(
                      left: w * .29,
                      right: 70,
                      top: 0,
                      bottom: _ChartPainter.footer,
                      child: IgnorePointer(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: ListView(
                            shrinkWrap: true,
                            reverse: true,
                            children: [
                              for (final p in _popups.reversed) _toast(p),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ]);
                })),
                if (_sheet) _orderSheet(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tool(Widget child, VoidCallback onTap, String tip) => Expanded(
        child: Tooltip(
          message: tip,
          child: InkResponse(onTap: onTap, child: Center(child: child)),
        ),
      );

  Widget _header() {
    Widget icon(int type) =>
        CustomPaint(size: const Size(26, 24), painter: _ToolIcon(type));
    return Row(key: const ValueKey('tools'), children: [
      Expanded(
  flex: 2,
  child: Align(
    alignment: Alignment.centerLeft,
    child: MtMenuButton(widget.onMenu),
  ),
),
      _tool(icon(0), () => setState(() => _crossOn = !_crossOn),
          'Crosshair'),
      _tool(icon(1), () async {
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => IndicatorsPage(
              symbol: market.selected.symbol, frame: _frame),
        ));
        if (mounted) setState(() {});
      }, 'Indicators'),
      _tool(
        Text(_frame,
            style: const TextStyle(
                color: _white, fontSize: 15, fontWeight: FontWeight.w700)),
        () => setState(() => _picking = true),
        'Timeframe',
      ),
      _tool(icon(2), () => _setSheet(!_sheet), 'Order'),
      _tool(icon(3), () => setState(() => _priceBar = !_priceBar),
          'Show or hide Sell and Buy'),
    ]);
  }

  Widget _frameRow() => Row(key: const ValueKey('frames'), children: [
        for (final f in _frames.keys)
          _tool(
            Text(f,
                style: TextStyle(
                    color: f == _frame ? _blue : _white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
            () => setState(() {
              _frame = f;
              _picking = false;
            }),
            f,
          ),
        _tool(const Icon(Icons.settings_outlined, color: _white),
            () => setState(() => _picking = false), 'Close'),
      ]);

  Widget _bar(String bid, String ask) {
    Widget side(bool buy, String price) {
      // The last digit is a superscript on 3 and 5 decimal quotes.
      final dot = price.indexOf('.');
      final places = dot < 0 ? 0 : price.length - dot - 1;
      final end = price.length - (places == 3 || places == 5 ? 1 : 0);
      final start = math.max(0, end - 2);
      return Expanded(
        flex: 4,
        child: Material(
          color: buy ? _askColor : _bidColor,
          child: InkWell(
            onTap: () => _trade(buy),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(buy ? 'BUY' : 'SELL',
                      style: const TextStyle(
                          color: _white, fontSize: 9, height: 1)),
                  Center(
                    child: Text.rich(TextSpan(
                      style: const TextStyle(
                          color: _white,
                          fontSize: 13,
                          height: 1.1,
                          fontWeight: FontWeight.w700),
                      children: [
                        TextSpan(text: price.substring(0, start)),
                        TextSpan(
                            text: price.substring(start, end),
                            style: const TextStyle(fontSize: 20)),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.top,
                          child: Text(price.substring(end),
                              style: const TextStyle(
                                  color: _white, fontSize: 10)),
                        ),
                      ],
                    )),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget step(IconData icon, double by, String tip) => IconButton(
          tooltip: tip,
          padding: EdgeInsets.zero,
          onPressed: () {
            market.changeLots(by);
            setState(() {});
          },
          icon: Icon(icon, color: _white),
        );

    return SizedBox(
      height: 38,
      child: Row(children: [
        side(false, bid),
        Expanded(
          flex: 6,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              step(Icons.keyboard_arrow_down, -.01, 'Fewer lots'),
              InkWell(
                onTap: _typeLots,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text(money(market.lots),
                      style: const TextStyle(color: _white, fontSize: 16)),
                ),
              ),
              step(Icons.keyboard_arrow_up, .01, 'More lots'),
            ],
          ),
        ),
        side(true, ask),
      ]),
    );
  }

  Widget _toast((int, String, String, String) p) {
    const bold = TextStyle(fontWeight: FontWeight.w700, fontSize: 13);
    final parts = p.$3.split('  ');
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: _panel,
        border: Border(left: BorderSide(color: _blue, width: 3)),
      ),
      child: Row(children: [
        Text(parts[1], style: bold.copyWith(color: _white)),
        const SizedBox(width: 10),
        Text(p.$2, style: bold.copyWith(color: _blue)),
        const SizedBox(width: 10),
        Text(parts[0], style: bold.copyWith(color: _white)),
        const Spacer(),
        Text(p.$4, style: bold.copyWith(color: _blue)),
      ]),
    );
  }

  Widget _orderSheet() {
    final q = market.selected;
    Widget circle(String text, Color color, VoidCallback onTap) => InkResponse(
          onTap: onTap,
          child: Container(
            width: 36,
            height: 36,
            margin: const EdgeInsets.only(right: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color),
              color: (text == 'SL' ? _sl : _tp) != null
                  ? color.withValues(alpha: .25)
                  : null,
            ),
            child: Text(text, style: TextStyle(color: color)),
          ),
        );
    // Default SL sits on the losing side of the order, TP on the winning side.
    final base = _pending ?? _bid;
    final gap =
        _bid * (_type.startsWith('Sell') ? -.0005 : .0005);

    return Container(
      decoration: const BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.fromLTRB(
          14, 0, 14, 10 + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _setSheet(false),
          onVerticalDragEnd: (_) => _setSheet(false),
          child: SizedBox(
            width: double.infinity,
            height: 18,
            child: Center(
              child: Container(width: 46, height: 4, color: _grey),
            ),
          ),
        ),
        Row(children: [
          Text('${q.symbol} ⇅',
              style: const TextStyle(
                  color: _blue, fontSize: 18, fontWeight: FontWeight.w700)),
          const Spacer(),
          circle('SL', _red,
              () => setState(() => _sl = _sl == null ? base - gap : null)),
          circle('TP', _teal,
              () => setState(() => _tp = _tp == null ? base + gap : null)),
          IconButton(
            tooltip: 'Send order',
            onPressed: _send,
            icon: const Icon(Icons.arrow_forward, color: _blue, size: 28),
          ),
        ]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final t in _orderTypes)
              TextButton(
                onPressed: () => _setType(t),
                child: Text(t,
                    style: TextStyle(
                        color: t == _type ? _blue : _grey,
                        fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.all, this.shown, this.scale, this.minutes, this.bid,
      this.ask, this.countdown, this.lines, this.format, this.step, this.first,
      this.crossX);
  final double step;
  final int first; // index in [all] of the first visible candle
  final double? crossX;
  final List<_Candle> all, shown;
  final _Scale scale;
  final int minutes;
  final double bid, ask;
  final String countdown;
  final List<_Line> lines;
  final String Function(double) format;

  static const axis = 70.0, footer = 26.0;

  void _text(Canvas canvas, String s, Offset at,
      {bool centre = false, Color color = _white}) {
    final t = TextPainter(
      text: TextSpan(text: s, style: TextStyle(color: color, fontSize: 11.5)),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(canvas, at - Offset(centre ? t.width / 2 : 0, t.height / 2));
    t.dispose();
  }

  void _dashed(Canvas canvas, Offset a, Offset b,
      [Color color = const Color(0xFF4A4D52)]) {
    final p = Paint()
      ..color = color
      ..strokeWidth = .8;
    final length = (b - a).distance;
    final dir = (b - a) / length;
    for (var d = 0.0; d < length; d += 9) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + 5, length), p);
    }
  }

  /// Moving averages (14) and Bollinger Bands (20, 2).
  void _indicators(Canvas canvas) {
    if (indicatorsHidden) return;
    final start = first;
    void curve(Color color, double Function(int) value) {
      final path = Path();
      for (var i = 0; i < shown.length; i++) {
        final at = Offset(6 + i * step, scale.y(value(start + i)));
        i == 0 ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke);
    }

    List<double> window(int i, int n) =>
        [for (var j = math.max(0, i - n + 1); j <= i; j++) all[j].close];
    double mean(List<double> v) => v.reduce((a, b) => a + b) / v.length;

    if (chartIndicators.contains(indicatorNames[0])) {
      curve(_red, (i) => mean(window(i, 14)));
    }
    if (chartIndicators.contains(indicatorNames[1])) {
      var e = all.first.close;
      final ema = [for (final c in all) e += (c.close - e) * 2 / 15];
      curve(const Color(0xFFFFC233), (i) => ema[i]);
    }
    if (chartIndicators.contains(indicatorNames[2])) {
      for (final k in [-2, 0, 2]) {
        curve(const Color(0xFF3CB371), (i) {
          final v = window(i, 20);
          final m = mean(v);
          final sd =
              math.sqrt(mean([for (final x in v) (x - m) * (x - m)]));
          return m + k * sd;
        });
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - axis, h = size.height - footer;
    if (w <= 0 || h <= 10) return;
    final y = scale.y;
    double x(int i) => 6 + i * step;

    for (var gy = 27.0; gy < h; gy += 32) {
      _dashed(canvas, Offset(0, gy), Offset(w, gy));
      _text(canvas, format(scale.price(gy)), Offset(w + 4, gy));
      canvas.drawLine(
          Offset(w, gy), Offset(w + 3, gy), Paint()..color = _white);
    }

    // Keep time labels about the same distance apart at any zoom.
    final every = math.max(4, (97 / step / 4).round() * 4);
    for (var i = -(60 / step).ceil(); x(i) < w + 40; i++) {
      final slot = shown.first.slot + i;
      if (slot % (every ~/ 4) == 0 && x(i) >= 0 && x(i) <= w) {
        _dashed(canvas, Offset(x(i), 0), Offset(x(i), h));
      }
      if (slot % every == 0) {
        final t = DateTime.fromMillisecondsSinceEpoch(slot * minutes * 60000,
            isUtc: true);
        final time = '${'${t.hour}'.padLeft(2, '0')}:'
            '${'${t.minute}'.padLeft(2, '0')}';
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(0, h, w, footer));
        _text(canvas, '${t.day} ${_months[t.month - 1]} $time',
            Offset(x(i), h + 13),
            centre: true);
        canvas.restore();
      }
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, h));
    for (var i = 0; i < shown.length; i++) {
      final c = shown[i];
      final flat = (y(c.open) - y(c.close)).abs() < .5;
      final p = Paint()
        ..color = flat ? _white : (c.close > c.open ? _teal : _red)
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(x(i), y(c.high)), Offset(x(i), y(c.low)), p);
      canvas.drawRect(
        Rect.fromLTWH(x(i) - step * .31, math.min(y(c.open), y(c.close)),
            step * .62,
            math.max(1, (y(c.open) - y(c.close)).abs())),
        p,
      );
    }
    _indicators(canvas);
    canvas.restore();

    final border = Paint()
      ..color = _grey
      ..strokeWidth = 1;
    canvas.drawLine(Offset.zero, Offset(w, 0), border);
    canvas.drawLine(Offset(w, 0), Offset(w, h), border);
    canvas.drawLine(Offset(0, h), Offset(w, h), border);

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, h));
    canvas.drawLine(
        Offset(0, y(ask)), Offset(w, y(ask)), Paint()..color = _red);
    canvas.drawLine(
        Offset(0, y(bid)), Offset(w, y(bid)), Paint()..color = _teal);
    canvas.restore();
    canvas.drawRect(
        Rect.fromLTWH(w + 2, y(ask) - 9, 61, 16), Paint()..color = _red);
    _text(canvas, format(ask), Offset(w + 6, y(ask) - 1));
    final top = (y(bid) - 7).clamp(0.0, math.max(0.0, h - 33)).toDouble();
    canvas.drawRect(Rect.fromLTWH(w + 2, top, 61, 33), Paint()..color = _teal);
    _text(canvas, format(bid), Offset(w + 6, top + 8));
    _text(canvas, countdown, Offset(w + 6, top + 24));

    final cx = crossX;
    if (cx != null) {
      final i = ((cx - 6) / step).round().clamp(0, shown.length - 1);
      _dashed(canvas, Offset(x(i), 0), Offset(x(i), h), _white);
      final t = DateTime.fromMillisecondsSinceEpoch(
          shown[i].slot * minutes * 60000,
          isUtc: true);
      final box = Rect.fromCenter(
          center: Offset(x(i).clamp(48.0, w - 48), h + 13),
          width: 96,
          height: 18);
      canvas.drawRect(box, Paint()..color = _panel);
      _text(
          canvas,
          '${t.day} ${_months[t.month - 1]} '
          '${'${t.hour}'.padLeft(2, '0')}:${'${t.minute}'.padLeft(2, '0')}',
          box.center,
          centre: true);
    }

    for (final l in lines) {
      final ly = y(l.price);
      if (ly < 0 || ly > h) continue;
      if (l.solid) {
        final p = Paint()
          ..color = l.color
          ..strokeWidth = 1.4;
        canvas.drawLine(Offset(0, ly), Offset(w, ly), p);
        canvas.drawCircle(
            Offset(w / 2, ly), 5, Paint()..color = const Color(0xFF000000));
        canvas.drawCircle(
            Offset(w / 2, ly), 5, p..style = PaintingStyle.stroke);
      } else {
        _dashed(canvas, Offset(0, ly), Offset(w, ly), l.color);
      }
      _text(canvas, l.label, Offset(5, ly - 8), color: l.color);
      if (l.tag) {
        final box = Rect.fromLTWH(w + 2, ly - 8, 61, 16);
        canvas.drawRect(box, Paint()..color = const Color(0xFF000000));
        canvas.drawRect(
            box,
            Paint()
              ..color = l.color
              ..style = PaintingStyle.stroke);
        _text(canvas, format(l.price), Offset(w + 6, ly));
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}

/// Toolbar icons: 0 crosshair, 1 indicators, 2 clock, 3 link.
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
        line(-11.5, 3.5, -3.5, .5);
        line(2.5, -2.5, 11.5, -5.5);
        line(-8.5, 9.5, -7.8, 5);
        line(8, -6, 10.5, -9);
        canvas.drawPath(
          Path()
            ..moveTo(-6.5, -1)
            ..cubicTo(-4, -7, -1, -7, .5, -2)
            ..cubicTo(2, 4, 2, 6, 4, 6)
            ..cubicTo(6, 6, 6.5, 3, 7, 0),
          p,
        );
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
          RRect.fromRectAndCorners(const Rect.fromLTRB(-12, -8, 0, 8),
              topLeft: r, bottomLeft: r),
          p..color = _red,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(const Rect.fromLTRB(0, -8, 12, 8),
              topRight: r, bottomRight: r),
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