import 'package:flutter_test/flutter_test.dart';
import 'package:treninoo/utils/external_link.dart';

void main() {
  test('web pages stay in the WebView', () {
    for (final url in [
      'https://www.paypal.com/checkoutnow?token=x',
      'http://example.com',
      'about:blank',
      'blob:https://www.lefrecce.it/1234',
      'data:text/html,hi',
    ]) {
      expect(ExternalLink.parse(url), isNull, reason: url);
    }
  });

  test('app and system links go outside', () {
    expect(ExternalLink.parse('tel:+390612345')!.target.scheme, 'tel');
    expect(ExternalLink.parse('mailto:a@b.it')!.target.scheme, 'mailto');
    expect(ExternalLink.parse('paypal://checkout?x=1')!.target.scheme,
        'paypal');
  });

  test('Android intent links become the app link, with fallbacks', () {
    final link = ExternalLink.parse(
      'intent://auth/3ds?id=7#Intent;scheme=mybank;package=it.bank.app;'
      'S.browser_fallback_url=https%3A%2F%2Fbank.it%2F3ds%3Fid%3D7;end',
    )!;
    expect(link.target.toString(), 'mybank://auth/3ds?id=7');
    expect(link.fallback.toString(), 'https://bank.it/3ds?id=7');
    expect(link.store.toString(), 'market://details?id=it.bank.app');
  });

  test('intent without a scheme opens the store; non-web fallbacks dropped',
      () {
    final link = ExternalLink.parse(
      'intent://x#Intent;package=it.bank.app;'
      'S.browser_fallback_url=intent%3A%2F%2Floop;end',
    )!;
    expect(link.target.toString(), 'market://details?id=it.bank.app');
    expect(link.fallback, isNull);
    expect(link.store, isNull);
  });
}
