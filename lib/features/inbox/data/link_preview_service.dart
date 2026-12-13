import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/domain/shared_url_parser.dart';
import 'package:shotti_app/features/recreations/data/local_media_storage.dart';

/// Result of a best-effort local-first public link preview fetch.
@immutable
class LinkPreviewResult {
  LinkPreviewResult({
    required this.state,
    String? localImagePath,
    List<String>? imagePaths,
    this.title,
  }) : imagePaths = List.unmodifiable(
         imagePaths ??
             (localImagePath != null ? <String>[localImagePath] : const []),
       );

  const LinkPreviewResult.unavailable({this.title})
    : state = InboxPreviewState.previewUnavailable,
      imagePaths = const [];

  final InboxPreviewState state;
  final List<String> imagePaths;
  final String? title;

  String? get localImagePath => imagePaths.isNotEmpty ? imagePaths.first : null;
}

/// Fetches public image(s) and title metadata for shared URL bookmarks and
/// caches any downloaded images locally for offline use.
abstract class LinkPreviewService {
  Future<LinkPreviewResult> fetchPreview(Uri url);
}

class HttpLinkPreviewService implements LinkPreviewService {
  HttpLinkPreviewService({this.client, BaseLocalMediaStorage? mediaStorage})
    : _mediaStorage =
          mediaStorage ?? const LocalMediaStorage(folderName: 'inbox');

  static const Duration _requestTimeout = Duration(seconds: 7);
  static const int _maxHtmlBytes = 512 * 1024;
  static const int _maxImageBytes = 5 * 1024 * 1024;
  static const int _maxImagesPerPost = 6;
  static const String _userAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/125.0 Mobile Safari/537.36';
  static const String _desktopUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36';
  static const String _acceptLanguage = 'en-US,en;q=0.9';

  static final RegExp _metaTagPattern = RegExp(
    r'<meta\b[^>]*>',
    caseSensitive: false,
  );
  static final RegExp _attrPattern = RegExp(
    r'''([a-zA-Z_:.-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')''',
  );
  static final RegExp _tiktokUniversalDataPattern = RegExp(
    r'<script[^>]*id="__UNIVERSAL_DATA_FOR_REHYDRATION__"[^>]*>([\s\S]*?)</script>',
    caseSensitive: false,
  );
  static final RegExp _tiktokSigiStatePattern = RegExp(
    r'<script[^>]*id="SIGI_STATE"[^>]*>([\s\S]*?)</script>',
    caseSensitive: false,
  );
  static final RegExp _jsonLdPattern = RegExp(
    r'<script[^>]*type=["\x27]application/ld\+json["\x27][^>]*>([\s\S]*?)</script>',
    caseSensitive: false,
  );
  static const Set<String> _trackingQueryKeys = {
    '_t',
    '_r',
    'sender_device',
    'is_from_webapp',
    'is_copy_url',
    'u_code',
    'share_item_id',
    'share_app_id',
    'checksum',
    'tt_from',
    'igsh',
    'igshid',
  };

  final http.Client? client;
  final BaseLocalMediaStorage _mediaStorage;

