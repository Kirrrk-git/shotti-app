import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shotti_app/features/camera/presentation/camera_controller.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';
import 'package:shotti_app/features/inbox/presentation/reference_inbox_controller.dart';

/// Icon per source platform (generic glyphs, not brand marks).
IconData platformIcon(SharedPlatform platform) => switch (platform) {
  SharedPlatform.tiktok => Icons.music_note_rounded,
  SharedPlatform.instagram => Icons.photo_camera_outlined,
  SharedPlatform.facebook => Icons.groups_outlined,
  SharedPlatform.web => Icons.language_rounded,
};

/// Loads an inbox image as the active camera reference. Returns false when the
/// entry has no image or the file has gone missing (caller shows feedback).
Future<bool> loadInboxReferenceIntoCamera({
  required CameraNotifier camera,
  required InboxReference item,
}) async {
  final path = item.imagePath;
  if (path == null || path.isEmpty) return false;
  return camera.setReferenceFromFile(
    path,
    id: item.id,
    title: item.displayTitle,
  );
}

/// Lets the user attach a photo or screenshot to a URL bookmark. The picked
/// file is copied into app storage by the repository.
Future<InboxReference?> pickAndAttachPhoto({
  required ReferenceInboxNotifier inbox,
  required InboxReference item,
  ImagePicker? picker,
}) async {
  final picked = await (picker ?? ImagePicker()).pickImage(
    source: ImageSource.gallery,
  );
  if (picked == null) return null;
  return inbox.attachImage(item.id, picked.path);
}
