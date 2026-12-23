import 'package:material_ui/material_ui.dart';
import '../utils/theme.dart';

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: Material(
            color: panel, borderRadius: BorderRadius.circular(14), child: child),
      );
}
