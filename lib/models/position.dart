import 'quote.dart';

/// An open position, pending order or closed trade, as stored by the server.
class Position {
  Position(Map j, this.quote)
      : id = j['id'] as int,
        buy = j['side'] == 'buy',
        type = j['type'] as String,
        bot = j['source'] == 'bot',
        lots = (j['lots'] as num).toDouble(),
        entry = (j['open_price'] as num).toDouble(),
        sl = (j['sl'] as num?)?.toDouble(),
        tp = (j['tp'] as num?)?.toDouble(),
        exit = (j['close_price'] as num?)?.toDouble(),
        _current = (j['current'] as num?)?.toDouble(),
        _profit = (j['profit'] as num?)?.toDouble(),
        openedAt = DateTime.fromMillisecondsSinceEpoch(j['opened_at'] as int),
        closedAt = j['closed_at'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(j['closed_at'] as int);

  final Quote quote;
  final int id;
  final bool buy, bot;
  final String type;
  final double lots, entry;
  final double? sl, tp, exit, _current, _profit;
  final DateTime openedAt;
  final DateTime? closedAt;

  /// The server's price and profit win; live quotes are only a fallback.
  double get current =>
      exit ??
      _current ??
      (quote.bid == 0 ? entry : (buy ? quote.bid : quote.ask));
  double get profit =>
      _profit ??
      (current - entry) * (buy ? 1 : -1) * lots * quote.contract;
}