  @override
  Future<LinkPreviewResult> fetchPreview(Uri url) async {
    if (url.scheme != 'http' && url.scheme != 'https') {
      return const LinkPreviewResult.unavailable();
    }

    final ownsClient = client == null;
    final activeClient = client ?? http.Client();
    try {
      String? title;
      final candidateUris = <Uri>[];
      final seenUrls = <String>{};

      void addCandidate(Uri? uri) {
        if (uri == null) return;
        final key = uri.toString();
        if (seenUrls.add(key)) candidateUris.add(uri);
      }

      final isTikTok =
          SharedUrlParser.detectPlatform(url) == SharedPlatform.tiktok;
      final resolvedUrl = isTikTok
          ? await _resolveTikTokShortUrl(activeClient, url)
          : url;
      final targetUrl = _stripTrackingParams(resolvedUrl);

      // Parse HTML first so high-resolution carousel slides and originCover
      // come ahead of lower-res oEmbed thumbnails.
      final htmlProbe = await _fetchHtmlMetadata(
        activeClient,
        targetUrl,
        isTikTok: isTikTok,
      );
      if (htmlProbe.isUnavailable && !isTikTok) {
        return LinkPreviewResult(state: InboxPreviewState.postUnavailable);
      }
      title ??= htmlProbe.title;
      for (final uri in htmlProbe.imageUris) {
        addCandidate(uri);
      }

      // TikTok oEmbed rejects /photo/ slideshows with HTTP 400; only query
      // oEmbed on video/short URLs when HTML metadata alone isn't enough.
      final isPhotoRoute = targetUrl.pathSegments.contains('photo');
      if (isTikTok &&
          !isPhotoRoute &&
          (candidateUris.isEmpty || title == null)) {
        final oembed = await _fetchTikTokOembed(activeClient, targetUrl);
        if (oembed.isUnavailable && candidateUris.isEmpty) {
          return LinkPreviewResult(state: InboxPreviewState.postUnavailable);
        }
        title ??= oembed.title;
        for (final uri in oembed.imageUris) {
          addCandidate(uri);
        }
      } else if (htmlProbe.isUnavailable && candidateUris.isEmpty) {
        return LinkPreviewResult(state: InboxPreviewState.postUnavailable);
      }

      if (candidateUris.isEmpty) {
        return LinkPreviewResult.unavailable(title: title);
      }

      final refererOrigin = '${targetUrl.scheme}://${targetUrl.host}/';
      final storedPaths = <String>[];
      for (final imageUri in candidateUris.take(_maxImagesPerPost)) {
        final path = await _downloadAndPersistImage(
          activeClient,
          imageUri,
          refererOrigin: refererOrigin,
        );
        if (path != null) storedPaths.add(path);
      }

      if (storedPaths.isEmpty) {
        return LinkPreviewResult.unavailable(title: title);
      }

      return LinkPreviewResult(
        state: InboxPreviewState.previewAvailable,
        imagePaths: storedPaths,
        title: title,
      );
    } catch (error) {
      AppLogger.w(
        'Link preview fetch failed for $url: $error',
        component: 'LinkPreviewService',
      );
      return const LinkPreviewResult.unavailable();
    } finally {
      if (ownsClient) activeClient.close();
    }
  }

  bool _isTikTokShortUrl(Uri url) {
    final host = url.host.toLowerCase();
    if (host == 'vt.tiktok.com' || host == 'vm.tiktok.com') return true;
    if (host == 'tiktok.com' || host.endsWith('.tiktok.com')) {
      final path = url.path.toLowerCase();
      return path.startsWith('/t/') || path.startsWith('/v/');
    }
    return false;
  }

  Uri _stripTrackingParams(Uri url) {
    if (url.queryParameters.isEmpty) return url;
    final filtered = Map<String, String>.from(url.queryParameters)
      ..removeWhere((key, _) => _trackingQueryKeys.contains(key.toLowerCase()));
    if (filtered.length == url.queryParameters.length) return url;
    if (filtered.isEmpty) {
      return Uri(
        scheme: url.scheme,
        userInfo: url.userInfo,
        host: url.host,
        port: url.hasPort ? url.port : null,
        path: url.path,
        fragment: url.hasFragment ? url.fragment : null,
      );
    }
    return url.replace(queryParameters: filtered);
  }

