import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:unand_space/models/attachments.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/validators.dart';

class ThreadAttachmentsSection extends StatelessWidget {
  final List<Uint8List> photos;
  final DocumentAttachment? document;
  final bool enabled;
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onRemoveDocument;

  const ThreadAttachmentsSection({
    super.key,
    required this.photos,
    required this.document,
    required this.enabled,
    required this.onRemovePhoto,
    required this.onRemoveDocument,
  });

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty && document == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, color: context.adaptiveBorder),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (photos.isNotEmpty) ...[
                Row(
                  children: [
                    Text(
                      'Lampiran Foto',
                      style: TextStyle(
                        fontSize: AppTypography.sectionTitle,
                        fontWeight: FontWeight.w600,
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${photos.length}/${Validators.maxPhotoCount} Foto '
                      '(Maks ${Validators.maxPhotoBytes ~/ (1024 * 1024)} MB)',
                      style: TextStyle(
                        fontSize: AppTypography.label,
                        fontWeight: FontWeight.w600,
                        color: context.adaptiveTextSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (var i = 0; i < photos.length; i++) _photoTile(context, i),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: context.adaptivePrimary,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Format yang didukung: JPG, PNG. Maksimum 3 MB per foto.',
                        style: TextStyle(
                          fontSize: AppTypography.body,
                          color: context.adaptiveTextSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (document != null) ...[
                if (photos.isNotEmpty) const SizedBox(height: 16),
                _attachmentCard(
                  context,
                  title: document!.name,
                  subtitle: document!.sizeLabel,
                  onRemove: onRemoveDocument,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _photoTile(BuildContext context, int index) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            photos[index],
            width: 96,
            height: 96,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: InkWell(
            onTap: enabled ? () => onRemovePhoto(index) : null,
            child: CircleAvatar(
              radius: 11,
              backgroundColor: context.adaptiveTextPrimary,
              child: Icon(Icons.close, size: 14, color: context.adaptiveBackground),
            ),
          ),
        ),
      ],
    );
  }

  Widget _attachmentCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required VoidCallback onRemove,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.adaptiveBorder),
      ),
      child: Row(
        children: [
          Icon(Icons.description_outlined, color: context.adaptivePrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTypography.label,
                    color: context.adaptiveTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            tooltip: 'Hapus lampiran',
            onPressed: enabled ? onRemove : null,
          ),
        ],
      ),
    );
  }
}
