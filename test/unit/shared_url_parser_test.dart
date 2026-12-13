import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/domain/shared_url_parser.dart';

void main() {
  group('SharedUrlParser.extractFirstUrl', () {
    test('pulls the URL out of a TikTok share caption', () {
      final uri = SharedUrlParser.extractFirstUrl(
        'Check this out https://vm.tiktok.com/ZMabc123/ #pose',
      );
      expect(uri?.toString(), 'https://vm.tiktok.com/ZMabc123/');
    });

    test('strips trailing punctuation', () {
      final uri = SharedUrlParser.extractFirstUrl(
        'see (https://www.instagram.com/p/Cxyz/).',
      );
      expect(uri?.toString(), 'https://www.instagram.com/p/Cxyz/');
    });

    test('returns null for text without a URL or with non-http schemes', () {
      expect(SharedUrlParser.extractFirstUrl('just words'), isNull);
      expect(SharedUrlParser.extractFirstUrl(null), isNull);
      expect(SharedUrlParser.extractFirstUrl('javascript:alert(1)'), isNull);
      expect(SharedUrlParser.extractFirstUrl('ftp://example.com/a'), isNull);
    });
  });

  group('SharedUrlParser.detectPlatform', () {
    SharedPlatform detect(String url) =>
        SharedUrlParser.detectPlatform(Uri.parse(url));

    test('matches known platforms and subdomains', () {
      expect(
        detect('https://www.tiktok.com/@a/video/1'),
        SharedPlatform.tiktok,
      );
      expect(detect('https://vt.tiktok.com/abc'), SharedPlatform.tiktok);
      expect(detect('https://instagram.com/reel/x'), SharedPlatform.instagram);
      expect(detect('https://m.facebook.com/story'), SharedPlatform.facebook);
      expect(detect('https://fb.watch/abc'), SharedPlatform.facebook);
    });

    test('does not trust look-alike hosts', () {
      expect(detect('https://nottiktok.com/x'), SharedPlatform.web);
      expect(detect('https://tiktok.com.evil.example/x'), SharedPlatform.web);
      expect(detect('https://example.com'), SharedPlatform.web);
    });
  });

  group('InboxReference', () {
    test('round-trips through map serialization', () {
      final original = InboxReference(
        id: 'a',
        kind: InboxItemKind.url,
        platform: SharedPlatform.instagram,
        previewState: InboxPreviewState.screenshotAttached,
        createdAt: DateTime.utc(2026, 12, 13),
        sourceUrl: 'https://instagram.com/p/x',
        imagePath: '/tmp/x.jpg',
      );
      final copy = InboxReference.fromMap(original.toMap());
      expect(copy.toMap(), original.toMap());
      expect(copy.isShootable, isTrue);
    });

    test('url bookmark without image is not shootable', () {
      final entry = InboxReference(
        id: 'b',
        kind: InboxItemKind.url,
        platform: SharedPlatform.web,
        previewState: InboxPreviewState.urlReceived,
        createdAt: DateTime.utc(2026, 12, 13),
        sourceUrl: 'https://example.com',
      );
      expect(entry.isShootable, isFalse);
      expect(entry.displayTitle, 'Web link');
    });
  });
}
