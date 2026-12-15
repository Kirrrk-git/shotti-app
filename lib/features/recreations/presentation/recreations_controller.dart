import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shotti_app/core/logging/app_logger.dart';
import 'package:shotti_app/features/auth/presentation/account_scope_provider.dart';
import 'package:shotti_app/features/camera/domain/overlay_transform.dart';
import 'package:shotti_app/features/camera/domain/reference_image.dart';
import 'package:shotti_app/features/recreations/data/cloudinary_media_storage_service.dart';
import 'package:shotti_app/features/recreations/data/sqlite_recreation_repository.dart';
import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';
import 'package:shotti_app/features/recreations/domain/recreation_repository.dart';

/// Provider for the account-scoped [RecreationRepository] implementation.
final recreationRepositoryProvider = Provider<RecreationRepository>((ref) {
  final scope = ref.watch(activeAccountScopeProvider);
  return SqliteRecreationRepository(ownerUid: scope);
});

/// Async notifier managing the active account's local recreation pairs.
class RecreationsNotifier extends AsyncNotifier<List<RecreationPair>> {
  @override
  FutureOr<List<RecreationPair>> build() async {
    ref.watch(activeAccountScopeProvider);
    final repository = ref.watch(recreationRepositoryProvider);
    return repository.getRecentRecreations();
  }

  /// Saves a newly captured recreation paired with its active reference and overlay setup.
  Future<RecreationPair> saveRecreation({
    required String capturedPath,
    required ReferenceImage reference,
    required OverlayTransform overlayTransform,
    bool referenceCoverFill = true,
    String? notes,
  }) async {
    final repository = ref.read(recreationRepositoryProvider);
    final randomSuffix = Random().nextInt(9000) + 1000;
    final id = 'rec_${DateTime.now().millisecondsSinceEpoch}_$randomSuffix';

    final pair = RecreationPair(
      id: id,
      referenceId: reference.id,
      referenceImagePath: reference.filePath,
      recreationImagePath: capturedPath,
      createdAt: DateTime.now(),
      referenceTitle: reference.title,
      overlayOpacity: overlayTransform.opacity,
      overlayScale: overlayTransform.scale,
      overlayDx: overlayTransform.normalizedOffset.dx,
      overlayDy: overlayTransform.normalizedOffset.dy,
      isFlippedHorizontally: overlayTransform.isFlippedHorizontally,
      overlayDisplayMode: overlayTransform.displayMode,
      referenceCoverFill: referenceCoverFill,
      notes: notes,
    );

    state = const AsyncValue.loading();
    try {
      await repository.saveRecreation(pair);
      final updatedList = await repository.getRecentRecreations();
      state = AsyncValue.data(updatedList);
      AppLogger.i(
        'Recreation saved and state updated: $id',
        component: 'RecreationsNotifier',
      );
      return pair;
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }

  /// Deletes a recreation pair and updates the local state.
  Future<void> deleteRecreation(String id) async {
    final repository = ref.read(recreationRepositoryProvider);
    try {
      await repository.deleteRecreation(id);
      final current = state.value ?? [];
      state = AsyncValue.data(current.where((item) => item.id != id).toList());
      AppLogger.i(
        'Deleted recreation $id from state',
        component: 'RecreationsNotifier',
      );
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to delete recreation: $error',
        component: 'RecreationsNotifier',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Uploads a recreation photo to Cloudinary and updates the local record with its secure URL.
  Future<String> backupRecreationToCloud(String recreationId) async {
    final repository = ref.read(recreationRepositoryProvider);
    final cloudStorage = ref.read(cloudMediaStorageServiceProvider);

    final pair = await repository.getRecreationById(recreationId);
    if (pair == null) {
      throw StateError('Recreation pair $recreationId not found.');
    }

    try {
      final cloudUrl = await cloudStorage.uploadImage(
        filePath: pair.recreationImagePath,
        folder: 'shotti_photos',
      );

      final updatedPair = pair.copyWith(cloudRecreationUrl: cloudUrl);
      await repository.saveRecreation(updatedPair);

      final current = state.value ?? [];
      state = AsyncValue.data(
        current
            .map((item) => item.id == recreationId ? updatedPair : item)
            .toList(),
      );

      AppLogger.i(
        'Recreation $recreationId backed up to Cloudinary: $cloudUrl',
        component: 'RecreationsNotifier',
      );
      return cloudUrl;
    } catch (error, stackTrace) {
      AppLogger.e(
        'Failed to backup recreation to Cloudinary: $error',
        component: 'RecreationsNotifier',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Manually refreshes the recreation list from storage.
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(recreationRepositoryProvider);
      return repository.getRecentRecreations();
    });
  }
}

/// Riverpod provider for the recreations list state notifier.
final recreationsControllerProvider =
    AsyncNotifierProvider<RecreationsNotifier, List<RecreationPair>>(
      RecreationsNotifier.new,
    );
