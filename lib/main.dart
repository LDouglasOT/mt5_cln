import 'package:material_ui/material_ui.dart';
import 'components/demo_banner.dart';
import 'pages/home_page.dart';
import 'utils/theme.dart';

void main() => runApp(MaterialApp(
    title: 'PipDeck',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: const HomePage()));
