import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unand_space/core/theme/app_spacing.dart';

OutlineInputBorder _border(Color color) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
  borderSide: BorderSide(color: color),
);

class CommunityTextField extends StatelessWidget {
  const CommunityTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    required this.maxLength,
    this.hint,
    this.helper,
    this.errorText,
    this.required = false,
    this.trailing,
    this.maxLines = 1,
    this.minLines,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final int maxLength;
  final String? hint;
  final String? helper;
  final String? errorText;
  final bool required;
  final String? trailing;
  final int maxLines;
  final int? minLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasError = errorText != null;

    final borderColor = theme.dividerColor;
    final labelStyle = theme.textTheme.titleSmall?.copyWith(
      color: colors.onSurface,
      fontWeight: FontWeight.w600,
    );
    final helperStyle = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: label,
                  style: labelStyle,
                  children: [
                    if (required)
                      TextSpan(
                        text: ' *',
                        style: TextStyle(color: colors.error),
                      ),
                  ],
                ),
              ),
            ),
            if (trailing != null)
              Text(trailing!, style: helperStyle)
            else
              ListenableBuilder(
                listenable: controller,
                builder: (context, _) => Text(
                  '${controller.text.length}/$maxLength',
                  style: helperStyle,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: controller,
          onChanged: onChanged,
          minLines: minLines,
          maxLines: maxLines,
          style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurface),
          inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: theme.textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
            filled: true,
            fillColor: theme.brightness == Brightness.dark
                ? const Color(0xFF1A1A1A)
                : colors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            suffixIcon: hasError
                ? Icon(Icons.error_outline, color: colors.error)
                : null,
            border: _border(borderColor),
            enabledBorder: _border(hasError ? colors.error : borderColor),
            focusedBorder: _border(hasError ? colors.error : colors.primary),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 16, color: colors.error),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    errorText!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.error,
                    ),
                  ),
                ),
              ],
            ),
          )
        else if (helper != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(helper!, style: helperStyle),
          ),
      ],
    );
  }
}
