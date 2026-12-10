import 'package:flutter/material.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/theme/app_spacing.dart';
import 'package:unand_space/core/theme/app_text_styles.dart';

class DangerZone extends StatelessWidget {
  const DangerZone({super.key, required this.onDelete, this.enabled = true});

  final VoidCallback onDelete;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(color: context.adaptiveBorder),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: context.adaptiveError, size: 20),
            SizedBox(width: AppSpacing.sm),
            Text(
              'Zona Berbahaya',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: context.adaptiveError,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: enabled ? onDelete : null,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Hapus Komunitas', style: AppTextStyles.button),
            style: FilledButton.styleFrom(
              backgroundColor: context.adaptiveDangerBg,
              foregroundColor: context.adaptiveError,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: Text(
            'Komunitas yang dihapus beserta arsip diskusinya tidak dapat dikembalikan.',
            textAlign: TextAlign.center,
            style: AppTextStyles.helper(context),
          ),
        ),
      ],
    );
  }
}
