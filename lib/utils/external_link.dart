/// Links a WebView can't open itself (bank apps for 3-D Secure, the PayPal
/// app, tel:, mailto:, Android intent:// links), to hand to the system.
class ExternalLink {
  ExternalLink._(this.target, this.fallback, this.store);

  /// What to open first.
  final Uri target;

  /// https page to load in the WebView when no app opens [target].
  final Uri? fallback;

  /// Store page of the app the link is for, when no app opens [target].
  final Uri? store;

  static const _webSchemes = {
    'http',
    'https',
    'about',
    'data',
    'blob',
    'javascript',
  };

  /// Null for links the WebView loads itself.
  static ExternalLink? parse(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme.isEmpty) return null;
    if (_webSchemes.contains(uri.scheme)) return null;
    if (uri.scheme == 'intent')
      return _intent(url) ?? ExternalLink._(uri, null, null);
    return ExternalLink._(uri, null, null);
  }

  // intent://HOST/PATH#Intent;scheme=X;package=P;S.browser_fallback_url=U;end
  // url_launcher can't open these as they are: rebuild X://HOST/PATH.
  static ExternalLink? _intent(String url) {
    final hash = url.indexOf('#Intent;');
    if (hash < 0) return null;
    final params = <String, String>{};
    for (final part in url.substring(hash + '#Intent;'.length).split(';')) {
      final eq = part.indexOf('=');
      if (eq > 0) params[part.substring(0, eq)] = part.substring(eq + 1);
    }
    final rawFallback = params['S.browser_fallback_url'];
    var fallback = rawFallback == null
        ? null
        : Uri.tryParse(Uri.decodeComponent(rawFallback));
    // Only web pages: anything else could bounce back here forever.
    if (fallback != null && fallback.scheme != 'https') fallback = null;

    final package = params['package'];
    final store = package == null
        ? null
        : Uri(
            scheme: 'market',
            host: 'details',
            queryParameters: {'id': package});

    final scheme = params['scheme'];
    final target = scheme == null
        // No scheme: the link only names an app.
        ? store
        : Uri.tryParse('$scheme://${url.substring('intent://'.length, hash)}');
    if (target == null) return null;
    return ExternalLink._(target, fallback, target == store ? null : store);
  }
}
