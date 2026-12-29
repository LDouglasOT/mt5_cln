import 'dart:math';

class Candle {
  Candle(double p, this.time) : open = p, high = p, low = p, close = p;
  Candle.ohlc(this.time, this.open, this.high, this.low, this.close);
  final DateTime time;
  final double open;
  double high, low, close;
  void add(double p) {
    high = max(high, p);
    low = min(low, p);
    close = p;
  }
}

/// A live quote, filled in by the server.
class Quote {
  Quote(this.symbol, this.contract, this.digits);
  final String symbol;
  final double contract;
  final int digits;
  double bid = 0, ask = 0, open = 0, high = 0, low = 0;
  bool live = false, rising = true;
  DateTime? time;

  /// Recent 10 second candles, built from the live ticks.
  final candles = <Candle>[];

  double get spread => ask - bid;
  double get change => open == 0 ? 0 : (bid - open) / open * 100;
  String format(double v) => v.toStringAsFixed(digits);

  void apply(Map j) {
    final next = (j['bid'] as num).toDouble();
    if (next != bid) rising = next > bid;
    bid = next;
    ask = (j['ask'] as num).toDouble();
    open = (j['open'] as num).toDouble();
    high = (j['high'] as num).toDouble();
    low = (j['low'] as num).toDouble();
    live = j['live'] == true;
    time = DateTime.fromMillisecondsSinceEpoch((j['at'] as num).toInt());
    if (!live) return;
    final now = DateTime.now();
    if (candles.isEmpty || now.difference(candles.last.time).inSeconds >= 10) {
      candles.add(Candle(bid, now));
      if (candles.length > 50) candles.removeAt(0);
    } else {
      candles.last.add(bid);
    }
  }
}
