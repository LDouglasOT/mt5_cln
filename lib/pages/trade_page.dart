import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/market.dart';

const _white = Color(0xFFFFFFFF);
const _blue = Color(0xFF4A90F0);
const _red = Color(0xFFF25A57);
const _grey = Color(0xFF9A9DA3);
const _line = Color(0xFF3A3D42);
const _condensed = 'sans-serif-condensed';

/// All sizes are in screenshot pixels; the page is scaled to fit the phone.
const _width = 746.0;

// Money and prices are whole cents. Starting values are from the screenshot.
const _balance = 24590612;
const _startFloating = -10443;
const _margin = 4.48;
const _startPrice = 4686646;
const _startProfit = 2015;

/// Open prices of the buy 0.01 positions, oldest first as listed.
const _opens = [
  4485075,
  4485075,
  4485075,
  4485075,
  4485075,
  4485075,
  4485075,
  4485065,
  4485065,
  4485065,
  4485065,
  4485065,
  4485065,
];

/// 500000000 cents -> "5 000 000.00"
String _amount(int cents) {
  final parts = (cents / 100).toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'(?<=\d)(?=(\d{3})+$)'),
    (_) => ' ',
  );
  return '$whole.${parts[1]}';
}

TextStyle _style(
  double size, [
  Color color = _white,
  FontWeight weight = FontWeight.w700,
]) => TextStyle(
  fontFamily: _condensed,
  fontSize: size,
  color: color,
  fontWeight: weight,
  height: 1.15,
  fontFeatures: const [FontFeature.tabularFigures()],
);

class TradePage extends StatefulWidget {
  const TradePage(
    this.market, {
    super.key,
    this.onNewOrder,
    this.onMenu,
    this.onDeposit,
    this.onWithdraw,
  });

  // Kept so existing callers don't break. Positions here are simulated.
  final Market market;
  final VoidCallback? onNewOrder, onMenu, onDeposit, onWithdraw;

  @override
  State<TradePage> createState() => _TradePageState();
}

