import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/constants/app_palette.dart';

class AppIcons {
  AppIcons._();

  static Widget svg(String name,
      {double width = 24, double height = 24, Color? color}) {
    return SvgPicture.asset(
      'assets/images/$name.svg',
      width: width,
      height: height,
      colorFilter:
          color != null ? ColorFilter.mode(color, BlendMode.srcIn) : null,
    );
  }

  static const IconData timeline = Icons.timeline;
  static const IconData playArrow = Icons.play_arrow;
  static const IconData pause = Icons.pause;
  static const IconData stop = Icons.stop;
  static const IconData speed = Icons.speed;
  static const IconData filter = Icons.filter_list;
  static const IconData textFields = Icons.text_fields;
  static const IconData sticker = Icons.emoji_emotions;
  static const IconData audio = Icons.audiotrack;
  static const IconData transition = Icons.swap_horiz;
  static const IconData crop = Icons.crop;
  static const IconData rotateRight = Icons.rotate_right;
  static const IconData flip = Icons.flip;
  static const IconData delete = Icons.delete_outline;
  static const IconData copy = Icons.copy_all;
  static const IconData download = Icons.download;
  static const IconData share = Icons.share;
  static const IconData settings = Icons.settings;
  static const IconData home = Icons.home;
  static const IconData search = Icons.search;
  static const IconData add = Icons.add;
  static const IconData remove = Icons.remove;
  static const IconData check = Icons.check_circle;
  static const IconData close = Icons.close;
  static const IconData menu = Icons.menu;
  static const IconData undo = Icons.undo;
  static const IconData redo = Icons.redo;
  static const IconData scissors = Icons.content_cut;
  static const IconData split = Icons.content_copy;
  static const IconData ruler = Icons.straighten;
  static const IconData magnet = Icons.attachment;
  static const IconData lock = Icons.lock;
  static const IconData unlock = Icons.lock_open;
  static const IconData eye = Icons.visibility;
  static const IconData eyeOff = Icons.visibility_off;
  static const IconData layers = Icons.layers;
  static const IconData wizard = Icons.auto_fix_high;
}

class AppWidgets {
  AppWidgets._();

  static Widget buildSettingsCard({
    required BuildContext context,
    required List<Widget> children,
    double borderRadius = 16,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  static Widget buildSettingsItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppPalette.textSecondary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(subtitle,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppPalette.textHint)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                color: AppPalette.textHint, size: 20),
          ],
        ),
      ),
    );
  }
}

class ResponsiveWrapper {
  ResponsiveWrapper._();

  static bool isTablet(BuildContext context) {
    return MediaQuery.of(context).size.shortestSide >= 600;
  }

  static bool isPhone(BuildContext context) {
    return MediaQuery.of(context).size.shortestSide < 600;
  }

  static double getToolbarHeight(BuildContext context) {
    return isTablet(context) ? 64 : 56;
  }
}

class CurveEaseUtils {
  static const easeOut = Curves.easeOut;
  static const easeIn = Curves.easeIn;
  static const easeInOut = Curves.easeInOut;
  static const fastOutSlowIn = Curves.fastOutSlowIn;
  static const elasticOut = Curves.elasticOut;
  static const bounceOut = Curves.bounceOut;
}
