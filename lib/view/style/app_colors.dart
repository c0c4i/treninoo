import 'package:flutter/material.dart';

import 'colors/accent.dart';
import 'colors/ErrorColor.dart';
import 'colors/grey.dart';
import 'colors/primary.dart';
import 'colors/success.dart';
import 'colors/warning.dart';

/// Colours that depend on light or dark mode, read with `context.colors`.
/// Light values are the app's original colours; dark values come from the
/// dark mode design. Brand fills (buttons, switches, travelled line) stay
/// [Primary.normal] in both modes, so they are not here.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.textMuted,
    required this.textSubtle,
    required this.brandTextStrong,
    required this.buttonSecondary,
    required this.onButtonSecondary,
    required this.brandText,
    required this.brandTint,
    required this.brandTintSoft,
    required this.brandTintStrong,
    required this.onBrandTintStrong,
    required this.outline,
    required this.outlineSoft,
    required this.divider,
    required this.navBarEdge,
    required this.summary,
    required this.summaryOutline,
    required this.onSummary,
    required this.onSummaryMuted,
    required this.chip,
    required this.onChip,
    required this.trainGreen,
    required this.trainBlue,
    required this.info,
    required this.infoTint,
    required this.success,
    required this.accent,
    required this.accentTint,
    required this.warning,
    required this.warningTint,
    required this.error,
    required this.errorTint,
    required this.track,
    required this.stopPending,
  });

  /// Hints, descriptions, scheduled times.
  final Color textMuted;

  /// Secondary labels that need more contrast than [textMuted].
  final Color textSubtle;

  /// Brand red as text on [brandTint].
  final Color brandTextStrong;

  /// Grey "Annulla"-style dialog buttons.
  final Color buttonSecondary;
  final Color onButtonSecondary;

  /// Train numbers, icons, active tab: brand red as text.
  final Color brandText;

  /// Back button, icon circles, selected tab.
  final Color brandTint;

  /// Saved-login avatar.
  final Color brandTintSoft;

  /// Selected theme in the theme picker.
  final Color brandTintStrong;
  final Color onBrandTintStrong;

  /// Input and picker edges.
  final Color outline;

  /// Card edges and dividers.
  final Color outlineSoft;

  /// Short vertical dividers inside cards.
  final Color divider;

  /// Line along the top of the bottom bar.
  final Color navBarEdge;

  /// Route summary at the top of the solutions.
  final Color summary;
  final Color summaryOutline;
  final Color onSummary;
  final Color onSummaryMuted;

  /// Neutral chips: provisional platform, "Non partito", waiting time.
  final Color chip;
  final Color onChip;

  /// Regional train numbers (RV, RE) and regional strikes.
  final Color trainGreen;

  /// Intercity train numbers and national strikes.
  final Color trainBlue;

  /// Confirmed platform.
  final Color info;
  final Color infoTint;

  /// Prices.
  final Color success;

  /// Expected times, train orientation.
  final Color accent;
  final Color accentTint;

  final Color warning;
  final Color warningTint;
  final Color error;
  final Color errorTint;

  /// Stop timeline: the line and dot of stops not reached yet.
  final Color track;
  final Color stopPending;

  static final light = AppColors(
    textMuted: Grey.dark,
    textSubtle: Grey.darker,
    brandTextStrong: Primary.dark,
    buttonSecondary: Grey.light,
    onButtonSecondary: Grey.darker,
    brandText: Primary.normal,
    brandTint: Primary.lightest2,
    brandTintSoft: Primary.lightest1,
    brandTintStrong: Primary.lightest2,
    onBrandTintStrong: Primary.normal,
    outline: Grey.light,
    outlineSoft: Grey.light,
    divider: Grey.normal,
    navBarEdge: Grey.normal,
    summary: Primary.normal,
    summaryOutline: Colors.transparent,
    onSummary: Colors.white,
    onSummaryMuted: Colors.white,
    chip: Grey.lighter,
    onChip: Grey.darker,
    trainGreen: const Color(0xFF3DAE2B),
    trainBlue: const Color(0xFF008AD8),
    info: Colors.blue,
    infoTint: Colors.blue.withValues(alpha: 0.1),
    success: Success.dark,
    accent: Accent.normal,
    accentTint: Accent.lightest2,
    warning: Warning.darker,
    warningTint: Warning.lighter,
    error: ErrorColor.dark,
    errorTint: ErrorColor.lightest2,
    track: Grey.normal,
    stopPending: Grey.darker,
  );

  static const dark = AppColors(
    textMuted: Color(0xFFA5ACB6),
    textSubtle: Color(0xFFC9CED6),
    brandTextStrong: Color(0xFFFF6674),
    buttonSecondary: Color(0xFF30343B),
    onButtonSecondary: Color(0xFFF3F4F6),
    brandText: Color(0xFFFF6674),
    brandTint: Color(0xFF2B171B),
    brandTintSoft: Color(0xFF2B171B),
    brandTintStrong: Color(0xFF4A1A23),
    onBrandTintStrong: Colors.white,
    outline: Color(0xFF6B727D),
    outlineSoft: Color(0xFF2E3238),
    divider: Color(0xFF454A53),
    navBarEdge: Color(0xFF2E3238),
    summary: Color(0xFF2B171B),
    summaryOutline: Color(0xFF5C2630),
    onSummary: Color(0xFFF3F4F6),
    onSummaryMuted: Color(0xFFE3C9CD),
    chip: Color(0xFF30343B),
    onChip: Color(0xFFC9CED6),
    trainGreen: Color(0xFF6BD08B),
    trainBlue: Color(0xFF7CBBFF),
    info: Color(0xFF7CBBFF),
    infoTint: Color(0xFF17293D),
    success: Color(0xFF6BD08B),
    accent: Color(0xFF6BD08B),
    accentTint: Color(0xFF17301F),
    warning: Color(0xFFF7C948),
    warningTint: Color(0xFF38301A),
    error: Color(0xFFFF7B7B),
    errorTint: Color(0xFF3A1A1E),
    track: Color(0xFF3A3F47),
    stopPending: Color(0xFFA5ACB6),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : other ?? this;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
