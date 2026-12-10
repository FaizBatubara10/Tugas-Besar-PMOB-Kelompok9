
import 'package:flutter/material.dart';
import 'package:unand_space/models/community.dart';
import 'package:unand_space/core/theme/app_spacing.dart';
import 'package:unand_space/core/theme/app_theme.dart';

class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.selected,
    required this.onSelected,
    this.errorText,
  });

  final CommunityCategory? selected;
  final ValueChanged<CommunityCategory> onSelected;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'Kategori Organisasi',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  children: [
                    TextSpan(
                      text: ' *',
                      style: TextStyle(color: colors.error),
                    ),
                  ],
                ),
              ),
            ),
            Text(
              'Pilih salah satu',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final category in CommunityCategory.values)
              ChoiceChip(
                label: Text(category.label),
                selected: category == selected,
                showCheckmark: false,
                avatar: category == selected
                    ? Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: colors.onPrimary,
                      )
                    : null,
                selectedColor: colors.primary,
                backgroundColor: isDark
                    ? colors.surfaceContainerHighest
                    : context.adaptiveSurfaceAlt,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: category == selected
                      ? colors.onPrimary
                      : colors.onSurface,
                ),
                shape: const StadiumBorder(
                  side: BorderSide.none,
                ),
                onSelected: (_) => onSelected(category),
              ),
          ],
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}
