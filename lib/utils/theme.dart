import 'package:material_ui/material_ui.dart';

const ink = Color(0xFF14213D), panel = Color(0xFF1F2F52), mist = Color(0xFF9AAACB);
const up = Color(0xFF3DDC97), down = Color(0xFFFF7A70), gold = Color(0xFFFFC857);
Color tone(num v) => v >= 0 ? up : down;

final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
      seedColor: gold, brightness: Brightness.dark, surface: ink),
  scaffoldBackgroundColor: ink,
);
