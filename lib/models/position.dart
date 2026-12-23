import 'quote.dart';

class Position {
  Position(this.quote, this.buy, this.lots) : entry = buy ? quote.ask : quote.bid;
  final Quote quote;
  final bool buy;
  final double lots, entry;
  double? exit;
  DateTime? closedAt;
  double get current => exit ?? (buy ? quote.bid : quote.ask);
  double get profit => (current - entry) * (buy ? 1 : -1) * lots * quote.contract;
}
