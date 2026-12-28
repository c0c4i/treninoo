import 'dart:async';
import 'package:treninoo/view/style/app_colors.dart';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:treninoo/model/Solution.dart';
import 'package:treninoo/utils/analytics.dart';
import 'package:treninoo/utils/apple_wallet.dart';
import 'package:treninoo/utils/external_link.dart';
import 'package:treninoo/utils/ticket_pdf.dart';
import 'package:treninoo/utils/trenitalia_credentials.dart';
import 'package:treninoo/view/components/appbar.dart';
import 'package:treninoo/view/components/buttons/action_button.dart';
import 'package:treninoo/view/components/dialog/trenitalia_login.dart';
import 'package:treninoo/view/components/solutions/buy_ticket_intro.dart';
import 'package:treninoo/view/components/toast.dart';
import 'package:treninoo/view/pages/tickets_page.dart';
import 'package:treninoo/view/components/solutions/solution_section.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

// The buyUrl (searchSolutions=true) opens lefrecce's results list directly;
// this script then picks the solution. The hook is the screen-reader block
// lefrecce renders per result (solution-essential.html): a fixed Italian
// heading "Soluzione n. X ; partenza ore H:mm arrivo ore H:mm" next to the
// button that calls selectSolution. If lefrecce changes it, nothing breaks —
// the user just picks by hand.
// `fallback` (debug builds only) selects the first result when none matches
// within ~3s, so the flow can be tried with staging data on production lefrecce.
// ponytail: two solutions with identical departure/arrival times — first wins.
const _selectScript = r'''
(function (key, fallback) {
  if (window.__treninooSelecting) return;
  window.__treninooSelecting = true;
  var BUY = 'Vedi i dettagli della soluzione e acquista';
  var norm = function (s) { return s.replace(/\s+/g, ' ').trim(); };
  var buyButton = function (text) {
    var headings = document.querySelectorAll('h3');
    for (var i = 0; i < headings.length; i++) {
      if (norm(headings[i].textContent).indexOf(text) === -1) continue;
      var buttons = headings[i].parentElement.querySelectorAll('button');
      for (var j = 0; j < buttons.length; j++) {
        if (norm(buttons[j].textContent) === BUY) return buttons[j];
      }
    }
    return null;
  };
  var log = function (m) { Treninoo.postMessage('log:' + m); };
  log('select script started');
  var resultsTicks = 0, tries = 0, sawResults = false;
  var timer = setInterval(function () {
    if (++tries > 80) {
      clearInterval(timer);
      log('gave up after 40s; h3 count=' +
          document.querySelectorAll('h3').length + ', results seen=' + sawResults);
      return;
    }
    var button = buyButton(key);
    if (!button && buyButton('partenza ore')) {
      if (!sawResults) { sawResults = true; log('results rendered, no match yet'); }
      if (fallback && ++resultsTicks > 6) {
        log('no match, debug fallback picks the first result');
        button = buyButton('partenza ore');
      }
    }
    if (button) {
      clearInterval(timer);
      button.click();
      Treninoo.postMessage('selected');
    }
  }, 500);
})''';

// Login autofill. Hooks lefrecce's login dialog
// (dialog-login-content.html): <input id="username"> and <input id="password">
// inside a form, plus an #eye button that reveals the password.
//
// Security model:
// - Scripts are injected only into https://www.lefrecce.it pages (checked in
//   Dart before every injection, and again in JS via `location`, which pages
//   cannot spoof).
// - Every message carries a random per-page token that only our injected
//   script knows, so other frames or pages can't post fake logins or ask for
//   the saved one.
// - The saved login is read from secure storage only when the user taps the
//   quick-login sheet shown while lefrecce's LOGIN button is visible, after
//   biometrics / device passcode, and filled only into a visible, empty,
//   masked password field.
// - After autofill the reveal (#eye) button is hidden until the field is
//   emptied, so nobody holding the phone can read the saved password.
// - Credentials are never logged.
//
// lefrecce's LOGIN button: matched by its text, as it has no stable id.
// Defines `visible` and `loginButton` for the scripts below.
const _loginButtonJs = r'''
  var visible = function (el) { return !!el && el.getClientRects().length > 0; };
  var loginButton = function () {
    var els = document.querySelectorAll('button, a, [role=button]');
    for (var i = 0; i < els.length; i++) {
      if (els[i].textContent.trim().toLowerCase() === 'login' &&
          visible(els[i])) return els[i];
    }
    return null;
  };
''';

