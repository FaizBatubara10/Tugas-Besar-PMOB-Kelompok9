import 'package:flutter/material.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/core/theme/app_spacing.dart';
import 'package:unand_space/core/theme/app_text_styles.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/share_link.dart';

String _formatRelative(DateTime createdAt) {
  final diff = DateTime.now().difference(createdAt);

  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m lalu';
  if (diff.inHours < 24) return '${diff.inHours}j lalu';
  if (diff.inDays < 7) return '${diff.inDays}h lalu';

  return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

/// Banner utas yang disematkan, ditampilkan di bagian paling atas tab Utas.
class PinnedThreadBanner extends StatelessWidget {
  const PinnedThreadBanner({
    super.key,
    required this.thread,
    required this.communityName,
    this.menu,
    this.onTap,
  });

  final ThreadPost thread;
  final String communityName;
  final Widget? menu;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasDistinctContent =
        thread.content.trim().isNotEmpty &&
        thread.content.trim() != thread.title.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Material(
        color: colors.primaryContainer.withValues(
          alpha: context.isDarkMode ? 0.35 : 0.65,
        ),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: colors.primary.withValues(alpha: 0.35),
            width: 1.2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.push_pin_rounded,
                            size: 13,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'UTAS DISEMATKAN',
                            style: AppTextStyles.sectionCaps(context).copyWith(
                              color: colors.primary,
                              fontSize: 10.5,
                              letterSpacing: 0.6,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    ?menu,
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (thread.title.trim().isNotEmpty) ...[
                  Text(
                    thread.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  if (hasDistinctContent) const SizedBox(height: 6),
                ],
                if (hasDistinctContent || thread.title.trim().isEmpty)
                  Text(
                    thread.content,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Icon(
                      thread.isAnonymous
                          ? Icons.visibility_off_outlined
                          : Icons.person_outline_rounded,
                      size: 14,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${thread.displayAuthor} • ${_formatRelative(thread.createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MiniStatPill(
                      icon: Icons.arrow_upward_rounded,
                      label: '${thread.upvotes}',
                    ),
                    const SizedBox(width: 6),
                    _MiniStatPill(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: '${thread.commentCount}',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu satu utas biasa dalam daftar komunitas.
class ThreadCard extends StatelessWidget {
  const ThreadCard({
    super.key,
    required this.thread,
    this.menu,
    this.onTap,
  });

  final ThreadPost thread;
  final Widget? menu;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = context.isDarkMode;
    final anon = thread.isAnonymous;
    final hasDistinctContent =
        thread.content.trim().isNotEmpty &&
        thread.content.trim() != thread.title.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 5,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: dark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Material(
          color: context.adaptiveSurface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: dark
                  ? context.adaptiveBorder
                  : context.adaptiveBorder.withValues(alpha: 0.65),
              width: 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: anon
                            ? context.adaptiveSurfaceVariant
                            : context.adaptiveAvatarBg,
                        child: anon
                            ? Icon(
                                Icons.visibility_off_outlined,
                                size: 17,
                                color: context.adaptivePrimary,
                              )
                            : Text(
                                _initials(thread.authorName),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  color: context.adaptivePrimary,
                                ),
                              ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    thread.displayAuthor,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: anon
                                        ? context.adaptiveSurfaceVariant
                                        : context.adaptivePrimaryContainer,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    anon
                                        ? 'Anonim'
                                        : (thread.authorBadge.isEmpty
                                              ? 'Anggota'
                                              : thread.authorBadge),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: anon
                                          ? context.adaptiveTextSecondary
                                          : context.adaptivePrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatRelative(thread.createdAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ?menu,
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (thread.title.trim().isNotEmpty) ...[
                    Text(
                      thread.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                        height: 1.32,
                      ),
                    ),
                    if (hasDistinctContent) const SizedBox(height: 4),
                  ],
                  if (hasDistinctContent || thread.title.trim().isEmpty)
                    Text(
                      thread.content,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _MiniStatPill(
                        icon: Icons.arrow_upward_rounded,
                        label: '${thread.upvotes}',
                        highlight: thread.myVote == 1,
                      ),
                      const Spacer(),
                      _MiniStatPill(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: '${thread.commentCount}',
                      ),
                      const SizedBox(width: 8),
                      InkResponse(
                        radius: 18,
                        onTap: () => ShareLink.share(
                          context,
                          title: thread.title,
                          text:
                              'Lihat utas "${thread.title}" di UnandSpace:\n${ShareLink.thread(thread.id)}',
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            Icons.share_outlined,
                            size: 16,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStatPill extends StatelessWidget {
  const _MiniStatPill({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fg = highlight ? colors.primary : colors.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlight
            ? context.adaptivePrimaryContainer
            : context.adaptiveSurfaceAlt,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol menu tiga titik pada kartu utas (sematkan / lepas sematan).
class ThreadMenuButton extends StatelessWidget {
  const ThreadMenuButton({
    super.key,
    required this.isPinned,
    required this.onTogglePin,
  });

  final bool isPinned;
  final VoidCallback onTogglePin;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return PopupMenuButton<String>(
      icon: Icon(Icons.more_horiz, size: 20, color: colors.onSurfaceVariant),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      onSelected: (_) => onTogglePin(),
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          value: 'toggle',
          child: Row(
            children: [
              Icon(
                isPinned ? Icons.push_pin_outlined : Icons.push_pin,
                size: 18,
                color: colors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(isPinned ? 'Lepas Sematan' : 'Sematkan Utas'),
            ],
          ),
        ),
      ],
    );
  }
}