  Future<Uri> _resolveTikTokShortUrl(http.Client client, Uri url) async {
    if (!_isTikTokShortUrl(url)) return url;
    var current = url;
    try {
      for (var hop = 0; hop < 5; hop++) {
        final request = http.Request('GET', current)
          ..followRedirects = false
          ..headers['User-Agent'] = _userAgent
          ..headers['Accept-Language'] = _acceptLanguage;
        final response = await client.send(request).timeout(_requestTimeout);
        await response.stream.drain<void>();

        final location = response.headers['location'];
        if (response.statusCode >= 300 &&
            response.statusCode < 400 &&
            location != null &&
            location.trim().isNotEmpty) {
          final next = current.resolve(location.trim());
          if (next.scheme == 'http' || next.scheme == 'https') {
            current = next;
            if (!_isTikTokShortUrl(current)) return current;
            continue;
          }
        }
        final resolved = response.request?.url;
        if (resolved != null &&
            (resolved.scheme == 'http' || resolved.scheme == 'https')) {
          return resolved;
        }
        break;
      }
    } catch (_) {
      // Keep the farthest resolved URL if redirect lookup fails.
    }
    return current;
  }

  Future<_MetadataProbe> _fetchTikTokOembed(
    http.Client client,
    Uri targetUrl,
  ) async {
    try {
      final endpoint = Uri.parse(
        'https://www.tiktok.com/oembed?url=${Uri.encodeQueryComponent(targetUrl.toString())}',
      );
      final response = await client
          .get(endpoint, headers: const {'User-Agent': _userAgent})
          .timeout(_requestTimeout);
      if (response.statusCode == 404 || response.statusCode == 410) {
        return const _MetadataProbe.unavailable();
      }
      if (response.statusCode != 200) return const _MetadataProbe.empty();

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return const _MetadataProbe.empty();

      final title = _cleanText(decoded['title'] as String?);
      final thumbUri = _parseSafeHttpsUri(decoded['thumbnail_url'] as String?);
      return _MetadataProbe(
        title: title,
        imageUris: thumbUri != null ? [thumbUri] : const [],
      );
    } catch (_) {
      return const _MetadataProbe.empty();
    }
  }

  Future<_MetadataProbe> _fetchHtmlMetadata(
    http.Client client,
    Uri url, {
    required bool isTikTok,
  }) async {
    try {
      final request = http.Request('GET', url)
        ..headers['User-Agent'] = _desktopUserAgent
        ..headers['Accept-Language'] = _acceptLanguage
        ..headers['Accept'] = 'text/html,application/xhtml+xml';
      final response = await client.send(request).timeout(_requestTimeout);
      if (response.statusCode == 404 || response.statusCode == 410) {
        await response.stream.drain<void>();
        return const _MetadataProbe.unavailable();
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.stream.drain<void>();
        return const _MetadataProbe.empty();
      }

      final bytes = await _readBoundedBytes(response.stream, _maxHtmlBytes);
      if (bytes == null) return const _MetadataProbe.empty();

      final html = utf8.decode(bytes, allowMalformed: true);
      final og = _extractMetaTags(html);
      final jsonLd = _extractJsonLdImages(html);
      final tiktok = isTikTok
          ? _extractTikTokRehydration(html)
          : const _MetadataProbe.empty();

      final combinedUris = <Uri>[
        ...tiktok.imageUris,
        ...jsonLd.imageUris,
        ...og.imageUris,
      ];
      return _MetadataProbe(
        title: tiktok.title ?? jsonLd.title ?? og.title,
        imageUris: combinedUris,
      );
    } catch (_) {
      return const _MetadataProbe.empty();
    }
  }

  _MetadataProbe _extractJsonLdImages(String html) {
    final uris = <Uri>[];
    String? title;

    void collectImage(Object? raw) {
      if (uris.length >= _maxImagesPerPost || raw == null) return;
      if (raw is String) {
        final parsed = _parseSafeHttpsUri(raw);
        if (parsed != null) uris.add(parsed);
      } else if (raw is List) {
        for (final entry in raw) {
          collectImage(entry);
        }
      } else if (raw is Map) {
        collectImage(raw['url'] ?? raw['contentUrl']);
      }
    }

    for (final match in _jsonLdPattern.allMatches(html)) {
      if (uris.length >= _maxImagesPerPost) break;
      try {
        final decoded = jsonDecode(match.group(1)!);
        final items = decoded is List ? decoded : [decoded];
        for (final item in items) {
          if (item is! Map) continue;
          title ??= _cleanText((item['headline'] ?? item['name']) as String?);
          collectImage(item['image']);
        }
      } catch (_) {}
    }
    return _MetadataProbe(title: title, imageUris: uris);
  }