class _TradePageState extends State<TradePage> {
  // Static, so the price survives switching tabs.
  static int _price = _startPrice;
  final _random = math.Random();
  late final Timer _timer;
  bool _newestFirst = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      setState(() => _price += _random.nextInt(601) - 300);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  // 0.01 lot: one cent of profit for every 100 cents the price moves.
  int get _move => ((_price - _startPrice) / 100).round();
  int get _floating => _startFloating + _move * _opens.length;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: const Color(0xFF000000),
        child: MediaQuery.withNoTextScaling(
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (_, box) => FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  width: _width,
                  height: box.maxHeight * _width / box.maxWidth,
                  child: _page(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page() {
    final opens = _newestFirst ? _opens.reversed.toList() : _opens;
    final equity = _balance + _floating;

    return Column(
      children: [
        _header(),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(25, 7, 26, 17),
                child: Column(
                  children: [
                    _summary('Balance:', _amount(_balance)),
                    _summary('Equity:', _amount(equity)),
                    _summary('Margin:', _margin.toStringAsFixed(2)),
                    _summary(
                      'Free margin:',
                      _amount(equity - (_margin * 100).round()),
                    ),
                    _summary(
                      'Margin Level (%):',
                      _amount((equity / _margin * 100).round()),
                    ),
                  ],
                ),
              ),
              _positionsBar(),
              for (final open in opens) _position(open),
            ],
          ),
        ),
      ],
    );
  }

  Widget _header() => SizedBox(
    height: 60,
    child: Row(
      children: [
        Text('Trade', style: _style(24, _white, FontWeight.w500)),
        const SizedBox(width: 10),
        Text(
          '${_amount(_floating)} USD',
          style: _style(20, _floating < 0 ? _red : _blue),
        ),
        const Spacer(),
        _tool(
          const Icon(Icons.credit_card, color: _white, size: 50),
          'Wallet',
          _showWallet,
        ),
        _tool(
          Transform.flip(
            flipX: true,
            child: const Icon(Icons.swap_vert, color: _white, size: 52),
          ),
          'Reverse order',
          () => setState(() => _newestFirst = !_newestFirst),
        ),
        _tool(
          const Icon(Icons.note_add_outlined, color: _white, size: 48),
          'New order',
          widget.onNewOrder,
        ),
      ],
    ),
  );

  Widget _tool(Widget icon, String tip, VoidCallback? onTap) => SizedBox(
    width: 72,
    child: Tooltip(
      message: tip,
      child: InkResponse(
        onTap: onTap ?? () {},
        child: Center(child: icon),
      ),
    ),
  );

  void _showWallet() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true, // covers the bottom navigation bar too
      backgroundColor: const Color(0xFF2B2C2F),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30 * MediaQuery.sizeOf(context).width / _width),
        ),
      ),
      builder: (sheet) {
        // Same screenshot-pixel scale as the page.
        final k = MediaQuery.sizeOf(sheet).width / _width;
        final text = TextStyle(color: _white, fontWeight: FontWeight.w700);

        Widget option(bool up, String label, VoidCallback? action) => InkWell(
          onTap: () {
            Navigator.pop(sheet);
            action?.call();
          },
          child: SizedBox(
            height: 101 * k,
            child: Row(
              children: [
                SizedBox(width: 33 * k),
                CustomPaint(
                  size: Size(50 * k, 50 * k),
                  painter: _TransferIcon(up: up),
                ),
                SizedBox(width: 26 * k),
                Text(label, style: text.copyWith(fontSize: 24 * k)),
              ],
            ),
          ),
        );

        return MediaQuery.withNoTextScaling(
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 7 * k),
                Container(
                  width: 74 * k,
                  height: 8 * k,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6A6C70),
                    borderRadius: BorderRadius.circular(4 * k),
                  ),
                ),
                SizedBox(
                  height: 91 * k,
                  child: Row(
                    children: [
                      SizedBox(width: 36 * k),
                      Text('Balance', style: text.copyWith(fontSize: 28 * k)),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(sheet),
                        icon: Icon(Icons.close, color: _grey, size: 46 * k),
                      ),
                      SizedBox(width: 34 * k),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 36 * k,
                  endIndent: 36 * k,
                  color: const Color(0xFF55575B),
                ),
                SizedBox(height: 9 * k),
                option(false, 'Deposit', widget.onDeposit),
                option(true, 'Withdrawal', widget.onWithdraw),
                SizedBox(height: 22 * k),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _summary(String label, String value) => SizedBox(
    height: 38,
    child: Row(
      children: [
        Text(label, style: _style(23)),
        const Expanded(
          child: CustomPaint(size: Size(0, 4), painter: _Dots()),
        ),
        Text(value, style: _style(23)),
      ],
    ),
  );

  Widget _positionsBar() => Container(
    height: 51,
    padding: const EdgeInsets.only(left: 26, right: 26),
    decoration: const BoxDecoration(
      color: Color(0xFF2A2C2F),
      border: Border.symmetric(
        horizontal: BorderSide(color: _line, width: 1.5),
      ),
    ),
    child: Row(
      children: [
        Text('Positions', style: _style(23, _grey)),
        const Spacer(),
        const Icon(Icons.more_horiz, color: _grey, size: 38),
      ],
    ),
  );

  Widget _position(int open) {
    final profit = _startProfit + _move;
    return Container(
      height: 69.1,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _line, width: 1.5)),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 20,
            top: 9,
            child: Text.rich(
              TextSpan(
                style: _style(24),
                children: [
                  const TextSpan(text: 'BTCUSDm, '),
                  TextSpan(
                    text: 'buy 0.01',
                    style: const TextStyle(
                      color: _blue,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 20,
            top: 35,
            child: Text(
              '${_amount(open)} → ${_amount(_price)}',
              style: _style(23, _grey),
            ),
          ),
          Positioned(
            right: 20,
            top: 21,
            child: Text(
              _amount(profit),
              style: _style(25, profit < 0 ? _red : _blue),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dotted leader between a summary label and its value.
class _Dots extends CustomPainter {
  const _Dots();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF5C5F64);
    for (var x = size.width - 14; x > 30; x -= 15.5) {
      canvas.drawCircle(Offset(x, size.height / 2 + 2), 1.8, p);
    }
  }

  @override
  bool shouldRepaint(_Dots old) => false;
}

/// A straight arrow over a flat line: down for deposit, up for withdrawal.
class _TransferIcon extends CustomPainter {
  const _TransferIcon({required this.up});
  final bool up;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 50);
    final p = Paint()
      ..color = _grey
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    final tip = up ? 8.0 : 32.0;
    final wing = up ? 18.0 : 22.0;
    canvas.drawLine(const Offset(25, 8), const Offset(25, 32), p);
    canvas.drawPath(
      Path()
        ..moveTo(15, wing)
        ..lineTo(25, tip)
        ..lineTo(35, wing),
      p,
    );
    canvas.drawLine(const Offset(10, 42), const Offset(40, 42), p);
  }

  @override
  bool shouldRepaint(_TransferIcon old) => old.up != up;
}
