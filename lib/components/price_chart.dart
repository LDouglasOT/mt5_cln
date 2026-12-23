import 'package:material_ui/material_ui.dart';
import 'package:ohlcv_chart/ohlcv_chart.dart';
import '../models/position.dart';
import '../models/quote.dart';
import '../utils/theme.dart';

class PriceChart extends StatelessWidget {
  const PriceChart(this.quote, this.positions, {super.key});
  final Quote quote;
  final List<Position> positions;

  @override
  Widget build(BuildContext context) {
    final candles = [
      for (final c in quote.candles)
        KLineEntity.fromCustom(
            open: c.open,
            high: c.high,
            low: c.low,
            close: c.close,
            vol: 0, // the simulated feed has no volume
            dateTime: c.time),
    ];
    return KChartWidget(
      candles,
      ChartColors(),
      key: ValueKey(quote.symbol),
      timeFrame: const Duration(seconds: 10),
      fixedLength: quote.digits,
      volHidden: true,
      indicators: [MaIndicator(period: 20)],
      horizontalLines: [
        for (final p in positions)
          HorizontalLine(
              price: p.entry,
              title: p.buy ? 'Buy' : 'Sell',
              color: gold,
              thickness: 1,
              isDashed: true,
              showLabel: true),
      ],
    );
  }
}
