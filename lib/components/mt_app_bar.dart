import 'package:material_ui/material_ui.dart';

const _white = Color(0xFFFFFFFF);
const _grey = Color(0xFF9A9DA3);

/// Converts screenshot pixels (423 wide) to phone size.
double mtUnit(BuildContext context) => MediaQuery.sizeOf(context).width / 423;

class MtMenuButton extends StatelessWidget {
  const MtMenuButton(this.onTap, {super.key});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final u = mtUnit(context);
    return SizedBox(
      width: 46 * u,
      height: 48 * u,
      child: Tooltip(
        message: 'Menu',
        child: InkResponse(
          onTap: onTap,
          child: Icon(Icons.menu, color: _white, size: 28 * u),
        ),
      ),
    );
  }
}

/// One right-hand button. Slots are 60 screenshot pixels apart.
class MtAction extends StatelessWidget {
  const MtAction(this.icon, this.tip, {super.key, this.onTap, this.iconSize});
  final Widget icon;
  final String tip;
  final VoidCallback? onTap;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final u = mtUnit(context);
    return SizedBox(
      width: 60 * u,
      height: 48 * u,
      child: Tooltip(
        message: tip,
        child: InkResponse(
          onTap: onTap ?? () {},
          child: Center(
            child: IconTheme(
              data: IconThemeData(color: _white, size: iconSize ?? (29 * u)),
              child: icon,
            ),
          ),
        ),
      ),
    );
  }
}

class MtAppBar extends StatelessWidget {
  const MtAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleColor = _grey,
    this.onMenu,
    this.actions = const [],
    this.titleSize,
    this.subtitleSize,
  });

  final String title;
  final String? subtitle;
  final Color subtitleColor;
  final VoidCallback? onMenu;
  final List<Widget> actions;
  final double? titleSize;
  final double? subtitleSize;

  @override
  Widget build(BuildContext context) {
    final u = mtUnit(context);
    final titleFontSize = titleSize ?? (subtitle == null ? 19 : 14) * u;
    final subtitleFontSize = subtitleSize ?? 19 * u;

    return SizedBox(
      height: 60 * u,
      child: Row(
        children: [
          MtMenuButton(onMenu),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'sans-serif-condensed',
                    fontSize: titleFontSize,
                    color: _white,
                    fontWeight: FontWeight.w500,
                    height: 1.15,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'sans-serif-condensed',
                      fontSize: subtitleFontSize,
                      color: subtitleColor,
                      fontWeight: FontWeight.w500,
                      height: 1.15,
                    ),
                  ),
              ],
            ),
          ),
          ...actions,
          SizedBox(width: 6 * u),
        ],
      ),
    );
  }
}