// The watcher reports when the LOGIN button becomes visible with the login
// form closed ('need') or that stops being true ('gone'), so the app can show
// the quick-login sheet, and reports the typed login once it succeeds (the
// dialog closes or the page navigates away without an error alert appearing).
const _loginWatcherScript = '''
(function (token) {
  if (window.__treninooLogin) return;
  window.__treninooLogin = true;
$_loginButtonJs'''
    r'''
  var send = function (m) {
    m.t = token;
    TreninooLogin.postMessage(JSON.stringify(m));
  };
  var field = function (id) { return document.getElementById(id); };
  var offered = false, pending = null, formChanged = false;
  var errorAlert = function () {
    var p = pending && pending.el;
    return p && p.form ? p.form.querySelector('.alert-danger') : null;
  };
  document.addEventListener('submit', function () {
    var u = field('username'), p = field('password');
    if (!u || !p || !u.value || !p.value) return;
    pending = {
      u: u.value, p: p.value, el: p, ticks: 0, alert: null,
      autofilled: p.__treninooFilled === true
    };
    pending.alert = errorAlert();
  }, true);
  var report = function () {
    if (!pending) return;
    var login = pending;
    pending = null;
    send({ type: 'login', u: login.u, p: login.p });
  };
  window.addEventListener('pagehide', function () {
    if (pending && errorAlert() === pending.alert) report();
  });
  setInterval(function () {
    var u = field('username'), p = field('password');
    // No automatic capital first letter while typing the username.
    if (u) u.autocapitalize = 'none';
    // lefrecce keeps the login dialog in the DOM while hidden: only a visible
    // form counts as open.
    var offer = !visible(p) && !!loginButton();
    if (offer !== offered) {
      offered = offer;
      send({ type: offer ? 'need' : 'gone' });
    }
    // A password field without our ids: lefrecce changed the login form.
    if (!p && !formChanged && document.querySelector('input[type=password]')) {
      formChanged = true;
      send({ type: 'form-changed' });
    }
    if (!pending) return;
    var alert = errorAlert();
    if (alert && alert !== pending.alert) {
      if (pending.autofilled) send({ type: 'rejected' });
      pending = null;
      return;
    }
    if (!document.contains(pending.el)) report();
    else if (++pending.ticks > 60) pending = null;
  }, 500);
})''';

// Opens the login form with the LOGIN button (unless already open), waits for
// it, fills it and presses Accedi.
const _loginFillScript = '''
(function (login, token) {
  if (location.protocol !== 'https:' || location.hostname !== 'www.lefrecce.it') return;
$_loginButtonJs'''
    r'''
  var result = function (r) {
    TreninooLogin.postMessage(JSON.stringify({ t: token, type: 'fill', result: r }));
  };
  if (!visible(document.getElementById('password'))) {
    var button = loginButton();
    if (!button) return result('no-login-button');
    button.click();
  }
  var tries = 0;
  var wait = setInterval(function () {
    var u = document.getElementById('username');
    var p = document.getElementById('password');
    if (visible(p)) {
      clearInterval(wait);
      fill(u, p);
    } else if (++tries > 20) {
      clearInterval(wait);
      result('form-not-shown');
    }
  }, 250);
  function fill(u, p) {
    if (!u) return result('fields-missing');
    if (p.type !== 'password') return result('not-masked');
    if (u.value || p.value) return result('not-empty');
    var setValue = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set;
    [[u, login.u], [p, login.p]].forEach(function (pair) {
      setValue.call(pair[0], pair[1]);
      pair[0].dispatchEvent(new Event('input', { bubbles: true }));
      pair[0].dispatchEvent(new Event('change', { bubbles: true }));
      pair[0].dispatchEvent(new Event('blur'));
      pair[0].dispatchEvent(new FocusEvent('focusout', { bubbles: true }));
    });
    // Lets the watcher tell an autofilled submit from a typed one. A JS
    // property, not a DOM attribute: session-replay tools record attributes.
    p.__treninooFilled = true;
    p.addEventListener('input', function (e) {
      if (e.isTrusted) p.__treninooFilled = false;
    });
    var eye = document.getElementById('eye');
    if (eye) {
      eye.style.display = 'none';
      p.addEventListener('input', function () {
        if (p.value === '') eye.style.display = '';
      });
    }
    // Submit for the user; without a submit button they tap Accedi themselves.
    // Clicked on a later tick: submitting in the same tick as the input
    // events runs lefrecce's validation before its form model has the values
    // ("Compila i campi obbligatori" with the fields filled).
    // ponytail: fixed 300ms wait, poll the form's validity if it still races.
    var submit = p.form && p.form.querySelector('[type=submit]');
    if (submit) {
      setTimeout(function () {
        if (document.contains(submit) && u.value && p.value) submit.click();
      }, 300);
    }
    result(!eye ? 'filled-no-eye' : submit ? 'filled' : 'filled-no-submit');
  }
})''';

