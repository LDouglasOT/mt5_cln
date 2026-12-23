import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

const _blue = Color(0xFF2D84FF);
const _iconGrey = Color(0xFFD2D2D2);
const _pill = Color(0xFF2A2C33);
const _pillText = Color(0xFFA2A4AB);

class TradeBottomBar extends StatelessWidget {
  const TradeBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.tradeValue,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Shown in the pill under the Trade icon, e.g. "5.00M".
  final String tradeValue;

  static const _labels = ['Quotes', 'Charts', 'Trade', 'History', 'Messages'];

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF000000),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Row(
                children: [for (var i = 0; i < 5; i++) Expanded(child: _item(i))],
              ),
            ),
          ),
        ),
      );

  Widget _item(int i) => Semantics(
        button: true,
        selected: i == selectedIndex,
        label: _labels[i],
        child: InkResponse(
          onTap: () => onSelected(i),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 44,
                child: CustomPaint(
                  painter: _NavIcon(i, i == selectedIndex ? _blue : _iconGrey),
                ),
              ),
              Positioned(
                top: 40,
                left: 0,
                right: 0,
                height: 20,
                child: Center(child: i == 2 ? _valuePill() : _label(_labels[i])),
              ),
            ],
          ),
        ),
      );

  Widget _label(String text) => ExcludeSemantics(
        child: Text(
          text,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: const TextStyle(
              color: Color(0xFFFFFFFF),
              fontSize: 13,
              height: 1.2,
              fontWeight: FontWeight.w600),
        ),
      );

  Widget _valuePill() => Container(
        height: 19,
        constraints: const BoxConstraints(minWidth: 62),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
            color: _pill, borderRadius: BorderRadius.circular(10)),
        child: Center(
          widthFactor: 1,
          child: Text(
            tradeValue,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
                color: _pillText,
                fontSize: 13,
                height: 1.2,
                fontWeight: FontWeight.w700),
          ),
        ),
      );
}

/// Icons traced from the reference screenshot; (0, 0) is the icon centre.
class _NavIcon extends CustomPainter {
  const _NavIcon(this.index, this.color);
  final int index;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, 22);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void line(List<double> v) {
      final path = Path()..moveTo(v[0], v[1]);
      for (var i = 2; i < v.length; i += 2) {
        path.lineTo(v[i], v[i + 1]);
      }
      canvas.drawPath(path, p);
    }

    switch (index) {
      case 0: // up and down arrows
        line([-4.4, 6, -4.4, -7.2]);
        line([-8.2, -3.3, -4.4, -7.2, -0.6, -3.3]);
        line([5.3, -5, 5.3, 7.4]);
        line([1.5, 3.6, 5.3, 7.4, 9.1, 3.6]);
      case 1: // two candlesticks
        p.strokeWidth = 1.8;
        canvas.drawRect(const Rect.fromLTRB(-7.9, -5.6, -3.1, 7), p);
        canvas.drawRect(const Rect.fromLTRB(3.1, -5.6, 8.1, 8), p);
        line([-5.5, -8, -5.5, -5.6]);
        line([-5.5, 7, -5.5, 9.6]);
        line([5.6, -10, 5.6, -5.6]);
        line([5.6, 8, 5.6, 11]);
      case 2: // connected points
        p.strokeWidth = 2.8;
        line([-7.7, 6.5, -1.8, -1.9, 2.8, 2.6, 8.7, -5.3]);
        p.style = PaintingStyle.fill;
        canvas.drawCircle(const Offset(-7.7, 6.5), 3.3, p);
        canvas.drawCircle(const Offset(-1.8, -1.9), 2.2, p);
        canvas.drawCircle(const Offset(2.8, 2.6), 2.2, p);
        canvas.drawCircle(const Offset(8.7, -5.3), 3.3, p);
      case 3: // history clock
        p.strokeWidth = 2.2;
        canvas.drawArc(
            Rect.fromCircle(center: const Offset(0.4, 0), radius: 10.4),
            215 * math.pi / 180,
            310 * math.pi / 180,
            false,
            p);
        line([-10.6, -8, -10.6, -3.6, -5.6, -3.6]);
        line([-10.6, -3.6, -8.1, -6]);
        line([0, -4.8, 0, 0.8, 4.2, 4.8]);
      default: // two chat bubbles
        p.strokeWidth = 2.4;
        final back = Path()
          ..moveTo(8.4, -5.5)
          ..lineTo(8.4, -9)
          ..quadraticBezierTo(8.4, -11.8, 5.6, -11.8)
          ..lineTo(-9.2, -11.8)
          ..quadraticBezierTo(-12, -11.8, -12, -9)
          ..lineTo(-12, 6.8)
          ..lineTo(-8.6, 3.5)
          ..lineTo(-1.6, 3.5);
        final front = Path()
          ..moveTo(1.4, -5)
          ..lineTo(10.4, -5)
          ..quadraticBezierTo(13.2, -5, 13.2, -2.2)
          ..lineTo(13.2, 11.6)
          ..lineTo(9.8, 8.4)
          ..lineTo(1.4, 8.4)
          ..quadraticBezierTo(-1.4, 8.4, -1.4, 5.6)
          ..lineTo(-1.4, -2.2)
          ..quadraticBezierTo(-1.4, -5, 1.4, -5)
          ..close();
        canvas.drawPath(back, p);
        canvas.drawPath(front, p);
    }
  }

  @override
  bool shouldRepaint(_NavIcon old) => old.color != color || old.index != index;
}