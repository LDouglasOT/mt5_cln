import 'package:material_ui/material_ui.dart';
import '../utils/theme.dart';
import 'panel.dart';

class Summary extends StatelessWidget {
  const Summary(this.values, {super.key});
  final Map<String, String> values;
  @override
  Widget build(BuildContext context) => Panel(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(children: [
            for (final e in values.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(e.key, style: const TextStyle(color: mist)),
                      Text(e.value),
                    ]),
              ),
          ]),
        ),
      );
}
