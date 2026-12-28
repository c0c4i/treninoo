import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:treninoo/utils/core.dart';
import 'package:treninoo/utils/trenitalia_credentials.dart';
import 'package:treninoo/view/components/appbar.dart';
import 'package:treninoo/view/components/buttons/menu/menu_button_switch.dart';
import 'package:treninoo/view/components/dialog/trenitalia_login.dart';
import 'package:treninoo/view/components/toast.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Manages the Trenitalia login saved from the buy-ticket webview.
class TrenitaliaAccountPage extends StatefulWidget {
  const TrenitaliaAccountPage({super.key});

  static Route route() => MaterialPageRoute<void>(
        builder: (_) => const TrenitaliaAccountPage(),
      );

  @override
  State<TrenitaliaAccountPage> createState() => _TrenitaliaAccountPageState();
}

class _TrenitaliaAccountPageState extends State<TrenitaliaAccountPage> {
  bool _loaded = false;
  String? _username;
  DateTime? _savedAt;
  bool _quickLogin = true;
  bool _askToSave = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final username = await TrenitaliaCredentials.savedUsername;
    final savedAt = await TrenitaliaCredentials.savedAt;
    final quickLogin = await TrenitaliaCredentials.quickLogin;
    final declined = await TrenitaliaCredentials.declined;
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _username = username;
      _savedAt = savedAt;
      _quickLogin = quickLogin;
      _askToSave = !declined;
    });
  }

  Future<void> _setQuickLogin(bool on) async {
    setState(() => _quickLogin = on);
    await TrenitaliaCredentials.setQuickLogin(on);
  }

  Future<void> _setAskToSave(bool on) async {
    setState(() => _askToSave = on);
    await (on
        ? TrenitaliaCredentials.undoDecline()
        : TrenitaliaCredentials.decline());
  }

  Future<void> _forget() async {
    final confirmed = await RemoveLoginSheet.show(context);
    if (!confirmed) return;
    // End the lefrecce session kept by the webview (both are app-wide).
    await WebViewCookieManager().clearCookies();
    await WebViewController().clearLocalStorage();
    try {
      await TrenitaliaCredentials.forget();
    } catch (e, s) {
      // Android may ask for biometrics to open the store.
      if (!TrenitaliaCredentials.isUserCancel(e)) {
        FirebaseCrashlytics.instance.setCustomKey(
          'buy_ticket_problem',
          'credentials-forget-failed',
        );
        FirebaseCrashlytics.instance.recordError(
          e,
          s,
          reason: 'BuyTicket: credentials-forget-failed',
        );
      }
      if (mounted) TreninooToast.error(context, 'Account non rimosso, riprova');
      return;
    }
    await _load();
    if (mounted) TreninooToast.success(context, 'Account Trenitalia rimosso');
  }

  @override
  Widget build(BuildContext context) {
    final username = _username;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: kPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BeautifulAppBar(title: 'Account Trenitalia'),
              if (_loaded)
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: kPadding),
                    children: [
                      _Section('ACCOUNT SALVATO'),
                      if (username == null)
                        _Card(
                          padding: const EdgeInsets.all(kPadding * 2),
                          child: Column(
                            children: [
                              ExcludeSemantics(
                                child: CircleAvatar(
                                  radius: 28,
                                  backgroundColor: context.colors.brandTint,
                                  child: Icon(
                                    Icons.key_rounded,
                                    color: context.colors.brandText,
                                  ),
                                ),
                              ),
                              SizedBox(height: kPadding),
                              Text(
                                'Nessun account salvato',
                                style: Typo.titleHeavy,
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Quando accedi a Trenitalia per acquistare un '
                                'biglietto, ti chiederemo se vuoi salvarlo.',
                                style: Typo.subheaderLight
                                    .copyWith(color: context.colors.textMuted),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      else ...[
                        _Card(
                          padding: EdgeInsets.zero,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(kPadding),
                                child: Row(
                                  children: [
                                    const LoginAvatar(),
                                    SizedBox(width: kPadding),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            username,
                                            style: Typo.subheaderHeavy,
                                          ),
                                          if (_savedAt != null)
                                            Text(
                                              'Salvato il '
                                              '${formatDateDDMMYYYY(_savedAt!)}',
                                              style: Typo.bodyLight.copyWith(
                                                color: context.colors.textMuted,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: context.colors.outlineSoft,
                              ),
                              InkWell(
                                onTap: _forget,
                                borderRadius: BorderRadius.vertical(
                                  bottom: Radius.circular(kRadius),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(kPadding),
                                  child: Text(
                                    'Rimuovi account',
                                    style: Typo.subheaderHeavy.copyWith(
                                      color: context.colors.brandText,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: kPadding),
                        MenuButtonSwitch(
                          title: 'Accesso rapido',
                          description: 'Ti proponiamo l’accesso quando '
                              'acquisti un biglietto',
                          value: _quickLogin,
                          onChanged: _setQuickLogin,
                          padding: const EdgeInsets.symmetric(
                            horizontal: kPadding * 1.25,
                            vertical: kPadding * 1.25,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(kPadding),
                          child: Row(
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 16,
                                color: context.colors.textMuted,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Username e password restano solo su '
                                  'questo telefono.',
                                  style: Typo.bodyLight.copyWith(
                                    color: context.colors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // With an account saved the sheet isn't shown, so this
                      // choice doesn't apply.
                      if (username == null) ...[
                        SizedBox(height: kPadding),
                        _Section('ACQUISTO'),
                        MenuButtonSwitch(
                          title: 'Chiedi di salvare l’accesso',
                          description:
                              'Mostra la richiesta dopo il login su Trenitalia',
                          value: _askToSave,
                          onChanged: _setAskToSave,
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPadding, 0, kPadding, 8),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: Typo.captionHeavy.copyWith(
            color: context.colors.textMuted,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    this.padding = const EdgeInsets.all(kPadding),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    // Same outline as MenuButtonSwitch.
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadius),
        side: BorderSide(color: context.colors.outlineSoft, width: 1),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