// Ticket PDFs and "Add to Apple Wallet": lefrecce fetches the files, wraps
// them in blob: URLs and clicks a temporary <a download> for each. WebViews
// have no downloads: WKWebView navigates to the blob instead (a round trip's
// second PDF replaces the first, and passes show as text). This catches those
// clicks and posts the bytes (data: URLs) to the app; other downloads go
// through untouched. The name comes from Content-Disposition, sometimes still
// quoted. PDFs clicked together are sent together, for a single tickets page.
// `passes` is off on Android, which has no Apple Wallet.
// ponytail: waits 500ms for the next PDF; one arriving later opens its own page.
const _downloadScript = r'''
(function (token, passes) {
  if (location.protocol !== 'https:' || location.hostname !== 'www.lefrecce.it') return;
  if (window.__treninooDownload) return;
  window.__treninooDownload = true;
  var read = function (href) {
    return fetch(href)
      .then(function (r) { return r.blob(); })
      .then(function (blob) {
        return new Promise(function (resolve, reject) {
          var reader = new FileReader();
          reader.onload = function () { resolve(reader.result); };
          reader.onerror = reject;
          reader.readAsDataURL(blob);
        });
      });
  };
  var deliver = function (type, files) {
    var send = function (m) {
      m.t = token;
      m.type = type;
      TreninooDownload.postMessage(JSON.stringify(m));
    };
    Promise.all(files).then(
      function (data) { send({ data: data }); },
      function () { send({ error: 'read' }); }
    );
  };
  var pdfs = [], timer = null;
  var click = HTMLAnchorElement.prototype.click;
  HTMLAnchorElement.prototype.click = function () {
    var name = (this.download || '').replace(/"/g, '');
    var pdf = /\.pdf$/i.test(name);
    var pass = passes && /\.(pkpass|pkpasses|zip)$/i.test(name);
    if (this.href.indexOf('blob:') !== 0 || !(pdf || pass)) {
      return click.apply(this, arguments);
    }
    if (pass) return deliver('pass', [read(this.href)]);
    pdfs.push(read(this.href));
    clearTimeout(timer);
    timer = setTimeout(function () {
      deliver('pdf', pdfs);
      pdfs = [];
    }, 500);
  };
})''';

// Lefrecce's white-label entry URL stays grey with the mobile UA: it never
// redirects to #/search-results. With a desktop UA it does. So we load the
// entry URL as desktop (hidden behind a spinner), and once it has redirected
// to search-results we switch back to the default mobile UA and reload that
// page before selecting the solution.
const _desktopUserAgent =
    'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

class BuyTicketPage extends StatefulWidget {
  const BuyTicketPage({super.key, required this.solution});

  final Solution solution;

  static Route route(Solution solution) {
    return MaterialPageRoute<void>(
      builder: (_) => BuyTicketPage(solution: solution),
    );
  }

  @override
  State<BuyTicketPage> createState() => _BuyTicketPageState();
}

enum _Phase { loading, slow, error, ready }

/// Non-fatal Crashlytics report: something in the buy flow stopped working.
class _BuyTicketProblem implements Exception {
  _BuyTicketProblem(this.reason);

  final String reason;

  @override
  String toString() => 'BuyTicketProblem: $reason';
}

class _BuyTicketPageState extends State<BuyTicketPage> {
  late final WebViewController _controller;
  late final Uri _url = Uri.parse(widget.solution.buyUrl!);
  // The page stays hidden behind the loading screen until the solution is
  // selected. After 8s we offer the browser; after 20s we show the page anyway
  // so the user can pick by hand.
  _Phase _phase = _Phase.loading;
  Timer? _slowTimer;
  Timer? _revealTimer;
  // Lefrecce reloads the page while navigating; only select once.
  bool _selected = false;
  // True once the desktop load reached search-results and we reloaded as mobile.
  bool _switchedToMobile = false;

  final _clock = Stopwatch();

  // Login we autofilled on this page, to skip re-offering to save it.
  TrenitaliaLogin? _filledLogin;
  bool _readingLogin = false;
  // Username of the saved login (no biometrics needed), for the quick-login
  // sheet shown while lefrecce's empty login form is visible. Null when nothing
  // is saved or quick login is off in Settings.
  String? _savedUsername;
  Biometric? _biometric;
  bool _loginFormShown = false;
  // The quick-login sheet is offered once per page.
  bool _quickLoginOffered = false;

