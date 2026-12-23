import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'position.dart';
import 'quote.dart';

class Market extends ChangeNotifier {
  Market() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    selected = quotes.first;
  }
  static const deposit = 10000.0;
  final quotes = [
    Quote('BTCJPY', 7258788, 3814, 0.0062, 0),
    Quote('BTCUSD', 44920.09, 6.4, 1, 2),
    Quote('ETHUSD', 1476.84, 1, 1, 2),
    Quote('XAUUSD', 3618.86, .2, 100, 2),
    Quote('EURUSD', 1.06954, .00012, 100000, 5),
    Quote('GBPCAD', 1.83524, .00009, 70000, 5),
    Quote('USDCAD', 1.43718, .00005, 70000, 5),
    Quote('USDJPY', 161.597, .062, 620, 3),
  ];
  final open = <Position>[], closed = <Position>[];
  late Quote selected;
  double lots = .01, balance = deposit;
  final _random = Random();
  late final Timer _timer;
  int _ticks = 0;

  double get floating => open.fold(0, (s, p) => s + p.profit);
  double get equity => balance + floating;
  double get margin =>
      open.fold(0, (s, p) => s + p.entry * p.lots * p.quote.contract / 500);

  void _tick() {
    _ticks++;
    for (final q in quotes) {
      q.move(q.bid * (1 + (_random.nextDouble() - .5) * .0005));
      if (_ticks % 10 == 0) {
        q.candles.add(Candle(q.bid, DateTime.now()));
        q.candles.removeAt(0);
      }
    }
    notifyListeners();
  }

  void select(Quote q) {
    selected = q;
    notifyListeners();
  }

  void changeLots(double by) {
    lots = max(.01, lots + by);
    notifyListeners();
  }

  void trade(bool buy) {
    open.insert(0, Position(selected, buy, lots));
    notifyListeners();
  }

  void close(Position p) {
    p.exit = p.current;
    p.closedAt = DateTime.now();
    balance += p.profit;
    open.remove(p);
    closed.insert(0, p);
    notifyListeners();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