  _MetadataProbe _extractTikTokRehydration(String html) {
    final patterns = [_tiktokUniversalDataPattern, _tiktokSigiStatePattern];
    final foundUris = <Uri>[];
    String? title;

    for (final pattern in patterns) {
      if (foundUris.length >= _maxImagesPerPost) break;
      final match = pattern.firstMatch(html);
      if (match == null) continue;
      try {
        final decoded = jsonDecode(match.group(1)!);
        _walkTikTokEmbeddedJson(
          decoded,
          foundUris,
          onTitle: (value) => title ??= value,
        );
      } catch (_) {}
    }

    return _MetadataProbe(title: title, imageUris: foundUris);
  }

  void _walkTikTokEmbeddedJson(
    Object? node,
    List<Uri> foundUris, {
    required void Function(String title) onTitle,
  }) {
    if (foundUris.length >= _maxImagesPerPost) return;
    if (node is Map) {
      final desc = node['desc'];
      if (desc is String && desc.trim().isNotEmpty) {
        final cleaned = _cleanText(desc);
        if (cleaned != null) onTitle(cleaned);
      }

      final imagePost = node['imagePost'];
      if (imagePost is Map && imagePost['images'] is List) {
        for (final item in imagePost['images'] as List) {
          if (foundUris.length >= _maxImagesPerPost) break;
          if (item is Map) {
            final urlObj = item['imageURL'] ?? item['displayImage'];
            if (urlObj is Map && urlObj['urlList'] is List) {
              for (final candidate in urlObj['urlList'] as List) {
                final uri = _parseSafeHttpsUri(candidate as String?);
                if (uri != null) {
                  foundUris.add(uri);
                  break;
                }
              }
            }
          }
        }
      }

      final video = node['video'];
      if (foundUris.isEmpty && video is Map) {
        final cover = _parseSafeHttpsUri(
          (video['originCover'] ?? video['cover']) as String?,
        );
        if (cover != null) foundUris.add(cover);
      }

      for (final value in node.values) {
        if (foundUris.length >= _maxImagesPerPost) break;
        if (value is Map || value is List) {
          _walkTikTokEmbeddedJson(value, foundUris, onTitle: onTitle);
        }
      }
    } else if (node is List) {
      for (final item in node) {
        if (foundUris.length >= _maxImagesPerPost) break;
        if (item is Map || item is List) {
          _walkTikTokEmbeddedJson(item, foundUris, onTitle: onTitle);
        }
      }
    }
  }

  _MetadataProbe _extractMetaTags(String html) {
    final ogImages = <Uri>[];
    final twitterImages = <Uri>[];
    String? ogTitle;

    void addMetaImage(List<Uri> target, String raw) {
      if (target.length >= _maxImagesPerPost) return;
      final uri = _parseSafeHttpsUri(_decodeHtmlEntities(raw.trim()));
      if (uri != null && !target.contains(uri)) target.add(uri);
    }

    for (final match in _metaTagPattern.allMatches(html)) {
      final tag = match.group(0)!;
      final attrs = <String, String>{};
      for (final attrMatch in _attrPattern.allMatches(tag)) {
        final key = attrMatch.group(1)!.toLowerCase();
        final value = attrMatch.group(2) ?? attrMatch.group(3) ?? '';
        attrs[key] = value;
      }

      final content = attrs['content'];
      if (content == null || content.trim().isEmpty) continue;
      final prop = (attrs['property'] ?? attrs['name'] ?? '').toLowerCase();

      if (prop == 'og:image' || prop == 'og:image:secure_url') {
        addMetaImage(ogImages, content);
      } else if (prop == 'twitter:image' || prop == 'twitter:image:src') {
        addMetaImage(twitterImages, content);
      } else if (prop == 'og:title' || prop == 'twitter:title') {
        ogTitle ??= _cleanText(_decodeHtmlEntities(content));
      }
    }

    return _MetadataProbe(
      title: ogTitle,
      imageUris: ogImages.isNotEmpty ? ogImages : twitterImages,
    );
  }