  // Shared secret between Dart and the login watcher script; see above.
  final _loginToken = base64Url.encode(
    List<int>.generate(24, (_) => Random.secure().nextInt(256)),
  );

  String get _elapsed => (_clock.elapsedMilliseconds / 1000).toStringAsFixed(1);

  // Debug console only: may contain URLs, trip details and page output.
  void _log(String message) {
    if (kDebugMode) debugPrint('[BuyTicket +${_elapsed}s] $message');
  }

  // Release-safe breadcrumb: event names, flags and error codes only, never
  // URLs, usernames, passwords or page content. Crashlytics attaches the
  // session's breadcrumbs to the next report (crash or problem).
  void _trace(String event) {
    _log(event);
    FirebaseCrashlytics.instance.log('BuyTicket +${_elapsed}s $event');
  }

  String? _purchase;

  // After payment lefrecce lands on #/thank-you/<purchase id>. Counted once
  // per purchase; the id stays here, never in analytics.
  void _checkPurchase(String? url) {
    if (url == null || !_isLefrecce(url)) return;
    final page = Uri.parse(url).fragment;
    if (!page.startsWith('/thank-you/') || page == _purchase) return;
    _purchase = page;
    _trace('purchase completed');
    logEvent('buy_success');
  }

  // Once per reason per page, so a stuck page doesn't flood Crashlytics.
  final _reported = <String>{};

  // Non-fatal Crashlytics report for something that broke: lefrecce changed
  // its page, the secure store or biometrics failed, a script failed to run.
  // Filter by the `buy_ticket_problem` key in the console.
  void _reportProblem(String reason, [Object? error, StackTrace? stack]) {
    _trace('problem: $reason');
    if (!_reported.add(reason)) return;
    logEvent('buy_problem', {'reason': reason});
    final crashlytics = FirebaseCrashlytics.instance;
    crashlytics.setCustomKey('buy_ticket_problem', reason);
    crashlytics.recordError(
      error ?? _BuyTicketProblem(reason),
      stack ?? StackTrace.current,
      reason: 'BuyTicket: $reason',
    );
  }

  // Script injection failures would otherwise surface as uncaught (fatal)
  // errors.
  void _runScript(String reason, String script) {
    _controller.runJavaScript(script).catchError(
          (Object e, StackTrace s) => _reportProblem(reason, e, s),
        );
  }

  void _setPhase(_Phase phase) {
    if (!mounted || _phase == _Phase.ready || _phase == phase) return;
    _trace('phase ${_phase.name} -> ${phase.name}');
    setState(() => _phase = phase);
    _offerQuickLogin();
  }

  // Needs the page revealed, lefrecce's login button on screen and a saved
  // login; called whenever one of those becomes true.
  Future<void> _offerQuickLogin() async {
    final username = _savedUsername, bio = _biometric;
    if (_quickLoginOffered ||
        _phase != _Phase.ready ||
        !_loginFormShown ||
        username == null ||
        bio == null) {
      return;
    }
    _quickLoginOffered = true;
    final login =
        await QuickLoginSheet.show(context, username: username, biometric: bio);
    _trace('quick login: $login');
    logEvent('buy_quick_login', {'accepted': login ? 1 : 0});
    if (login && mounted) await _autofill();
  }

  void _reveal(String reason) {
    _slowTimer?.cancel();
    _revealTimer?.cancel();
    if (_phase != _Phase.ready) {
      _trace('reveal: $reason');
      // auto_selected 0: the user picks the train on lefrecce by hand.
      logEvent('buy_ready', {
        'auto_selected': _selected ? 1 : 0,
        'seconds': _clock.elapsed.inSeconds,
      });
    }
    _setPhase(_Phase.ready);
  }

  // A navigation we interrupted ourselves (UA switch + reload, or lefrecce's
  // own redirects) is reported as an error but isn't one.
  // iOS: NSURLErrorCancelled (-999), WebKit "frame load interrupted" (102).
  static bool _isCancelled(WebResourceError error) =>
      error.errorCode == -999 ||
      error.errorCode == 102 ||
      error.description.contains('ERR_ABORTED');

