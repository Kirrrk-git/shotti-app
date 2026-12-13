import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shotti_app/features/inbox/data/link_preview_service.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/recreations/data/local_media_storage.dart';

class _TempMediaStorage implements BaseLocalMediaStorage {
  _TempMediaStorage(this.dir);

  final Directory dir;
  int _count = 0;

  @override
  Future<String> persistMediaFile(
    String sourcePath, {
    required String prefix,
  }) async {
    final dest = File('${dir.path}/${prefix}_${_count++}.jpg');
    await File(sourcePath).copy(dest.path);
    return dest.path;
  }

  @override
  Future<void> deleteMediaFile(String filePath) async {
    final f = File(filePath);
    if (await f.exists()) await f.delete();
  }
}

void main() {
  late Directory tempDir;
  late _TempMediaStorage mediaStorage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('shotti_lp_test_');
    mediaStorage = _TempMediaStorage(tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('HttpLinkPreviewService', () {
    test(
      'TikTok oEmbed thumbnail caches file and returns previewAvailable',
      () async {
        final client = MockClient((request) async {
          if (request.url.host == 'www.tiktok.com' &&
              request.url.path == '/oembed') {
            return http.Response(
              jsonEncode({
                'title': 'Golden hour pose   inspo',
                'thumbnail_url': 'https://cdn.example.com/thumb.jpg',
              }),
              200,
            );
          }
          if (request.url.toString() == 'https://cdn.example.com/thumb.jpg') {
            return http.Response.bytes(
              [1, 2, 3, 4],
              200,
              headers: {'content-type': 'image/jpeg'},
            );
          }
          return http.Response('unexpected', 500);
        });

        final service = HttpLinkPreviewService(
          client: client,
          mediaStorage: mediaStorage,
        );
        final result = await service.fetchPreview(
          Uri.parse('https://www.tiktok.com/@creator/video/12345'),
        );

        expect(result.state, InboxPreviewState.previewAvailable);
        expect(result.title, 'Golden hour pose inspo');
        expect(result.localImagePath, isNotNull);
        expect(File(result.localImagePath!).existsSync(), isTrue);
      },
    );

    test('TikTok short link resolves redirect before calling oEmbed', () async {
      Uri? oembedQueryTarget;
      final client = MockClient((request) async {
        if (request.method == 'GET' && request.url.host == 'vt.tiktok.com') {
          return http.Response(
            '',
            302,
            headers: {'location': 'https://www.tiktok.com/@creator/video/777'},
          );
        }
        if (request.url.host == 'www.tiktok.com' &&
            request.url.path == '/oembed') {
          oembedQueryTarget = Uri.tryParse(
            request.url.queryParameters['url'] ?? '',
          );
          return http.Response(
            jsonEncode({
              'title': 'Short link pose',
              'thumbnail_url': 'https://cdn.example.com/short.jpg',
            }),
            200,
          );
        }
        if (request.url.toString() == 'https://cdn.example.com/short.jpg') {
          return http.Response.bytes(
            [1, 2, 3],
            200,
            headers: {'content-type': 'image/jpeg'},
          );
        }
        return http.Response('unexpected', 500);
      });

      final service = HttpLinkPreviewService(
        client: client,
        mediaStorage: mediaStorage,
      );
      final result = await service.fetchPreview(
        Uri.parse('https://vt.tiktok.com/ZSYabc123/'),
      );

      expect(
        oembedQueryTarget?.toString(),
        'https://www.tiktok.com/@creator/video/777',
      );
      expect(result.state, InboxPreviewState.previewAvailable);
      expect(result.title, 'Short link pose');
    });

    test('HTML og:image and og:title decode entities and cache file', () async {
      final client = MockClient((request) async {
        if (request.url.toString() == 'https://example.com/look') {
          return http.Response(
            '''
            <html><head>
              <meta property="og:title" content="Cafe &amp; &quot;Mirror&quot; Shot &#39;26">
              <meta property="og:image" content="https://cdn.example.com/a.png?w=600&amp;q=80">
            </head></html>
            ''',
            200,
            headers: {'content-type': 'text/html'},
          );
        }
        if (request.url.toString() ==
            'https://cdn.example.com/a.png?w=600&q=80') {
          return http.Response.bytes(
            [9, 8, 7],
            200,
            headers: {'content-type': 'image/png'},
          );
        }
        return http.Response('not found', 404);
      });

      final service = HttpLinkPreviewService(
        client: client,
        mediaStorage: mediaStorage,
      );
      final result = await service.fetchPreview(
        Uri.parse('https://example.com/look'),
      );

      expect(result.state, InboxPreviewState.previewAvailable);
      expect(result.title, 'Cafe & "Mirror" Shot \'26');
      expect(result.localImagePath, isNotNull);
      expect(File(result.localImagePath!).existsSync(), isTrue);
    });

    test('HTTP 404 returns postUnavailable', () async {
      final client = MockClient((_) async => http.Response('Gone', 404));

      final service = HttpLinkPreviewService(
        client: client,
        mediaStorage: mediaStorage,
      );
      final result = await service.fetchPreview(
        Uri.parse('https://www.instagram.com/p/missing/'),
      );

      expect(result.state, InboxPreviewState.postUnavailable);
      expect(result.localImagePath, isNull);
    });

    test(
      'TikTok universal rehydration JSON extracts multi-image carousel',
      () async {
        final universalJson = jsonEncode({
          '__DEFAULT_SCOPE__': {
            'webapp.video-detail': {
              'itemInfo': {
                'itemStruct': {
                  'desc': 'Tokyo street pose',
                  'imagePost': {
                    'images': [
                      {
                        'imageURL': {
                          'urlList': ['https://cdn.example.com/slide1.jpg'],
                        },
                      },
                      {
                        'imageURL': {
                          'urlList': ['https://cdn.example.com/slide2.jpg'],
                        },
                      },
                    ],
                  },
                },
              },
            },
          },
        });

        final client = MockClient((request) async {
          if (request.url.host == 'www.tiktok.com' &&
              request.url.path == '/oembed') {
            return http.Response('blocked', 403);
          }
          if (request.url.toString() ==
              'https://www.tiktok.com/@user/photo/555') {
            return http.Response(
              '<html><head></head><body>'
              '<script id="__UNIVERSAL_DATA_FOR_REHYDRATION__" type="application/json">'
              '$universalJson'
              '</script></body></html>',
              200,
              headers: {'content-type': 'text/html'},
            );
          }
          if (request.url.toString() == 'https://cdn.example.com/slide1.jpg' ||
              request.url.toString() == 'https://cdn.example.com/slide2.jpg') {
            return http.Response.bytes(
              [1, 2, 3],
              200,
              headers: {'content-type': 'image/jpeg'},
            );
          }
          return http.Response('not found', 404);
        });

        final service = HttpLinkPreviewService(
          client: client,
          mediaStorage: mediaStorage,
        );
        final result = await service.fetchPreview(
          Uri.parse('https://www.tiktok.com/@user/photo/555'),
        );

        expect(result.state, InboxPreviewState.previewAvailable);
        expect(result.title, 'Tokyo street pose');
        expect(result.imagePaths, hasLength(2));
        expect(File(result.imagePaths[0]).existsSync(), isTrue);
        expect(File(result.imagePaths[1]).existsSync(), isTrue);
      },
    );

    test(
      'network error or HTML without meta tags returns previewUnavailable',
      () async {
        final failingClient = MockClient(
          (_) async => throw Exception('offline'),
        );
        final noMetaClient = MockClient(
          (_) async => http.Response('<html><body>plain</body></html>', 200),
        );

        final failResult = await HttpLinkPreviewService(
          client: failingClient,
          mediaStorage: mediaStorage,
        ).fetchPreview(Uri.parse('https://example.com/a'));
        expect(failResult.state, InboxPreviewState.previewUnavailable);

        final emptyResult = await HttpLinkPreviewService(
          client: noMetaClient,
          mediaStorage: mediaStorage,
        ).fetchPreview(Uri.parse('https://example.com/b'));
        expect(emptyResult.state, InboxPreviewState.previewUnavailable);
        expect(emptyResult.localImagePath, isNull);
      },
    );

    test('tiktok.com/t/ short link expands, strips tracking query, and parses SIGI_STATE with CDN Referer', () async {
      var oembedCalled = false;
      String? htmlRequestUrl;
      String? cdnReferer;

      final sigiJson = jsonEncode({
        'ItemModule': {
          '777': {
            'desc': 'Rooftop lookbook',
            'imagePost': {
              'images': [
                {
                  'imageURL': {
                    'urlList': ['https://cdn.example.com/sigi1.jpg'],
                  },
                },
              ],
            },
          },
        },
      });

      final client = MockClient((request) async {
        if (request.url.toString() == 'https://www.tiktok.com/t/ZTR9nDNWq/') {
          return http.Response(
            '',
            302,
            headers: {
              'location': 'https://www.tiktok.com/@creator/photo/777?_t=123&_r=1&sender_device=pc',
            },
          );
        }
        if (request.url.path == '/oembed') {
          oembedCalled = true;
          return http.Response('unexpected', 400);
        }
        if (request.url.path == '/@creator/photo/777') {
          htmlRequestUrl = request.url.toString();
          return http.Response(
            '<html><body><script id="SIGI_STATE">$sigiJson</script></body></html>',
            200,
            headers: {'content-type': 'text/html'},
          );
        }
        if (request.url.toString() == 'https://cdn.example.com/sigi1.jpg') {
          cdnReferer = request.headers['Referer'];
          return http.Response.bytes(
            [1, 2, 3, 4],
            200,
            headers: {'content-type': 'image/jpeg'},
          );
        }
        return http.Response('not found', 404);
      });

      final service = HttpLinkPreviewService(
        client: client,
        mediaStorage: mediaStorage,
      );
      final result = await service.fetchPreview(
        Uri.parse('https://www.tiktok.com/t/ZTR9nDNWq/'),
      );

      expect(oembedCalled, isFalse);
      expect(htmlRequestUrl, 'https://www.tiktok.com/@creator/photo/777');
      expect(cdnReferer, 'https://www.tiktok.com/');
      expect(result.state, InboxPreviewState.previewAvailable);
      expect(result.title, 'Rooftop lookbook');
      expect(result.imagePaths, hasLength(1));
    });

    test(
      'rejects HTML error page returned with HTTP 200 on image CDN URL',
      () async {
        final client = MockClient((request) async {
          if (request.url.toString() == 'https://example.com/post') {
            return http.Response(
              '<meta property="og:image" content="https://cdn.example.com/blocked.jpg">',
              200,
            );
          }
          if (request.url.toString() == 'https://cdn.example.com/blocked.jpg') {
            return http.Response(
              '<html><body>Blocked</body></html>',
              200,
              headers: {'content-type': 'text/html; charset=utf-8'},
            );
          }
          return http.Response('not found', 404);
        });

        final result = await HttpLinkPreviewService(
          client: client,
          mediaStorage: mediaStorage,
        ).fetchPreview(Uri.parse('https://example.com/post'));

        expect(result.state, InboxPreviewState.previewUnavailable);
        expect(result.imagePaths, isEmpty);
      },
    );
  });
}
