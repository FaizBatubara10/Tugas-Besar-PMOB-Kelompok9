import 'package:flutter/material.dart';

import 'package:unand_space/core/theme/app_theme.dart';

class ThreadComposerToolbar extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController contentController;
  final int maxContent;
  final bool isSubmitting;
  final bool Function() canPost;
  final String postLabel;
  final VoidCallback onAttachPhoto;
  final VoidCallback onCapturePhoto;
  final VoidCallback onAttachDocument;
  final VoidCallback onPost;

  const ThreadComposerToolbar({
    super.key,
    required this.titleController,
    required this.contentController,
    required this.maxContent,
    required this.isSubmitting,
    required this.canPost,
    this.postLabel = 'Posting',
    required this.onAttachPhoto,
    required this.onCapturePhoto,
    required this.onAttachDocument,
    required this.onPost,
  });

  @override
  Widget build(BuildContext context) {
    Widget tool(IconData icon, String tooltip, VoidCallback onPressed) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: IconButton(
          tooltip: tooltip,
          onPressed: isSubmitting ? null : onPressed,
          icon: Icon(icon, size: 20),
          style: IconButton.styleFrom(
            foregroundColor: context.adaptivePrimary,
            backgroundColor: context.adaptiveSurfaceAlt,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(8),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        border: Border(top: BorderSide(color: context.adaptiveBorder)),
      ),
      child: Row(
        children: [
          tool(Icons.image_outlined, 'Lampirkan foto', onAttachPhoto),
          tool(
            Icons.camera_alt_outlined,
            'Ambil foto dengan kamera',
            onCapturePhoto,
          ),
          tool(
            Icons.description_outlined,
            'Lampirkan dokumen (maks. 10 MB)',
            onAttachDocument,
          ),
          const Spacer(),
          ListenableBuilder(
            listenable: Listenable.merge([titleController, contentController]),
            builder: (context, child) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${contentController.text.length}/$maxContent',
                  style: TextStyle(
                    fontSize: AppTypography.caption,
                    fontWeight: FontWeight.w500,
                    color: context.adaptiveTextSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: canPost() ? onPost : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: context.adaptivePrimary,
                    foregroundColor: context.adaptiveOnPrimary,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 36),
                    disabledBackgroundColor: context.adaptiveDisabledSurface,
                    disabledForegroundColor: context.adaptiveDisabledText,
                  ),
                  child: isSubmitting
                      ? SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.adaptiveOnPrimary,
                          ),
                        )
                      : Text(
                          postLabel,
                          style: TextStyle(
                            fontSize: AppTypography.body,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
