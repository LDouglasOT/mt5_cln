import 'package:material_ui/material_ui.dart';
import '../models/position.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import 'panel.dart';

class PositionTile extends StatelessWidget {
  const PositionTile(this.position, {super.key, this.onClose});
  final Position position;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) {
    final p = position, q = p.quote;
    return Panel(
      child: ListTile(
        title: Text('${q.symbol}  ${p.buy ? 'Buy' : 'Sell'} ${money(p.lots)}'),
        subtitle: Text(
            '${q.format(p.entry)} to ${q.format(p.current)}'
            '${p.closedAt == null ? '' : '\n${stamp(p.closedAt!)}'}',
            style: const TextStyle(color: mist)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(signed(p.profit),
              style: TextStyle(color: tone(p.profit), fontSize: 16)),
          if (onClose != null)
            IconButton(
                tooltip: 'Close position',
                onPressed: onClose,
                icon: const Icon(Icons.close)),
        ]),
      ),
    );
  }
}