  void _start() {
    _selected = false;
    _switchedToMobile = false;
    _slowTimer?.cancel();
    _revealTimer?.cancel();
    _slowTimer = Timer(const Duration(seconds: 8), () {
      if (_phase == _Phase.loading) _setPhase(_Phase.slow);
    });
    _revealTimer = Timer(const Duration(seconds: 20), () {
      // Usually lefrecce changed: the desktop-UA redirect or the results
      // markup the select script relies on.
      if (!_selected && _matchKey != null) {
        _reportProblem(
          _switchedToMobile
              ? 'solution-not-selected'
              : 'search-results-not-reached',
        );
      }
      _reveal('20s timeout (selected=$_selected, '
          'switchedToMobile=$_switchedToMobile)');
    });
    _clock
      ..reset()
      ..start();
    _log('start (desktop UA): $_url');
    _trace('start');
    _controller
      ..setUserAgent(_desktopUserAgent)
      ..loadRequest(_url);
  }

  void _retry() {
    logEvent('buy_retry');
    setState(() => _phase = _Phase.loading);
    _start();
  }

  void _openInBrowser() {
    logEvent('buy_open_browser');
    launchUrl(_url, mode: LaunchMode.externalApplication);
  }

  Future<void> _openExternal(ExternalLink link) async {
    // The scheme only: the link itself can carry payment details.
    final scheme = link.target.scheme;
    _trace('external link: $scheme');
    logEvent('buy_external_link', {'scheme': scheme});
    if (await _launch(link.target)) return;
    // The app isn't installed: the page's own web fallback, else its store
    // page.
    final fallback = link.fallback;
    if (fallback != null) {
      _controller.loadRequest(fallback);
      return;
    }
    final store = link.store;
    if (store != null && await _launch(store)) return;
    _reportProblem('external-link-not-opened:$scheme');
    if (mounted) {
      TreninooToast.error(context, 'Impossibile aprire l’app richiesta');
    }
  }

