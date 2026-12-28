import 'dart:io';
import 'package:treninoo/view/style/app_colors.dart';

import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:treninoo/view/components/buttons/action_button.dart';
import 'package:treninoo/view/style/colors/primary.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

typedef Biometric = ({String name, IconData? icon});

/// How the phone unlocks the saved login, for labels ("Salva con <name>")
/// and the matching icon (none for Face ID).
/// Computed once; reading the type needs no prompt.
final Future<Biometric> biometric = _biometric();

Future<Biometric> _biometric() async {
  // ponytail: Android reports "strong/weak" rather than face or fingerprint on
  // most phones, so it always reads "impronta".
  if (!Platform.isIOS) return (name: 'impronta', icon: Icons.fingerprint);
  try {
    final types = await LocalAuthentication().getAvailableBiometrics();
    if (types.contains(BiometricType.face)) {
      return (name: 'Face ID', icon: null);
    }
    if (types.contains(BiometricType.fingerprint)) {
      return (name: 'Touch ID', icon: Icons.fingerprint);
    }
    // No biometrics enrolled: the Keychain falls back to the passcode.
    return (name: 'il codice', icon: Icons.pin_outlined);
  } catch (_) {
    return (name: 'Face ID', icon: null);
  }
}

/// Asked after a successful Trenitalia login in the buy-ticket webview, while
/// no login is saved (one account at most), or with [update] when the saved
/// account logged in with a password other than the saved one.
/// True to save; false when closed with × or by tapping outside.
class SaveLoginSheet {
  static Future<bool> show(BuildContext context, {bool update = false}) async {
    final bio = await biometric;
    if (!context.mounted) return false;
    return await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
          ),
          builder: (context) => SafeArea(
            child: Stack(
              children: [
                Padding(
                  // Less at the bottom: the home indicator's inset adds to it.
                  padding: const EdgeInsets.fromLTRB(
                    kPadding * 2,
                    kPadding * 2,
                    kPadding * 2,
                    kPadding,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        // Title and message clear of the close button.
                        padding: const EdgeInsets.only(right: 48),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              update
                                  ? 'Aggiornare la password salvata?'
                                  : 'Salvare l’accesso a Trenitalia?',
                              style: Typo.titleHeavy,
                            ),
                            SizedBox(height: 4),
                            Text(
                              update
                                  ? 'Hai effettuato l’accesso con una password '
                                      'diversa da quella salvata in Treninoo.'
                                  : 'La prossima volta entri senza riscrivere '
                                      'la password.',
                              style: Typo.subheaderLight
                                  .copyWith(color: context.colors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: kPadding * 1.5),
                      SheetButton(
                        icon: bio.icon,
                        title:
                            '${update ? 'Aggiorna' : 'Salva'} con ${bio.name}',
                        onPressed: () => Navigator.pop(context, true),
                      ),
                      SizedBox(height: kPadding),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              Icons.lock_outline,
                              size: 14,
                              color: context.colors.textMuted,
                            ),
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Le credenziali restano solo su questo telefono',
                              style: Typo.captionLight
                                  .copyWith(color: context.colors.textMuted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // 34pt circle inside a 48pt tap target.
                Positioned(
                  top: kPadding,
                  right: kPadding,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context, false),
                    tooltip: 'Chiudi',
                    icon: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: context.colors.chip,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: context.colors.textSubtle,
                      ),
                    ),
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints.tightFor(width: 48, height: 48),
                  ),
                ),
              ],
            ),
          ),
        ) ??
        false;
  }
}

/// Floating bar after the save sheet is closed without saving: the way to
/// stop being asked. Calls [onNever] when tapped.
void showLoginNotSavedBar(
  BuildContext context, {
  required VoidCallback onNever,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        // The button is in the content, not a SnackBarAction (whose long
        // label wraps to its own row), so screen reader users get more time
        // by hand.
        duration: Duration(
          seconds: MediaQuery.of(context).accessibleNavigation ? 10 : 4,
        ),
        // Dark like TreninooToast: a white bar vanishes on lefrecce's white page.
        backgroundColor: const Color(0xFF1F1F1F),
        elevation: 6,
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadius),
        ),
        content: Row(
          children: [
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.white12,
                child: Icon(Icons.key_rounded, size: 18, color: Colors.white),
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Accesso non salvato',
                style: Typo.bodyHeavy.copyWith(color: Colors.white),
                maxLines: 2,
              ),
            ),
            SizedBox(width: 8),
            TextButton(
              onPressed: () {
                messenger.hideCurrentSnackBar();
                onNever();
              },
              style: TextButton.styleFrom(
                // On white in both modes, so not context.colors.
                foregroundColor: Primary.dark,
                backgroundColor: Colors.white,
                textStyle: Typo.bodyHeavy,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(kRadius),
                ),
              ),
              child: Text('Non chiedere più'),
            ),
          ],
        ),
      ),
    );
}

