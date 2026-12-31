import 'package:flutter_test/flutter_test.dart';
import 'package:mt5/models/position.dart';
import 'package:mt5/models/quote.dart';

void main() {
  test('open positions show the price and profit sent by the server', () {
    final quote = Quote('XAUUSD', 100, 3)
      ..apply({'symbol': 'XAUUSD', 'bid': 3500.0, 'ask': 3500.2, 'open': 3500.0,
        'high': 3500.0, 'low': 3500.0, 'at': 0, 'digits': 3, 'live': true});
    final p = Position({
      'id': 1, 'side': 'buy', 'type': 'Market', 'source': 'bot', 'lots': 0.05,
      'open_price': 3520.0, 'opened_at': 0, 'current': 3521.0, 'profit': 5.0,
    }, quote);
    expect(p.current, 3521.0);
    expect(p.profit, 5.0);
  });
}
