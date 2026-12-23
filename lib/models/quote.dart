import 'dart:math';

class Candle {
  Candle(double p, this.time) : open = p, high = p, low = p, close = p;
  final DateTime time;
  final double open;
  double high, low, close;
  void add(double p) {
    high = max(high, p);
    low = min(low, p);
    close = p;
  }
}

class Quote {
  Quote(this.symbol, this.bid, this.spread, this.contract, this.digits)
      : open = bid,
        high = bid,
        low = bid {
    final r = Random(symbol.hashCode);
    var p = bid;
    for (var i = 0; i < 50; i++) {
      final start = p + (r.nextDouble() - .5) * bid * .002;
      candles.insert(0, Candle(start, DateTime.now().subtract(Duration(seconds: 10 * (i + 1))))
        ..add(p));
      p = start;
    }
  }
  final String symbol;
  final double spread, contract, open;
  final int digits;
  double bid, high, low;
  final candles = <Candle>[];
  double get ask => bid + spread;
  double get change => (bid - open) / open * 100;
  String format(double v) => v.toStringAsFixed(digits);
  void move(double p) {
    bid = p;
    high = max(high, p);
    low = min(low, p);
    candles.last.add(p);
  }
}
