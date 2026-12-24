import 'package:material_ui/material_ui.dart';

const indicatorNames = [
  'Moving Average',
  'Exponential Moving Average',
  'Bollinger Bands',
];

/// Shared with the chart, so selections survive page changes.
final chartIndicators = <String>{};
bool indicatorsHidden = false;

class IndicatorsPage extends StatefulWidget {
  const IndicatorsPage({super.key, required this.symbol, required this.frame});
  final String symbol, frame;

  @override
  State<IndicatorsPage> createState() => _IndicatorsPageState();
}

class _IndicatorsPageState extends State<IndicatorsPage> {
  static const _blue = Color(0xFF1E7BFF);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF000000),
    appBar: AppBar(
      backgroundColor: const Color(0xFF000000),
      foregroundColor: const Color(0xFFFFFFFF),
      titleSpacing: 0,
      title: Text(
        'Indicators on ${widget.symbol}, ${widget.frame}',
        style: const TextStyle(fontSize: 17),
      ),
      actions: [
        IconButton(
          tooltip: indicatorsHidden ? 'Show indicators' : 'Hide indicators',
          onPressed: () => setState(() => indicatorsHidden = !indicatorsHidden),
          icon: Icon(
            indicatorsHidden ? Icons.visibility : Icons.visibility_off_outlined,
          ),
        ),
        IconButton(
          tooltip: 'Remove all',
          onPressed: () => setState(chartIndicators.clear),
          icon: const Icon(Icons.delete),
        ),
      ],
    ),
    body: ListView(
      children: [
        ListTile(
          title: const Text(
            'MAIN CHART',
            style: TextStyle(color: _blue, fontWeight: FontWeight.w700),
          ),
          trailing: PopupMenuButton<String>(
            tooltip: 'Add indicator',
            icon: const Icon(Icons.add_chart, color: _blue, size: 28),
            onSelected: (v) => setState(() {
              chartIndicators.add(v);
              indicatorsHidden = false;
            }),
            itemBuilder: (_) => [
              for (final n in indicatorNames)
                PopupMenuItem(value: n, child: Text(n)),
            ],
          ),
        ),
        for (final n in chartIndicators)
          ListTile(
            title: Text(n, style: const TextStyle(color: Color(0xFFFFFFFF))),
            trailing: IconButton(
              tooltip: 'Remove',
              onPressed: () => setState(() => chartIndicators.remove(n)),
              icon: const Icon(Icons.close, color: Color(0xFF8A8D91)),
            ),
          ),
      ],
    ),
  );
}