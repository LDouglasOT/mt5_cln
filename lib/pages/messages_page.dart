import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../components/panel.dart';
import '../models/market.dart';
import '../utils/format.dart';

const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF000000);
const _blue = Color(0xFF2D84FF);

class MessagesPage extends StatelessWidget {
  const MessagesPage(this.market,
      {super.key, this.onMenu, this.onSearch, this.onRegister, this.onSignIn});

  final Market market;
  final VoidCallback? onMenu, onSearch, onRegister, onSignIn;

  @override
  Widget build(BuildContext context) =>
      AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Theme(
          data: ThemeData.dark(),
          child: Material(
            color: _black,
            child: MediaQuery.withNoTextScaling(
              child: SafeArea(
                bottom: false,
                child: Column(children: [
                  _header(),
                  Expanded(
                    child: market.closed.isEmpty ? _empty() : _list(),
                  ),
                  _buttons(),
                ]),
              ),
            ),
          ),
        ),
      );

  Widget _header() => SizedBox(
        height: 62,
        child: Row(children: [
          IconButton(
              tooltip: 'Menu',
              padding: EdgeInsets.zero,
              onPressed: onMenu ?? () {},
              icon: const Icon(Icons.menu, color: _white, size: 27)),
          const Text('Messages',
              style: TextStyle(
                  color: _white,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'sans-serif-condensed')),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
            decoration: BoxDecoration(
                color: const Color(0xFFD2D2D2),
                borderRadius: BorderRadius.circular(2)),
            child: const Text('MQID',
                style: TextStyle(
                    color: _black,
                    fontSize: 9,
                    height: 1.2,
                    fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 22),
          IconButton(
              tooltip: 'Search',
              onPressed: onSearch ?? () {},
              icon: const Icon(Icons.search, color: _white, size: 28)),
          const SizedBox(width: 7),
        ]),
      );

  Widget _empty() => const Align(
        alignment: Alignment(0, -.2),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CustomPaint(size: Size(139, 138), painter: _Bubble()),
            SizedBox(height: 12),
            Text('No messages',
                style: TextStyle(color: Color(0xFFB0B0B0), fontSize: 15)),
          ]),
        ),
      );

  Widget _list() => ListView(padding: EdgeInsets.zero, children: [
        for (final p in market.closed)
          Panel(
            child: ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text('${p.quote.symbol} position closed'),
              subtitle:
                  Text('Result ${signed(p.profit)}\n${stamp(p.closedAt!)}'),
            ),
          ),

      ]);

  Widget _buttons() {
    Widget button(
            String text, Color fill, Color label, VoidCallback? onPressed) =>
        SizedBox(
          height: 50,
          child: FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: fill,
                foregroundColor: label,
                padding: EdgeInsets.zero,
                shape: const StadiumBorder()),
            onPressed: onPressed ?? () {},
            child: Text(text,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 9, 24),
      child: Row(children: [
        Expanded(child: button('REGISTER', _blue, _white, onRegister)),
        const SizedBox(width: 12),
        SizedBox(
            width: 102,
            child:
                button('SIGN IN', const Color(0xFF2A2F38), _blue, onSignIn)),
      ]),
    );
  }
}

class _Bubble extends CustomPainter {
  const _Bubble();

  @override
  void paint(Canvas canvas, Size size) {
    final grey = Paint()..color = const Color(0xFF3A3F47);
    canvas.drawOval(const Rect.fromLTWH(0, 0, 139, 127), grey);
    canvas.drawPath(
        Path()
          ..moveTo(17, 101)
          ..quadraticBezierTo(17, 128, 1, 138)
          ..quadraticBezierTo(32, 140, 50, 121)
          ..close(),
        grey);
    for (final x in [36.0, 70.0, 103.0]) {
      canvas.drawCircle(Offset(x, 65), 11, Paint()..color = _black);
    }
  }

  @override
  bool shouldRepaint(_Bubble old) => false;
}