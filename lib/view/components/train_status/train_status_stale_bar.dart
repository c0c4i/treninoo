import 'package:flutter/material.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

/// Floats over the stops when the status can't be refreshed: what is on screen
/// is the last one received, at [updatedAt].
class TrainStatusStaleBar extends StatelessWidget {
  const TrainStatusStaleBar({
    super.key,
    required this.offline,
    required this.updatedAt,
    required this.retrying,
    required this.onRetry,
  });

  final bool offline;
  final TimeOfDay updatedAt;
  final bool retrying;
  final VoidCallback onRetry;

  // Readable on the dark bar.
  static const _action = Color(0xFFFF6674);

  /// Space the list needs below its last stop to clear the bar.
  static double spaceOf(BuildContext context) =>
      kPadding * 4 + MediaQuery.textScalerOf(context).scale(40);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        elevation: 6,
        color: const Color(0xFF1F1F1F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadius),
          side: AppTheme.isDarkMode(context)
              ? BorderSide(color: context.colors.divider)
              : BorderSide.none,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
          child: Row(
            children: [
              Icon(
                offline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded,
                color: Colors.white70,
                size: 22,
              ),
              SizedBox(width: kPadding),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      offline
                          ? "Connessione assente"
                          : "Aggiornamento non riuscito",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Typo.subheaderHeavy.copyWith(color: Colors.white),
                    ),
                    Text(
                      "Dati delle ${updatedAt.format(context)}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Typo.bodyLight.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: retrying ? null : onRetry,
                style: TextButton.styleFrom(foregroundColor: _action),
                child: retrying
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: _action,
                          semanticsLabel: "Aggiornamento in corso",
                        ),
                      )
                    : Text("Riprova", style: Typo.subheaderHeavy),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
