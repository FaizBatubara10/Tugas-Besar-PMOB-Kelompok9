import 'package:flutter/material.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/theme/app_spacing.dart';
import 'package:unand_space/core/theme/app_text_styles.dart';

class DeleteCommunityDialog extends StatelessWidget {
  const DeleteCommunityDialog({super.key, required this.communityName});

  final String communityName;

  static Future<bool> show(
    BuildContext context, {
    required String communityName,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => DeleteCommunityDialog(communityName: communityName),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.adaptiveSurface,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: context.adaptiveDangerBg,
              child: Icon(Icons.delete_sweep, color: context.adaptiveError, size: 32),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Hapus komunitas ini?',
              style: AppTextStyles.dialogTitle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text.rich(
              TextSpan(
                style: AppTextStyles.body(context),
                children: [
                  const TextSpan(text: 'Komunitas '),
                  TextSpan(
                    text: communityName,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: context.adaptiveTextPrimary,
                    ),
                  ),
                  const TextSpan(
                    text: ' beserta seluruh utas dan arsip medianya akan dihapus secara permanen dan tidak dapat dikembalikan.',
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      backgroundColor: context.adaptiveSurfaceAlt,
                      foregroundColor: context.adaptiveTextPrimary,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.lg,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                      ),
                    ),
                    child: const Text('Batal', style: AppTextStyles.button),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(true),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus', style: AppTextStyles.button),
                    style: FilledButton.styleFrom(
                      backgroundColor: context.adaptiveError,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.lg,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
