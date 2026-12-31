import 'package:material_ui/material_ui.dart';

/// The account's image from the admin panel, or a placeholder without one.
class BrokerBadge extends StatelessWidget {
  const BrokerBadge({super.key, required this.size, this.radius = 0, this.imageUrl});
  final double size, radius;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) => imageUrl == null
      ? _placeholder()
      : ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.network(
            imageUrl!,
            width: size,
            height: size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => _placeholder(),
          ),
        );

  Widget _placeholder() => Container(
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