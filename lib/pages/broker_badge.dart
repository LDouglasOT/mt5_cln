import 'package:material_ui/material_ui.dart';

/// Placeholder logo. Swap in your own brand's asset here.
class BrokerBadge extends StatelessWidget {
  const BrokerBadge({super.key, required this.size, this.radius = 0});
  final double size, radius;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: const Color(0xFFFFDE00),
            borderRadius: BorderRadius.circular(radius)),
        child: Text('DEMO',
            style: TextStyle(
                color: const Color(0xFF15171B),
                fontSize: size * .24,
                fontWeight: FontWeight.w800)),
      );
}