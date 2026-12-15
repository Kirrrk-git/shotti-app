import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shotti_app/features/auth/presentation/account_scope_provider.dart';

const String kDefaultPhotosFolderId = 'default_photos';
const String kDefaultDiscoverFolderId = 'default_discover';
const String kDefaultLinksFolderId = 'default_links';

/// Pastel color swatches user-created folders can adopt for visual recognition.
/// `null` restores crisp neutral white / frosted mist.
const List<int?> kVaultFolderColors = <int?>[
  null,
  0xFFFBD0DB,
  0xFFD5DDFC,
  0xFFD2F1E4,
  0xFFFFE7B8,
  0xFFE6D9FA,
  0xFFFFDBC7,
  0xFFDDE3EC,
];

bool isDefaultVaultFolderId(String folderId) =>
    folderId == kDefaultPhotosFolderId ||
    folderId == kDefaultDiscoverFolderId ||
    folderId == kDefaultLinksFolderId;

/// Custom user-created folder inside Vault -> Your References.
@immutable
class VaultFolder {
  const VaultFolder({
    required this.id,
    required this.name,
    required this.createdAt,
    this.itemKeys = const <String>[],
    this.colorValue,
  });

  final String id;
  final String name;
  final DateTime createdAt;
  final List<String> itemKeys;
  final int? colorValue;

  VaultFolder copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    List<String>? itemKeys,
    int? colorValue,
    bool clearColor = false,
  }) {
    return VaultFolder(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      itemKeys: itemKeys ?? this.itemKeys,
      colorValue: clearColor ? null : (colorValue ?? this.colorValue),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toIso8601String(),
    'itemKeys': itemKeys,
    if (colorValue != null) 'colorValue': colorValue,
  };

  factory VaultFolder.fromJson(Map<String, dynamic> map) {
    final rawKeys = map['itemKeys'] as List<dynamic>? ?? const [];
    return VaultFolder(
      id: map['id']! as String,
      name: map['name']! as String,
      createdAt: DateTime.parse(map['createdAt']! as String),
      itemKeys: rawKeys.whereType<String>().toList(growable: false),
      colorValue: map['colorValue'] as int?,
    );
  }
}

/// Persists custom user-named reference folders per account using SharedPreferences.
class VaultFoldersNotifier extends Notifier<List<VaultFolder>> {
  static const String _storagePrefix = 'shotti_vault_folders_v2_';

  String _activeScope = kGuestAccountScope;

  @override
  List<VaultFolder> build() {
    final scope = ref.watch(activeAccountScopeProvider);
    _activeScope = scope;
    unawaited(_hydrate(scope));
    return const <VaultFolder>[];
  }

  String _keyFor(String scope) => '$_storagePrefix$scope';

