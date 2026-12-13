import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/features/inbox/domain/inbox_reference.dart';

/// Per-entry actions for the Ready to Shoot strip.
enum InboxItemAction {
  openPost,
  shoot,
  attach,
  removeAttachment,
  copyLink,
  delete,
}

class InboxItemActionsSheet extends StatelessWidget {
  const InboxItemActionsSheet({super.key, required this.item});

  final InboxReference item;

  static Future<InboxItemAction?> show(
    BuildContext context,
    InboxReference item,
  ) {
    return showModalBottomSheet<InboxItemAction>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => InboxItemActionsSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUrl = item.kind == InboxItemKind.url;

    Widget action(
      InboxItemAction value,
      IconData icon,
      String label, {
      Color? color,
    }) {
      return ListTile(
        key: Key('inbox_action_${value.name}'),
        minVerticalPadding: 12,
        leading: Icon(icon, color: color ?? AppColors.textPrimary),
        title: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: color ?? AppColors.textPrimary,
          ),
        ),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.of(context).pop(value);
        },
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                item.displayTitle,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            if (isUrl && item.sourceUrl != null)
              action(
                InboxItemAction.openPost,
                Icons.open_in_new_rounded,
                'Open original post',
              ),
            if (item.isShootable)
              action(
                InboxItemAction.shoot,
                Icons.camera_alt_outlined,
                'Shoot this reference',
              ),
            if (isUrl)
              action(
                InboxItemAction.attach,
                Icons.add_photo_alternate_outlined,
                item.hasImage
                    ? 'Replace photo / screenshot'
                    : 'Attach photo / screenshot',
              ),
            if (isUrl && item.hasImage)
              action(
                InboxItemAction.removeAttachment,
                Icons.hide_image_outlined,
                'Remove attached photo (keep link)',
              ),
            if (isUrl)
              action(InboxItemAction.copyLink, Icons.link_rounded, 'Copy link'),
            action(
              InboxItemAction.delete,
              Icons.delete_outline_rounded,
              'Delete from Ready to Shoot',
              color: AppColors.error,
            ),
          ],
        ),
      ),
    );
  }
}
