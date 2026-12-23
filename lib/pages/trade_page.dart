import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/market.dart';
import '../components/position_tile.dart';

const _white = Color(0xFFFFFFFF);
const _line = Color(0xFF45474B);

/// 5000000 -> "5 000 000.00"
String _amount(num value) {
  final parts = value.toStringAsFixed(2).split('.');
  final whole = parts[0]
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ' ');
  return '$whole.${parts[1]}';
}

class TradePage extends StatefulWidget {
  const TradePage(this.market, {super.key, this.onNewOrder, this.onMenu});
  final Market market;
  final VoidCallback? onNewOrder, onMenu;

  @override
  State<TradePage> createState() => _TradePageState();
}

class _TradePageState extends State<TradePage> {
  bool _newestFirst = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.market;
    final positions =
        _newestFirst ? m.open.reversed.toList() : m.open.toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: const Color(0xFF000000),
        child: MediaQuery.withNoTextScaling(
          child: SafeArea(
            bottom: false,
            child: Column(children: [
              _header(),
              const SizedBox(height: 14),
              _row('Balance', m.balance),
              _row('Equity', m.equity),
              if (m.margin > 0) _row('Margin', m.margin),
              _row('Free margin', m.equity - m.margin),
              if (m.margin > 0)
                _row('Margin level (%)', m.equity / m.margin * 100),
              const SizedBox(height: 10),
              const Divider(height: 1, thickness: 1, color: _line),
              Expanded(
                child: Theme(
                  data: ThemeData.dark(),
                  child: ListView(padding: EdgeInsets.zero, children: [
                    for (final p in positions)
                      PositionTile(p, onClose: () => m.close(p)),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _header() => SizedBox(
        height: 52,
        child: Row(children: [
          IconButton(
              tooltip: 'Menu',
              padding: EdgeInsets.zero,
              onPressed: widget.onMenu ?? () {},
              icon: const Icon(Icons.menu, color: _white, size: 27)),
          const Text('Trade',
              style: TextStyle(
                  color: _white,
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'sans-serif-condensed')),
          const Spacer(),
          IconButton(
              tooltip: 'Reverse order',
              onPressed: () => setState(() => _newestFirst = !_newestFirst),
              icon: Transform.flip(
                  flipX: true,
                  child: const Icon(Icons.swap_vert, color: _white, size: 30))),
          const SizedBox(width: 13),
          IconButton(
              tooltip: 'New order',
              onPressed: widget.onNewOrder,
              icon: const Icon(Icons.note_add_outlined,
                  color: _white, size: 28)),
          const SizedBox(width: 8),
        ]),
      );

  Widget _row(String label, num value) {
    const style = TextStyle(
        color: _white, fontSize: 14, height: 1.2, fontWeight: FontWeight.w700);
    return SizedBox(
      height: 29,
      child: Padding(
        padding: const EdgeInsets.only(left: 5, right: 18),
        child: Row(children: [
          Text('$label:', style: style),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: CustomPaint(size: Size.fromHeight(14), painter: _Dots()),
            ),
          ),
          Text(_amount(value), style: style),
        ]),
      ),
    );
  }
}

class _Dots extends CustomPainter {
  const _Dots();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF6E7176);
    // Right-aligned, so the leaders end level with each other.
    for (var x = size.width - 1; x > 0; x -= 8) {
      canvas.drawCircle(Offset(x, size.height - 3), 1, paint);
    }
  }

  @override
  bool shouldRepaint(_Dots old) => false;
}