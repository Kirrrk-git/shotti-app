import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';

/// Local-only URL extraction and platform detection for shared text.
///
/// Never performs network calls; Meta/TikTok content is only bookmarked.
class SharedUrlParser {
  const SharedUrlParser._();

  static final RegExp _urlPattern = RegExp(
    r'https?://[^\s<>"]+',
    caseSensitive: false,
  );
  static const String _trailingPunctuation = '.,;:!?)]}\'"';

  static const Map<SharedPlatform, List<String>> _platformHosts = {
    SharedPlatform.tiktok: ['tiktok.com'],
    SharedPlatform.instagram: ['instagram.com', 'instagr.am'],
    SharedPlatform.facebook: ['facebook.com', 'fb.com', 'fb.watch', 'fb.me'],
  };

  /// Returns the first http(s) URL found in [text], or null.
  static Uri? extractFirstUrl(String? text) {
    if (text == null) return null;
    final match = _urlPattern.firstMatch(text);
    if (match == null) return null;

    var raw = match.group(0)!;
    while (raw.isNotEmpty &&
        _trailingPunctuation.contains(raw[raw.length - 1])) {
      raw = raw.substring(0, raw.length - 1);
    }
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    return uri;
  }

  /// Detects the source platform from the host (exact or subdomain match).
  static SharedPlatform detectPlatform(Uri uri) {
    final host = uri.host.toLowerCase();
    for (final entry in _platformHosts.entries) {
      for (final domain in entry.value) {
        if (host == domain || host.endsWith('.$domain')) return entry.key;
      }
    }
    return SharedPlatform.web;
  }
}
