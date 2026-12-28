import 'package:flutter/material.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:treninoo/view/style/colors/ErrorColor.dart';
import 'package:treninoo/view/style/colors/black.dart';
import 'package:treninoo/view/style/colors/success.dart';
import 'package:treninoo/view/style/colors/warning.dart';

class DelayUtils {
  static Color textColor(int? delay, bool isDark, bool isCancelled) {
    if (isCancelled) return Colors.white;
    if (delay == null || delay <= 0) {
      return isDark ? AppColors.dark.success : Success.darker;
    }
    if (delay <= 15) return isDark ? AppColors.dark.warning : Warning.darker;
    return isDark ? AppColors.dark.error : ErrorColor.darker;
  }

  static Color color(int? delay, bool isDark, bool isCancelled) {
    if (isCancelled) return isDark ? AppColors.dark.chip : Black.normal;
    if (delay == null || delay <= 0) {
      return isDark ? AppColors.dark.accentTint : Success.lighter;
    }
    if (delay <= 15)
      return isDark ? AppColors.dark.warningTint : Warning.lighter;
    return isDark ? AppColors.dark.errorTint : ErrorColor.lighter;
  }

  static String title(int delay, bool isCancelled) {
    if (isCancelled) return 'Soppresso';
    if (delay > 0) return '+$delay min';
    if (delay < 0) return '$delay min';
    return 'In orario';
  }

  static String delay(int? delay) {
    if (delay == null) return '0';
    if (delay > 0) return '+$delay';
    if (delay < 0) return '$delay';
    return '0';
  }

  static String description(int? delay) {
    if (delay == 0) return 'In orario';
    return delay! < 0 ? 'Anticipo' : 'Ritardo';
  }
}