  Future<String?> _downloadAndPersistImage(
    http.Client client,
    Uri imageUri, {
    required String refererOrigin,
  }) async {
    final request = http.Request('GET', imageUri)
      ..headers['User-Agent'] = _desktopUserAgent
      ..headers['Accept'] = 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8'
      ..headers['Referer'] = refererOrigin;
    final response = await client.send(request).timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await response.stream.drain<void>();
      return null;
    }

    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (contentType.isNotEmpty &&
        (contentType.contains('text/html') ||
            contentType.contains('application/json') ||
            contentType.contains('text/plain'))) {
      await response.stream.drain<void>();
      return null;
    }

    final contentLength = response.contentLength;
    if (contentLength != null && contentLength > _maxImageBytes) {
      await response.stream.drain<void>();
      return null;
    }

    final bytes = await _readBoundedBytes(
      response.stream,
      _maxImageBytes,
      rejectOnOverflow: true,
    );
    if (bytes == null || bytes.isEmpty) return null;

    final ext = _extensionForImage(contentType, imageUri.path);
    final tempDir = await Directory.systemTemp.createTemp('shotti_preview_');
    final tempFile = File('${tempDir.path}/preview$ext');
    try {
      await tempFile.writeAsBytes(bytes, flush: true);
      return await _mediaStorage.persistMediaFile(
        tempFile.path,
        prefix: 'preview',
      );
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  }

  Future<List<int>?> _readBoundedBytes(
    Stream<List<int>> stream,
    int limit, {
    bool rejectOnOverflow = false,
  }) async {
    final builder = BytesBuilder(copy: false);
    final completer = Completer<List<int>?>();
    late final StreamSubscription<List<int>> sub;

    sub = stream.listen(
      (chunk) {
        if (builder.length + chunk.length > limit) {
          if (rejectOnOverflow) {
            if (!completer.isCompleted) completer.complete(null);
          } else {
            final remaining = limit - builder.length;
            if (remaining > 0) builder.add(chunk.sublist(0, remaining));
            if (!completer.isCompleted) completer.complete(builder.takeBytes());
          }
          unawaited(sub.cancel());
          return;
        }
        builder.add(chunk);
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete(builder.takeBytes());
      },
      onError: (Object _) {
        if (!completer.isCompleted) completer.complete(null);
      },
      cancelOnError: true,
    );

    return completer.future.timeout(
      _requestTimeout,
      onTimeout: () {
        unawaited(sub.cancel());
        return null;
      },
    );
  }

  Uri? _parseSafeHttpsUri(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) return null;
    if (uri.scheme != 'https') return null;
    return uri;
  }

  String? _cleanText(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    return trimmed.isEmpty ? null : trimmed;
  }

  String _decodeHtmlEntities(String input) {
    return input
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&#x27;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
  }

  String _extensionForImage(String contentType, String path) {
    if (contentType.contains('png')) return '.png';
    if (contentType.contains('webp')) return '.webp';
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return '.png';
    if (lower.endsWith('.webp')) return '.webp';
    return '.jpg';
  }
}

class _MetadataProbe {
  const _MetadataProbe({this.title, this.imageUris = const []})
    : isUnavailable = false;

  const _MetadataProbe.empty()
    : title = null,
      imageUris = const [],
      isUnavailable = false;

  const _MetadataProbe.unavailable()
    : title = null,
      imageUris = const [],
      isUnavailable = true;

  final String? title;
  final List<Uri> imageUris;
  final bool isUnavailable;
}
