import 'dart:async';

import 'package:flutter/services.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';

/// Source of content shared into Shotti from other apps.
abstract class ShareIntentSource {
  /// Share that launched the app (consumed once), or null for a normal launch.
  Future<SharedPayload?> getInitialShare();

  /// Shares delivered while the app is already running.
  Stream<SharedPayload> get shares;

  /// Opens a saved `http(s)` reference URL in its source app or browser.
  Future<bool> openExternalUrl(String url);
}

/// Android `ACTION_SEND` bridge (`MainActivity.kt`). iOS Share Extension is
/// tracked separately; unsupported platforms simply report no shares.
class MethodChannelShareIntentSource implements ShareIntentSource {
  MethodChannelShareIntentSource() {
    _channel.setMethodCallHandler(_handleCall);
  }

  static const MethodChannel _channel = MethodChannel('shotti/share_intent');

  final StreamController<SharedPayload> _controller =
      StreamController<SharedPayload>.broadcast();

  Future<void> _handleCall(MethodCall call) async {
    if (call.method != 'onShare') return;
    final args = call.arguments;
    if (args is! Map) return;
    final payload = SharedPayload.fromMap(args);
    if (!payload.isEmpty) _controller.add(payload);
  }

  @override
  Stream<SharedPayload> get shares => _controller.stream;

  @override
  Future<SharedPayload?> getInitialShare() async {
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getInitialShare',
      );
      if (result == null) return null;
      final payload = SharedPayload.fromMap(result);
      return payload.isEmpty ? null : payload;
    } on MissingPluginException {
      return null; // Platform without a share bridge (tests, desktop, iOS).
    } on PlatformException catch (error) {
      AppLogger.w(
        'Initial share read failed: ${error.message}',
        component: 'ShareIntentSource',
      );
      return null;
    }
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    try {
      final opened = await _channel.invokeMethod<bool>('openUrl', {'url': url});
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      AppLogger.w(
        'Open URL failed: ${error.message}',
        component: 'ShareIntentSource',
      );
      return false;
    }
  }
}