  Future<void> _hydrate(String scope) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyFor(scope));
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      final loaded = decoded
          .whereType<Map<String, dynamic>>()
          .map(VaultFolder.fromJson)
          .toList(growable: false);
      if (ref.mounted &&
          _activeScope == scope &&
          loaded.isNotEmpty &&
          state.isEmpty) {
        state = loaded;
      }
    } catch (_) {}
  }

  Future<void> _persist(List<VaultFolder> next) async {
    final scope = _activeScope;
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _activeScope != scope) return;
      await prefs.setString(
        _keyFor(scope),
        jsonEncode(next.map((f) => f.toJson()).toList(growable: false)),
      );
    } catch (_) {}
  }

  Future<VaultFolder> createFolder(String rawName, {int? colorValue}) async {
    final trimmed = rawName.trim().isEmpty ? 'Untitled Folder' : rawName.trim();
    final folder = VaultFolder(
      id: 'folder_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      createdAt: DateTime.now(),
      colorValue: colorValue,
    );
    await _persist([folder, ...state]);
    return folder;
  }

  Future<void> renameFolder(String folderId, String newName) async {
    if (isDefaultVaultFolderId(folderId)) return;
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final next = state
        .map((f) => f.id == folderId ? f.copyWith(name: trimmed) : f)
        .toList(growable: false);
    await _persist(next);
  }

  Future<void> updateFolderColor(String folderId, int? colorValue) async {
    if (isDefaultVaultFolderId(folderId)) return;
    final next = state
        .map(
          (f) => f.id == folderId
              ? f.copyWith(
                  colorValue: colorValue,
                  clearColor: colorValue == null,
                )
              : f,
        )
        .toList(growable: false);
    await _persist(next);
  }

  Future<void> reorderFolders(
    String draggedFolderId,
    String targetFolderId,
  ) async {
    if (draggedFolderId == targetFolderId ||
        isDefaultVaultFolderId(draggedFolderId) ||
        isDefaultVaultFolderId(targetFolderId)) {
      return;
    }
    final list = List<VaultFolder>.from(state);
    final oldIdx = list.indexWhere((f) => f.id == draggedFolderId);
    final newIdx = list.indexWhere((f) => f.id == targetFolderId);
    if (oldIdx < 0 || newIdx < 0 || oldIdx == newIdx) return;
    final moved = list.removeAt(oldIdx);
    list.insert(newIdx, moved);
    await _persist(list);
  }

  Future<void> deleteFolder(String folderId) async {
    if (isDefaultVaultFolderId(folderId)) return;
    final next = state.where((f) => f.id != folderId).toList(growable: false);
    await _persist(next);
  }

  Future<void> addItemsToFolder(String folderId, Iterable<String> keys) async {
    final targetKeys = keys.toSet();
    if (targetKeys.isEmpty) return;
    final next = state
        .map((f) {
          if (f.id != folderId) return f;
          final merged = <String>{...f.itemKeys, ...targetKeys};
          return f.copyWith(itemKeys: merged.toList(growable: false));
        })
        .toList(growable: false);
    await _persist(next);
  }

  Future<void> removeItemsFromFolder(
    String folderId,
    Iterable<String> keys,
  ) async {
    final removeSet = keys.toSet();
    if (removeSet.isEmpty) return;
    final next = state
        .map((f) {
          if (f.id != folderId) return f;
          final kept = f.itemKeys
              .where((k) => !removeSet.contains(k))
              .toList(growable: false);
          return f.copyWith(itemKeys: kept);
        })
        .toList(growable: false);
    await _persist(next);
  }
}

final vaultFoldersProvider =
    NotifierProvider<VaultFoldersNotifier, List<VaultFolder>>(
      VaultFoldersNotifier.new,
    );

/// Persists optional pastel colors for default Vault folders per account.
class DefaultFolderColorsNotifier extends Notifier<Map<String, int>> {
  static const String _storagePrefix = 'shotti_default_folder_colors_v2_';

  String _activeScope = kGuestAccountScope;

  @override
  Map<String, int> build() {
    final scope = ref.watch(activeAccountScopeProvider);
    _activeScope = scope;
    unawaited(_hydrate(scope));
    return const <String, int>{};
  }

  String _keyFor(String scope) => '$_storagePrefix$scope';

  Future<void> _hydrate(String scope) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyFor(scope));
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final Map<String, int> loaded = <String, int>{};
      decoded.forEach((key, value) {
        if (value is int && isDefaultVaultFolderId(key)) {
          loaded[key] = value;
        }
      });
      if (ref.mounted &&
          _activeScope == scope &&
          loaded.isNotEmpty &&
          state.isEmpty) {
        state = Map.unmodifiable(loaded);
      }
    } catch (_) {}
  }

  Future<void> setColor(String folderId, int? colorValue) async {
    if (!isDefaultVaultFolderId(folderId)) return;
    final scope = _activeScope;
    final next = Map<String, int>.from(state);
    if (colorValue == null) {
      next.remove(folderId);
    } else {
      next[folderId] = colorValue;
    }
    state = Map.unmodifiable(next);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _activeScope != scope) return;
      await prefs.setString(_keyFor(scope), jsonEncode(next));
    } catch (_) {}
  }
}

final defaultFolderColorsProvider =
    NotifierProvider<DefaultFolderColorsNotifier, Map<String, int>>(
      DefaultFolderColorsNotifier.new,
    );
