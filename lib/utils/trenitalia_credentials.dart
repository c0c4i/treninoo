import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

typedef TrenitaliaLogin = ({String username, String password});

/// Trenitalia (lefrecce) login saved for autofill in the buy-ticket webview.
///
/// The login lives in the Keychain (iOS) / Keystore-encrypted storage
/// (Android), device-only and behind biometrics or the device passcode:
/// - iOS: readable only with Face ID / Touch ID / passcode, only while a
///   passcode is set (removing it deletes the item), never synced or restored
///   to another device.
/// - Android 9+: the Keystore key needs fingerprint / face / device credential
///   and is invalidated when a new fingerprint is enrolled. Android 7–8 have
///   no BiometricPrompt: the key only requires a recently unlocked device.
/// Keys never leave the device, so a backup restored elsewhere is unreadable
/// (and wiped thanks to resetOnError). Never written to logs.
///
/// The username, when it was saved and the user's choices (don't ask again,
/// quick login off) are kept separately without biometrics, so the app can
/// tell whether a login is saved without prompting.
class TrenitaliaCredentials {
  static const _guarded = FlutterSecureStorage(
    iOptions: IOSOptions(
      accountName: 'treninoo_trenitalia_login',
      accessibility: KeychainAccessibility.passcode,
      accessControlFlags: [AccessControlFlag.userPresence],
      synchronizable: false,
    ),
    aOptions: AndroidOptions.biometric(
      enforceBiometrics: true,
      storageNamespace: 'trenitalia_login',
      biometricPromptTitle: 'Accesso Trenitalia',
      biometricPromptSubtitle: 'Conferma la tua identità per usare '
          'username e password salvati',
      biometricPromptNegativeButton: 'Annulla',
    ),
  );
  static const _plain = FlutterSecureStorage(
    iOptions: IOSOptions(
      accountName: 'treninoo_trenitalia_meta',
      accessibility: KeychainAccessibility.unlocked_this_device,
      synchronizable: false,
    ),
    aOptions: AndroidOptions(storageNamespace: 'trenitalia_meta'),
  );
  static const _loginKey = 'trenitalia_login';
  static const _usernameKey = 'trenitalia_username';
  static const _declinedKey = 'trenitalia_login_declined';
  static const _savedAtKey = 'trenitalia_login_saved_at';
  static const _quickLoginOffKey = 'trenitalia_quick_login_off';

  /// Asks for biometrics / passcode. Null when nothing is saved or the key
  /// was invalidated (new fingerprint enrolled). Throws when the user cancels
  /// (see [isUserCancel]) or the store fails.
  static Future<TrenitaliaLogin?> read() async {
    // flutter_secure_storage on Android asks only to unlock its key, once per
    // app run, then keeps the key in memory: from the second use on it would
    // autofill without asking, so ask ourselves.
    if (Platform.isAndroid && _keyUnlocked) {
      await _confirm('Conferma per usare l’accesso Trenitalia salvato');
    }
    final raw = await _guarded.read(key: _loginKey);
    _keyUnlocked = true;
    if (raw == null) return null;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return (username: json['u'] as String, password: json['p'] as String);
  }

  /// True when [error] means the user dismissed the biometric / passcode
  /// prompt, which is a choice, not a failure.
  // ponytail: matches flutter_secure_storage 10.x error shapes; recheck when
  // upgrading it.
  static bool isUserCancel(Object error) {
    if (error is LocalAuthException) {
      return error.code == LocalAuthExceptionCode.userCanceled ||
          error.code == LocalAuthExceptionCode.systemCanceled;
    }
    if (error is! PlatformException) return false;
    // iOS: errSecUserCanceled.
    if (error.details == -128) return true;
    // Android BiometricPrompt: ERROR_CANCELED 5, USER_CANCELED 10,
    // NEGATIVE_BUTTON 13.
    return RegExp(r'Biometric authentication error \[(5|10|13)\]')
        .hasMatch(error.message ?? '');
  }

  /// Asks for biometrics / passcode. Throws if the device has no screen lock
  /// or the user cancels.
  static Future<void> save(TrenitaliaLogin login) async {
    // The Keychain only prompts on read, so on iOS confirm explicitly: the
    // user sees the login being locked behind Face ID. Android's Keystore
    // already prompts on write.
    if (Platform.isIOS) {
      await _confirm('Conferma per salvare l’accesso Trenitalia');
    }
    await _guarded.write(
      key: _loginKey,
      value: jsonEncode({'u': login.username, 'p': login.password}),
    );
    _keyUnlocked = true;
    await _plain.write(key: _usernameKey, value: login.username);
    await _plain.write(
      key: _savedAtKey,
      value: DateTime.now().toIso8601String(),
    );
    await _plain.delete(key: _declinedKey);
  }

  /// Whether the Android store's key was unlocked this app run (it stays
  /// unlocked in memory until the app is closed).
  static bool _keyUnlocked = false;

  /// Biometrics / device passcode; throws a user-cancel error if declined.
  static Future<void> _confirm(String reason) async {
    final ok = await LocalAuthentication().authenticate(
      localizedReason: reason,
    );
    if (!ok) {
      throw const LocalAuthException(code: LocalAuthExceptionCode.userCanceled);
    }
  }

  /// Username of the saved login, read without biometrics.
  static Future<String?> get savedUsername => _plain.read(key: _usernameKey);

  static Future<bool> get declined async =>
      await _plain.read(key: _declinedKey) == '1';

  static Future<void> decline() => _plain.write(key: _declinedKey, value: '1');

  static Future<void> undoDecline() => _plain.delete(key: _declinedKey);

  static Future<DateTime?> get savedAt async =>
      DateTime.tryParse(await _plain.read(key: _savedAtKey) ?? '');

  /// Whether the buy page offers the saved login over lefrecce's login form.
  static Future<bool> get quickLogin async =>
      await _plain.read(key: _quickLoginOffKey) != '1';

  static Future<void> setQuickLogin(bool on) => on
      ? _plain.delete(key: _quickLoginOffKey)
      : _plain.write(key: _quickLoginOffKey, value: '1');

  /// Removes the saved login and the user's choices.
  static Future<void> forget() async {
    // Guarded first: if it fails, the username still marks a saved login.
    await _guarded.delete(key: _loginKey);
    _keyUnlocked = true;
    await _plain.delete(key: _usernameKey);
    await _plain.delete(key: _savedAtKey);
    await _plain.delete(key: _declinedKey);
    await _plain.delete(key: _quickLoginOffKey);
  }
}