  static Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static bool _isGoogleWalletSave(String url) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        uri.scheme == 'https' &&
        (uri.host == 'pay.google.com' || uri.host == 'wallet.google.com') &&
        uri.path.contains('/save/');
  }

  static bool _isLefrecce(String? url) {
    final uri = url == null ? null : Uri.tryParse(url);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host == 'www.lefrecce.it';
  }

  Future<void> _onDownloadMessage(JavaScriptMessage message) async {
    final Object? m;
    try {
      m = jsonDecode(message.message);
    } catch (_) {
      return;
    }
    if (m is! Map || m['t'] != _loginToken) return;
    if (!_isLefrecce(await _controller.currentUrl())) return;
    if (m['type'] == 'pdf') {
      _openPdfs(m);
    } else {
      await _addToWallet(m);
    }
  }

  void _openPdfs(Map m) {
    try {
      if (m['error'] != null) throw StateError('pdf-js-${m['error']}');
      final pdfs = TicketPdf.decode(m['data']);
      _trace('pdf: ${pdfs.length} tickets');
      if (!mounted) return;
      Navigator.push(context, TicketsPage.route(pdfs));
    } catch (e, s) {
      _reportProblem('pdf-failed', e, s);
      if (mounted) {
        TreninooToast.error(context, 'Impossibile aprire i biglietti');
      }
    }
  }

  Future<void> _addToWallet(Map m) async {
    try {
      final data = m['data'];
      if (data is! List || data.isEmpty) {
        throw StateError('wallet-js-${m['error']}');
      }
      // data:<type>;base64,<bytes>
      final url = data.first as String;
      final bytes = base64Decode(url.substring(url.indexOf(',') + 1));
      final passes = AppleWallet.passesIn(bytes);
      if (passes.isEmpty) throw StateError('wallet-no-passes');
      _trace('wallet: ${passes.length} passes');
      await AppleWallet.add(passes);
      logEvent('buy_wallet', {'wallet': 'apple'});
    } catch (e, s) {
      _reportProblem('wallet-failed', e, s);
      if (mounted) {
        TreninooToast.error(context, 'Impossibile aggiungere a Wallet');
      }
    }
  }

  Future<void> _onLoginMessage(JavaScriptMessage message) async {
    final Object? m;
    try {
      m = jsonDecode(message.message);
    } catch (_) {
      return;
    }
    if (m is! Map || m['t'] != _loginToken) return;
    try {
      if (!_isLefrecce(await _controller.currentUrl())) return;
      switch (m) {
        case {'type': 'need'}:
          _trace('login button shown');
          if (mounted) setState(() => _loginFormShown = true);
          _offerQuickLogin();
        case {'type': 'gone'}:
          if (mounted) setState(() => _loginFormShown = false);
        case {'type': 'fill', 'result': String result}:
          _trace('autofill: $result');
          // The form no longer matches what the fill script expects.
          if (result == 'fields-missing') {
            _reportProblem('autofill-fields-missing');
          }
          // Filled, but the reveal button we hide wasn't found.
          if (result == 'filled-no-eye') {
            _reportProblem('autofill-eye-missing');
          }
          if (result == 'filled-no-submit') {
            _reportProblem('autofill-submit-missing');
          }
          // The LOGIN button vanished, or tapping it no longer opens the form.
          if (result == 'no-login-button' || result == 'form-not-shown') {
            _reportProblem('autofill-$result');
          }
        case {'type': 'rejected'}:
          // Saved password changed, or lefrecce no longer picks up the
          // values we set.
          _reportProblem('autofilled-login-rejected');
        case {'type': 'form-changed'}:
          _reportProblem('login-form-changed');
        case {'type': 'login', 'u': String u, 'p': String p}
            when u.isNotEmpty && p.isNotEmpty:
          _trace('login succeeded');
          logEvent('buy_login', {
            'autofilled': (username: u, password: p) == _filledLogin ? 1 : 0,
          });
          await _offerToSaveLogin((username: u, password: p));
      }
    } catch (e, s) {
      _reportProblem('login-handler-failed', e, s);
    }
  }

  Future<void> _autofill() async {
    // One biometric prompt at a time.
    if (_readingLogin) return;
    _trace('asking biometrics');
    _readingLogin = true;
    final TrenitaliaLogin? login;
    try {
      login = await TrenitaliaCredentials.read();
    } catch (e, s) {
      if (TrenitaliaCredentials.isUserCancel(e)) {
        _trace('biometrics cancelled');
      } else {
        _reportProblem('credentials-read-failed', e, s);
      }
      return;
    } finally {
      _readingLogin = false;
    }
    if (login == null) {
      // Username marker without a login: the key was invalidated (e.g. new
      // fingerprint) and the store wiped it. Clear the marker so the user is
      // offered to save again.
      _reportProblem('saved-login-lost');
      await TrenitaliaCredentials.forget();
      if (mounted) setState(() => _savedUsername = null);
      return;
    }
    // Re-check: the page may have navigated during the prompt.
    if (!mounted || !_isLefrecce(await _controller.currentUrl())) return;
    _filledLogin = login;
    _runScript(
      'autofill-inject-failed',
      '$_loginFillScript(${jsonEncode({
            'u': login.username,
            'p': login.password,
          })}, ${jsonEncode(_loginToken)})',
    );
  }

  Future<void> _offerToSaveLogin(TrenitaliaLogin login) async {
    // Reading the saved password would need biometrics, so compare with what
    // we autofilled instead.
    if (login == _filledLogin) return;
    final saved = await TrenitaliaCredentials.savedUsername;
    // One saved account at most: a different account isn't offered.
    if (saved != null && saved != login.username) return;
    // Same account, not the login we autofilled: most likely a new password.
    // ponytail: without biometrics the saved password can't be compared, so
    // retyping the saved password by hand is also asked; harmless.
    final update = saved != null;
    if (!update && await TrenitaliaCredentials.declined) return;
    if (!mounted) return;
    final save = await SaveLoginSheet.show(context, update: update);
    _trace('${update ? 'update' : 'save'} offer: ${save ? 'save' : 'closed'}');
    if (!save) {
      // Closing asks again on the next purchase; the bar offers to stop
      // asking. Updates are always asked.
      if (!update && mounted) {
        showLoginNotSavedBar(
          context,
          onNever: () async {
            _trace('save offer: never');
            await TrenitaliaCredentials.decline();
            if (mounted)
              TreninooToast.info(context, 'Non te lo chiederemo più');
          },
        );
      }
      return;
    }
    try {
      await TrenitaliaCredentials.save(login);
    } catch (e, s) {
      if (TrenitaliaCredentials.isUserCancel(e)) {
        _trace('biometrics cancelled on save');
        return;
      }
      // Most often no screen lock is set.
      _reportProblem('credentials-save-failed', e, s);
      if (!mounted) return;
      await LoginProblemSheet.show(
        context,
        title: 'Accesso non salvato',
        message: 'Serve un blocco schermo (codice, impronta o volto) attivo '
            'sul telefono.',
      );
      return;
    }
    _filledLogin = login;
    _trace('login saved');
    logEvent('buy_login_saved', {'update': update ? 1 : 0});
    if (!mounted) return;
    TreninooToast.success(
      context,
      update ? 'Password aggiornata' : 'Accesso salvato',
    );
    await _loadQuickLogin();
  }

  // Matches the heading's "H:mm" (no leading zero on the hour).
  static String _time(DateTime t) =>
      '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

  String? get _matchKey {
    final departure = widget.solution.trains.first.departureTime;
    final arrival = widget.solution.trains.last.arrivalTime;
    if (departure == null || arrival == null) return null;
    return 'partenza ore ${_time(departure)} arrivo ore ${_time(arrival)}';
  }

  Future<void> _loadQuickLogin() async {
    final username = await TrenitaliaCredentials.savedUsername;
    final on = await TrenitaliaCredentials.quickLogin;
    final bio = await biometric;
    if (!mounted) return;
    setState(() {
      _savedUsername = on ? username : null;
      _biometric = bio;
    });
    _offerQuickLogin();
  }

  @override
  void initState() {
    super.initState();
    // Found the feature: no more intro banner.
    BuyTicketIntro.done();
    logEvent('buy_open');
    final key = _matchKey;
    _log('match key: $key');
    _loadQuickLogin();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'Treninoo',
        onMessageReceived: (message) {
          final text = message.message;
          // The select script's logs hold counts and flags only.
          if (text.startsWith('log:')) {
            _trace('js: ${text.substring(4)}');
            return;
          }
          _trace('solution selected');
          _selected = true;
          // Give the details page a moment to render before showing it.
          Timer(
            const Duration(milliseconds: 800),
            () => _reveal('solution selected'),
          );
        },
      )
      ..addJavaScriptChannel(
        'TreninooLogin',
        onMessageReceived: _onLoginMessage,
      )
      ..addJavaScriptChannel(
        'TreninooDownload',
        onMessageReceived: _onDownloadMessage,
      )
      ..setOnConsoleMessage(
        (m) => _log('console.${m.level.name}: ${m.message}'),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          // "Add to Google Wallet" opens Google's save link (via window.open,
          // which the WebView loads in place): hand it to Android, which opens
          // the Wallet app, or the browser without it.
          onNavigationRequest: (request) {
            // Bank apps (3-D Secure), the PayPal app, tel:, mailto:: the
            // WebView can't open them, so hand them to the system. Web pages,
            // payment ones included, stay here: they return to lefrecce.
            final external = ExternalLink.parse(request.url);
            if (external != null) {
              _openExternal(external);
              return NavigationDecision.prevent;
            }
            if (!_isGoogleWalletSave(request.url)) {
              return NavigationDecision.navigate;
            }
            _trace('google wallet: opening');
            logEvent('buy_wallet', {'wallet': 'google'});
            launchUrl(
              Uri.parse(request.url),
              mode: LaunchMode.externalApplication,
            ).then((opened) {
              if (!opened) _reportProblem('google-wallet-not-opened');
            }).catchError((Object e, StackTrace s) {
              _reportProblem('google-wallet-not-opened', e, s);
            });
            return NavigationDecision.prevent;
          },
          // The redirect is a hash change, so it shows up here, not in
          // onPageFinished.
          onUrlChange: (change) async {
            final current = change.url;
            _log('url change: $current');
            _checkPurchase(current);
            if (_switchedToMobile || current == null) return;
            if (!current.contains('#/search-results')) return;
            _switchedToMobile = true;
            _trace('reached search-results, switching to mobile UA + reload');
            await _controller.setUserAgent(null);
            // reload(), not loadRequest(current): same URL with a fragment can
            // be treated as an in-page jump and keep the desktop UA.
            await _controller.reload();
          },
          onPageStarted: (url) => _log('page started: $url'),
          onPageFinished: (url) {
            _log('page finished (mobile=$_switchedToMobile): $url');
            _trace('page finished: ${Uri.tryParse(url)?.host} '
                '(mobile=$_switchedToMobile)');
            if (_isLefrecce(url)) {
              _runScript(
                'login-watcher-inject-failed',
                '$_loginWatcherScript(${jsonEncode(_loginToken)})',
              );
              _runScript(
                'download-inject-failed',
                '$_downloadScript(${jsonEncode(_loginToken)}, '
                    '${defaultTargetPlatform == TargetPlatform.iOS})',
              );
            }
            // Ignore the desktop load; wait for the mobile reload.
            if (!_switchedToMobile) return;
            if (key == null) _reveal('no match key, user picks by hand');
            if (key != null && !_selected) {
              _trace('injecting select script');
              _runScript(
                'select-inject-failed',
                '$_selectScript(${jsonEncode(key)}, $kDebugMode)',
              );
            }
          },
          onWebResourceError: (error) {
            final ignored = error.isForMainFrame != true ||
                _phase == _Phase.ready ||
                _isCancelled(error);
            _log('${ignored ? 'ignored ' : ''}error ${error.errorCode} '
                '(${error.errorType?.name}, mainFrame=${error.isForMainFrame}): '
                '${error.description} ${error.url ?? ''}');
            if (ignored) return;
            // Mostly offline users; a spike after a release means lefrecce
            // or the buyUrl broke.
            _reportProblem(
              'load-error:${error.errorType?.name ?? error.errorCode}',
            );
            _slowTimer?.cancel();
            _revealTimer?.cancel();
            _setPhase(_Phase.error);
          },
        ),
      );
    _start();
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    _revealTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // WKWebView handles the keyboard itself, like Safari: it scrolls the
      // focused field into view. Shrinking it too squeezes lefrecce's dialogs
      // into the space above the keyboard and reflows the page on every focus.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Padding(
          // Same horizontal inset as the other pages with BeautifulAppBar.
          padding: const EdgeInsets.symmetric(horizontal: kPadding),
          child: Column(
            children: [
              BeautifulAppBar(title: 'Acquista biglietto'),
              SizedBox(height: kPadding / 2),
              Expanded(
                child: Stack(
                  children: [
                    // Same framed container as the news PDF viewer.
                    Container(
                      margin:
                          EdgeInsets.only(top: kPadding / 2, bottom: kPadding),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(kRadius),
                        border: Border.all(
                          color: Theme.of(context).dividerColor,
                          width: 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(kRadius),
                        child: WebViewWidget(controller: _controller),
                      ),
                    ),
                    if (_phase != _Phase.ready)
                      Positioned.fill(
                        child: _LoadingView(
                          solution: widget.solution,
                          phase: _phase,
                          onRetry: _retry,
                          onOpenInBrowser: _openInBrowser,
                          onCancel: () => Navigator.pop(context),
                        ),
                      ),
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

class _LoadingView extends StatelessWidget {
  const _LoadingView({
    required this.solution,
    required this.phase,
    required this.onRetry,
    required this.onOpenInBrowser,
    required this.onCancel,
  });

  final Solution solution;
  final _Phase phase;
  final VoidCallback onRetry;
  final VoidCallback onOpenInBrowser;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final isError = phase == _Phase.error;
    final (title, subtitle) = switch (phase) {
      // Slow only swaps the title: same spinner, text and buttons.
      _Phase.slow => (
          'Ci vuole un po’ più del solito…',
          'Ti portiamo alla pagina di acquisto con il viaggio già compilato.',
        ),
      _Phase.error => (
          'Trenitalia non risponde',
          'Controlla la connessione e riprova.',
        ),
      _ => (
          'Apertura di Trenitalia…',
          'Ti portiamo alla pagina di acquisto con il viaggio già compilato.',
        ),
    };
    final muted = context.colors.textMuted;

    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kPadding / 2),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      if (isError)
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: context.colors.brandTint,
                          child: Icon(
                            Icons.priority_high_rounded,
                            color: context.colors.brandText,
                          ),
                        )
                      else
                        SizedBox(
                          width: 44,
                          height: 44,
                          child: CircularProgressIndicator(
                            strokeWidth: 4,
                            color: context.colors.brandText,
                            backgroundColor: context.colors.brandTint,
                          ),
                        ),
                      SizedBox(height: kPadding * 2),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: Typo.titleHeavy,
                        ),
                      ),
                      SizedBox(height: kPadding / 2),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 290),
                        child: Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: Typo.bodyLight.copyWith(color: muted),
                        ),
                      ),
                      SizedBox(height: kPadding * 2),
                      // Same trip rows as the solutions list; taps disabled.
                      IgnorePointer(
                        child: Card(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(kRadius),
                            side: BorderSide(color: context.colors.outlineSoft),
                          ),
                          child: Column(
                            children: [
                              for (final (i, train)
                                  in solution.trains.indexed) ...[
                                if (i != 0) Divider(thickness: 1, height: 1),
                                SolutionSection(
                                  trainSolution: train,
                                  position: i,
                                  size: solution.trains.length,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: kPadding),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: muted,
                          ),
                          SizedBox(width: kPadding / 2),
                          Text(
                            'Il pagamento avviene sul sito Trenitalia',
                            style: Typo.captionLight.copyWith(color: muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isError) ...[
              ActionButton(title: 'Riprova', onPressed: onRetry),
              SizedBox(height: kPadding / 1.5),
            ],
            if (isError) ...[
              ActionButton(
                title: 'Apri nel browser',
                backgroundColor: context.colors.brandTint,
                color: context.colors.brandTextStrong,
                onPressed: onOpenInBrowser,
              ),
              SizedBox(height: kPadding / 1.5),
            ],
            TextButton(
              onPressed: onCancel,
              child: Text(
                'Annulla',
                style: Typo.subheaderHeavy.copyWith(color: muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