/// Icon, title and message, then the actions: the shape of the account
/// sheets below.
Future<T?> _showIconSheet<T>(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required List<Widget> Function(BuildContext context) actions,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(kPadding * 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: context.colors.brandTint,
                  child: Icon(icon, color: context.colors.brandText),
                ),
              ),
              SizedBox(height: kPadding),
              Text(
                title,
                style: Typo.titleHeavy,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 4),
              Text(
                message,
                style: Typo.subheaderLight
                    .copyWith(color: context.colors.textMuted),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: kPadding * 2),
              ...actions(context),
            ],
          ),
        ),
      ),
    );

/// Confirms removing the saved login from Settings. True to remove.
class RemoveLoginSheet {
  static Future<bool> show(BuildContext context) async =>
      await _showIconSheet<bool>(
        context,
        icon: Icons.person_remove_outlined,
        title: 'Rimuovere l’account salvato?',
        message: 'Username e password verranno cancellati da questo '
            '${Platform.isIOS ? 'iPhone' : 'telefono'} e uscirai da '
            'Trenitalia nell’app.',
        actions: (context) => [
          ActionButton(
            title: 'Rimuovi account',
            onPressed: () => Navigator.pop(context, true),
          ),
          SizedBox(height: kPadding),
          ActionButton(
            title: 'Annulla',
            backgroundColor: context.colors.brandTint,
            color: context.colors.brandTextStrong,
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ) ??
      false;
}

/// Tells the user something about the saved login didn't work.
class LoginProblemSheet {
  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
  }) =>
      _showIconSheet<void>(
        context,
        icon: Icons.error_outline,
        title: title,
        message: message,
        actions: (context) => [
          ActionButton(
            title: 'Ok',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );
}

/// Offered once per purchase when lefrecce's LOGIN button shows and a login
/// is saved. True to log in (biometrics are asked after), false otherwise.
class QuickLoginSheet {
  static Future<bool> show(
    BuildContext context, {
    required String username,
    required Biometric biometric,
  }) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
        ),
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              kPadding * 1.5,
              kPadding * 1.5,
              kPadding * 1.5,
              kPadding,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Accedere a Trenitalia?',
                    style: Typo.headlineHeavy,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Hai un account salvato in Treninoo. Accedi per avere il '
                  'biglietto nella tua Area Riservata.',
                  style: Typo.subheaderLight
                      .copyWith(color: context.colors.textMuted),
                ),
                SizedBox(height: kPadding * 1.5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: kPadding,
                    vertical: kPadding * 1.25,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(kRadius),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Row(
                    children: [
                      const LoginAvatar(),
                      SizedBox(width: kPadding),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              username,
                              overflow: TextOverflow.ellipsis,
                              style: Typo.subheaderHeavy,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Salvato su questo dispositivo',
                              style: Typo.bodyLight
                                  .copyWith(color: context.colors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: kPadding * 1.5),
                SheetButton(
                  icon: biometric.icon,
                  title: 'Accedi con ${biometric.name}',
                  onPressed: () => Navigator.pop(context, true),
                ),
                SizedBox(height: kPadding),
                SheetButton(
                  title: 'Usa un altro account',
                  backgroundColor: context.colors.brandTint,
                  color: context.colors.brandTextStrong,
                  onPressed: () => Navigator.pop(context, false),
                ),
              ],
            ),
          ),
        ),
      ) ??
      false;
}

/// Full-width bold button of the quick-login sheet, with an optional icon.
class SheetButton extends StatelessWidget {
  const SheetButton({
    required this.title,
    required this.onPressed,
    this.icon,
    this.backgroundColor,
    this.color,
  });

  final String title;
  final VoidCallback onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: color ?? Colors.white,
          backgroundColor: backgroundColor ?? kPrimaryColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadius),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 22),
              SizedBox(width: 10),
            ],
            Text(title, style: Typo.subheaderHeavy.copyWith(fontSize: 17)),
          ],
        ),
      ),
    );
  }
}

class LoginAvatar extends StatelessWidget {
  const LoginAvatar({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 19,
        backgroundColor: context.colors.brandTintSoft,
        child: Icon(Icons.person_rounded, color: context.colors.brandText),
      ),
    );
  }
}
