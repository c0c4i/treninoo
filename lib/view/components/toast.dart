import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

/// Short message floating over the current page, gone after 2 seconds.
class TreninooToast {
  static void info(BuildContext context, String message) => _show(
        context,
        message: message,
        icon: Icons.info_outline,
        // Readable on the dark toast background.
        color: Colors.white70,
        bottomOffset: 64,
      );

  static void success(BuildContext context, String message) => _show(
        context,
        message: message,
        icon: Icons.check_circle_outline,
        color: kSuccessColor,
        bottomOffset: MediaQuery.of(context).size.height * 0.3,
      );

  static void error(BuildContext context, String message) => _show(
        context,
        message: message,
        icon: Icons.error_outline,
        color: kErrorColor,
        bottomOffset: MediaQuery.of(context).size.height * 0.3,
      );

  // One toast at a time: a new one replaces the one on screen.
  static OverlayEntry? _current;

  static void _show(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color color,
    required double bottomOffset,
    Duration duration = const Duration(seconds: 2),
  }) {
    // Root overlay, so the toast survives the page popping.
    final overlay = Overlay.of(context, rootOverlay: true);
    final keyboard = MediaQuery.of(context).viewInsets.bottom;
    if (keyboard > 0) bottomOffset = keyboard + 16;

    _remove(_current);
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        bottom: bottomOffset,
        left: kPadding * 2,
        right: kPadding * 2,
        // Taps go through to the page.
        child: IgnorePointer(
          child: Center(
            child: _ToastContent(text: message, icon: icon, color: color),
          ),
        ),
      ),
    );
    _current = entry;
    overlay.insert(entry);
    // Screen readers don't see overlay entries on their own.
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      TextDirection.ltr,
    );
    Future.delayed(duration, () => _remove(entry));
  }

  static void _remove(OverlayEntry? entry) {
    if (entry == null || !entry.mounted) return;
    entry.remove();
    if (_current == entry) _current = null;
  }
}

class _ToastContent extends StatelessWidget {
  const _ToastContent({
    required this.text,
    required this.icon,
    required this.color,
  });

  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 6,
      color: const Color(0xFF1F1F1F),
      borderRadius: BorderRadius.circular(kRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                text,
                style: Typo.subheaderHeavy.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
