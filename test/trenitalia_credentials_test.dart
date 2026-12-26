import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:treninoo/utils/trenitalia_credentials.dart';

void main() {
  test('isUserCancel: dismissed prompts are not failures', () {
    final cancel = TrenitaliaCredentials.isUserCancel;
    // iOS errSecUserCanceled.
    expect(cancel(PlatformException(code: 'x', details: -128)), isTrue);
    // Android user cancel / negative button.
    for (final code in [5, 10, 13]) {
      expect(
        cancel(PlatformException(
          code: 'Exception encountered',
          message: 'Biometric authentication error [$code]: Cancelled',
        )),
        isTrue,
      );
    }
    // local_auth prompt before saving on iOS.
    expect(
      cancel(LocalAuthException(code: LocalAuthExceptionCode.userCanceled)),
      isTrue,
    );
    expect(
      cancel(LocalAuthException(code: LocalAuthExceptionCode.systemCanceled)),
      isTrue,
    );
    // Real failures.
    expect(
      cancel(LocalAuthException(code: LocalAuthExceptionCode.noCredentialsSet)),
      isFalse,
    );
    expect(cancel(PlatformException(code: 'x', details: -25308)), isFalse);
    expect(
      cancel(PlatformException(
        code: 'Exception encountered',
        message: 'Biometric authentication error [7]: Too many attempts',
      )),
      isFalse,
    );
    expect(cancel(Exception('other')), isFalse);
  });
}
