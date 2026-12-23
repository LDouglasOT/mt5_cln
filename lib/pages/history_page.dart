import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/market.dart';
import '../components/position_tile.dart';
import '../components/summary.dart';
import '../utils/format.dart';

const _white = Color(0xFFFFFFFF);
const _blue = Color(0xFF2D84FF);
const _grey = Color(0xFF9A9DA3);
const _condensed = 'sans-serif-condensed';

class HistoryPage extends StatefulWidget {
  const HistoryPage(this.market, {super.key, this.onMenu});
  final Market market;
  final VoidCallback? onMenu;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  bool _reversed = false;

  @override
  Widget build(BuildContext context) {
    final market = widget.market;
    final closed =
        _reversed ? market.closed.reversed.toList() : market.closed.toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: ThemeData.dark(),
        child: Material(
          color: const Color(0xFF000000),
          child: MediaQuery.withNoTextScaling(
            child: SafeArea(
              bottom: false,
              child: DefaultTabController(
                length: 3,
                child: Column(children: [
                  _header(),
                  const TabBar(
                    indicatorColor: _blue,
                    indicatorWeight: 2,
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Color(0x00000000),
                    labelColor: _white,
                    unselectedLabelColor: _grey,
                    labelStyle: TextStyle(
                        fontFamily: _condensed,
                        fontSize: 14,
                        fontWeight: FontWeight.w500),
                    unselectedLabelStyle: TextStyle(
                        fontFamily: _condensed,
                        fontSize: 14,
                        fontWeight: FontWeight.w500),
                    tabs: [
                      Tab(height: 52, text: 'POSITIONS'),
                      Tab(height: 52, text: 'ORDERS'),
                      Tab(height: 52, text: 'DEALS'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(children: [
                      closed.isEmpty
                          ? const _EmptyHistory()
                          : ListView(padding: EdgeInsets.zero, children: [
                              for (final p in closed) PositionTile(p),
                            ]),
                      const _EmptyHistory(),
                      ListView(padding: EdgeInsets.zero, children: [
                        Summary({
                          'Starting deposit': money(Market.deposit),
                          'Closed profit':
                              signed(market.balance - Market.deposit),
                          'Balance': money(market.balance),
                        }),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    Widget button(Widget icon, String tip, [VoidCallback? onTap]) => SizedBox(
          width: 55,
          child: IconButton(
              tooltip: tip, onPressed: onTap ?? () {}, icon: icon),
        );

    return SizedBox(
      height: 66,
      child: Row(children: [
        IconButton(
            tooltip: 'Menu',
            padding: EdgeInsets.zero,
            onPressed: widget.onMenu ?? () {},
            icon: const Icon(Icons.menu, color: _white, size: 27)),
        const Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('History',
                  maxLines: 1,
                  style: TextStyle(
                      color: _white, fontSize: 13, fontFamily: _condensed)),
              Text('All symbols',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: _grey, fontSize: 17, fontFamily: _condensed)),
            ],
          ),
        ),
        button(const Icon(Icons.currency_exchange, color: _white, size: 25),
            'Currency'),
        button(
            Transform.flip(
                flipX: true,
                child: const Icon(Icons.swap_vert, color: _white, size: 30)),
            'Reverse order',
            () => setState(() => _reversed = !_reversed)),
        button(
            const Icon(Icons.calendar_month_outlined, color: _white, size: 29),
            'Period'),
        button(
            const CustomPaint(size: Size(24, 24), painter: _ReportIcon()),
            'Report'),
        const SizedBox(width: 3),
      ]),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) => const Align(
        alignment: Alignment(0, -.1),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CustomPaint(size: Size(139, 134), painter: _TrayIcon()),
            SizedBox(height: 29),
            Text('Empty history',
                style: TextStyle(color: Color(0xFFB8B8B8), fontSize: 15)),
          ]),
        ),
      );
}

class _TrayIcon extends CustomPainter {
  const _TrayIcon();

  @override
  void paint(Canvas canvas, Size size) {
    final body = Path()
      ..moveTo(16, 9)
      ..quadraticBezierTo(21, 0, 31, 0)
      ..lineTo(108, 0)
      ..quadraticBezierTo(118, 0, 123, 9)
      ..lineTo(137, 58)
      ..quadraticBezierTo(139, 64, 139, 70)
      ..lineTo(139, 120)
      ..quadraticBezierTo(139, 134, 125, 134)
      ..lineTo(14, 134)
      ..quadraticBezierTo(0, 134, 0, 120)
      ..lineTo(0, 70)
      ..quadraticBezierTo(0, 64, 2, 58)
      ..close();
    final opening = Path()
      ..moveTo(33, 16)
      ..quadraticBezierTo(35, 11, 41, 11)
      ..lineTo(98, 11)
      ..quadraticBezierTo(104, 11, 106, 16)
      ..lineTo(124, 65)
      ..quadraticBezierTo(126, 71, 120, 71)
      ..lineTo(94, 71)
      ..cubicTo(94, 87, 83, 100, 69.5, 100)
      ..cubicTo(56, 100, 45, 87, 45, 71)
      ..lineTo(19, 71)
      ..quadraticBezierTo(13, 71, 15, 65)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFF323232));
    canvas.drawPath(opening, Paint()..color = const Color(0xFF000000));
  }

  @override
  bool shouldRepaint(_TrayIcon old) => false;
}

/// Bars with a rising arrow.
class _ReportIcon extends CustomPainter {
  const _ReportIcon();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = _white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (final (x, top) in [(4.0, 16.0), (10.0, 13.0), (16.0, 16.0)]) {
      canvas.drawLine(Offset(x, top), Offset(x, 22), p);
    }
    canvas.drawPath(
        Path()
          ..moveTo(2, 12)
          ..lineTo(9, 5)
          ..lineTo(13, 10)
          ..lineTo(21, 3),
        p);
    canvas.drawPath(
        Path()
          ..moveTo(16, 3)
          ..lineTo(21.5, 2.5)
          ..lineTo(21, 8),
        p);
  }

  @override
  bool shouldRepaint(_ReportIcon old) => false;
}