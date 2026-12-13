import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/models/report_target.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/share_link.dart';
import 'package:unand_space/presentation/viewmodels/hidden_content_view_model.dart';
import 'report_menu.dart';
import 'thread_options_sheet.dart';
import 'vote_control.dart';

class ThreadCard extends StatelessWidget {
  final ThreadPost thread;
  final bool isOwnPost;
  final bool isFollowed;
  final VoidCallback onToggleFollow;
  final VoidCallback? onOpenDetails;
  final ValueChanged<int>? onVote;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isDetail;

  /// Tampilan kartu mengambang (dipakai di beranda).
  final bool floating;

  const ThreadCard({
    super.key,
    required this.thread,
    required this.isOwnPost,
    required this.isFollowed,
    required this.onToggleFollow,
    this.onOpenDetails,
    this.onVote,
    this.onEdit,
    this.onDelete,
    this.isDetail = false,
    this.floating = false,
  });

  @override
  Widget build(BuildContext context) {
    final anon = thread.isAnonymous;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Baris Atas: Foto Profil & Info Pengguna
        Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor:
                  anon ? context.adaptiveSurfaceVariant : context.adaptiveAvatarBg,
              child: anon
                  ? Icon(
                      Icons.visibility_off_outlined,
                      color: context.adaptiveTextSecondary,
                      size: 18,
                    )
                  : Text(
                      UserProfile.initialsOf(thread.authorName),
                      style: TextStyle(
                        color: context.adaptivePrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: AppTypography.label,
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            // Expanded supaya kolom ini hanya memakai sisa lebar.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      // Nama boleh terpotong, badge tetap utuh.
                      Flexible(
                        child: Text(
                          thread.displayAuthor,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppTypography.body,
                            fontWeight: FontWeight.w700,
                            color: context.adaptiveTextPrimary,
                          ),
                        ),
                      ),
                      if (!anon && thread.authorBadge.isNotEmpty) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: context.isDarkMode
                                ? AppColors.darkStatusProcessBg
                                : context.adaptiveSurfaceVariant,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            thread.authorBadge,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: AppTypography.micro,
                              fontWeight: FontWeight.w600,
                              color: context.isDarkMode
                                  ? AppColors.darkStatusProcessFg
                                  : const Color(0xFF1F4E8C),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  // FIX overflow: Wrap menggantikan Row. Kalau chip komunitas
                  // tidak muat di sebelah waktu, ia turun ke baris berikutnya.
                  Wrap(
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              '${thread.timeLabel}${thread.isEdited ? ' · diedit' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: AppTypography.caption,
                                color: context.adaptiveTextSecondary,
                              ),
                            ),
                          ),
                          if (floating)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              child: Text(
                                '•',
                                style: TextStyle(
                                  fontSize: AppTypography.caption,
                                  color: context.adaptiveTextSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (floating)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: context.adaptivePrimaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                thread.community.toLowerCase() == 'umum'
                                    ? Icons.public_rounded
                                    : Icons.groups_rounded,
                                size: 11,
                                color: context.adaptivePrimary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 115),
                                  child: Text(
                                    thread.community,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: context.adaptivePrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (!isOwnPost && !anon)
              OutlinedButton(
                onPressed: onToggleFollow,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 0,
                  ),
                  minimumSize: const Size(0, 28),
                  backgroundColor: isFollowed
                      ? context.adaptiveSurfaceVariant
                      : context.adaptiveSurface,
                  side: BorderSide(
                    color: context.adaptivePrimary.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  isFollowed ? 'Mengikuti' : '+ Ikuti',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: AppTypography.caption,
                    fontWeight: FontWeight.w700,
                    color: context.adaptivePrimary,
                  ),
                ),
              ),
            if (!isOwnPost)
              IconButton(
                tooltip: 'Opsi utas',
                onPressed: () => showContentOptionsSheet(
                  context,
                  onHide: () => _hideThread(context),
                  onReport: () => _reportThread(context),
                ),
                icon: Icon(
                  Icons.more_vert,
                  color: context.adaptiveTextSecondary,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                ),
              )
            else
              PopupMenuButton<String>(
                tooltip: 'Opsi postingan',
                onSelected: (action) {
                  if (action == 'edit') {
                    onEdit?.call();
                  } else if (action == 'delete') {
                    onDelete?.call();
                  } else if (action == 'report') {
                    _reportThread(context);
                  }
                },
                itemBuilder: (context) => isOwnPost
                    ? const [
                        PopupMenuItem<String>(
                          value: 'edit',
                          child: Text('Edit utas'),
                        ),
                        PopupMenuItem<String>(
                          value: 'delete',
                          child: Text('Hapus utas'),
                        ),
                      ]
                    : const [
                        PopupMenuItem<String>(
                          value: 'report',
                          child: Text('Laporkan postingan'),
                        ),
                      ],
                icon: Icon(Icons.more_vert, color: context.adaptiveTextSecondary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                ),
              ),
          ],
        ),
        if (floating && thread.isPinned) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.push_pin,
                size: 13,
                color: context.adaptivePrimary,
              ),
              const SizedBox(width: 4),
              Text(
                'Disematkan',
                style: TextStyle(
                  fontSize: AppTypography.caption,
                  fontWeight: FontWeight.w700,
                  color: context.adaptivePrimary,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        // Judul Postingan (lebar penuh di bawah profil)
        Text(
          thread.title,
          style: TextStyle(
            fontSize: AppTypography.sectionTitle,
            height: 1.35,
            fontWeight: FontWeight.w700,
            color: context.adaptiveTextPrimary,
          ),
        ),
        if (!floating) ...[
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: context.adaptiveAvatarBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              thread.community,
              style: TextStyle(
                color: context.adaptivePrimary,
                fontSize: AppTypography.micro,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
        const SizedBox(height: 4),
        // Isi Postingan
        if (isDetail)
          Text(thread.content, style: _threadContentStyle(context))
        else
          _ThreadContentPreview(content: thread.content),
        if (thread.topics.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: thread.topics
                .map(
                  (t) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.adaptiveSurfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '#$t',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: context.adaptivePrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        // Media Grid untuk Foto
        if (thread.photoCount > 0) ...[
          const SizedBox(height: 10),
          _buildPhotoGrid(context),
        ],
        // Lampiran dokumen
        if (thread.document != null) ...[
          const SizedBox(height: 10),
          _infoTile(
            Icons.description_outlined,
            '${thread.document!.name} • ${thread.document!.sizeLabel}',
          ),
        ],
        const SizedBox(height: 12),
        _buildFooter(),
      ],
    );

    if (floating) {
      final dark = context.isDarkMode;
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 5, 12, 5),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: dark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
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
              onTap: onOpenDetails,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
                child: body,
              ),
            ),
          ),
        ),
      );
    }

    return InkWell(
      onTap: onOpenDetails,
      child: Container(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        decoration: BoxDecoration(
          color: context.adaptiveSurface,
          border: Border(
            bottom: BorderSide(color: context.adaptiveBorder, width: 1),
          ),
        ),
        child: body,
      ),
    );
  }

  /// Membuka alur laporan untuk utas ini. Bila di halaman detail pengguna
  /// memilih menyembunyikan utas dari layar sukses, halaman detail ikut ditutup
  /// (sama seperti tombol "Sembunyikan" di menu opsi).
  Future<void> _reportThread(BuildContext context) async {
    final hidden = context.read<HiddenContentViewModel>();
    final navigator = Navigator.of(context);
    await showReportFlow(
      context,
      ReportTarget(
        type: ReportTargetType.thread,
        id: thread.id,
        authorName: thread.displayAuthor,
        excerpt: thread.title,
        communityName: thread.community,
      ),
    );
    if (isDetail && hidden.isThreadHidden(thread.id) && navigator.mounted) {
      navigator.pop();
    }
  }

  /// Menyembunyikan utas ini dari tampilan pengguna, lalu memberi kesempatan
  /// untuk membatalkan lewat snackbar.
  void _hideThread(BuildContext context) {
    final hidden = context.read<HiddenContentViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final threadId = thread.id;
    hidden.hideThread(threadId);
    // Di halaman detail, utas yang disembunyikan ditutup dan kembali ke daftar.
    if (isDetail) navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Utas disembunyikan'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () => hidden.unhideThread(threadId),
          ),
        ),
      );
  }

  Widget _photoItem(BuildContext context, int index) {
    if (index < thread.photos.length) {
      return Image.memory(
        thread.photos[index],
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    return Container(
      color: context.adaptiveSurfaceVariant,
      child: Center(
        child: Icon(Icons.image_outlined, size: 28, color: context.adaptiveTextSecondary),
      ),
    );
  }

  /// Media Grid layout ala X/Twitter:
  /// - 1 foto: AspectRatio 16:9 penuh dengan sudut membulat
  /// - 2 foto: 2 kolom berdampingan
  /// - 3 foto: 1 foto besar di kiri, 2 foto bertumpuk di kanan
  Widget _buildPhotoGrid(BuildContext context) {
    final total = thread.photoCount;

    if (total == 1) {
      if (thread.photos.isNotEmpty) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: Image.memory(
              thread.photos[0],
              fit: BoxFit.cover,
              width: double.infinity,
            ),
          ),
        );
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(aspectRatio: 16 / 9, child: _photoItem(context, 0)),
      );
    }

    if (total == 2) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Row(
            children: [
              Expanded(child: _photoItem(context, 0)),
              const SizedBox(width: 3),
              Expanded(child: _photoItem(context, 1)),
            ],
          ),
        ),
      );
    }

    // 3 atau lebih foto: 1 besar di kiri, 2 bertumpuk di kanan
    final extra = total - 3;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Row(
          children: [
            Expanded(flex: 1, child: _photoItem(context, 0)),
            const SizedBox(width: 3),
            Expanded(
              flex: 1,
              child: Column(
                children: [
                  Expanded(child: _photoItem(context, 1)),
                  const SizedBox(height: 3),
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _photoItem(context, 2),
                        if (extra > 0)
                          Container(
                            color: Colors.black54,
                            alignment: Alignment.center,
                            child: Text(
                              '+$extra',
                              style: TextStyle(
                                color: context.adaptiveOnPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: AppTypography.sectionTitle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTile(IconData icon, String text) {
    return Builder(
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: context.adaptiveSurfaceVariant,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, color: context.adaptivePrimary, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.adaptiveTextPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: AppTypography.label,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Membungkus [child] dengan kapsul latar lembut pada tampilan floating;
  /// pada tampilan biasa [child] dikembalikan apa adanya.
  Widget _pill(
    BuildContext context,
    Widget child, {
    EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  }) {
    if (!floating) return child;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.adaptiveSurfaceAlt,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }

  Widget _buildFooter() {
    return Builder(
      builder: (context) => Row(
        children: [
          _pill(
            context,
            VoteControl(
              upvoteCount: thread.upvoteCount,
              downvoteCount: thread.downvoteCount,
              myVote: thread.myVote,
              onVote: onVote,
              compact: true,
            ),
            padding: EdgeInsets.zero,
          ),
          const Spacer(),
          _pill(
            context,
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.chat_bubble_outline,
                  size: 16,
                  color: context.adaptiveTextSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  '${thread.comments}',
                  style: TextStyle(
                    color: context.adaptiveTextSecondary,
                    fontSize: AppTypography.caption,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: floating ? 8 : 20),
          InkResponse(
            radius: 20,
            onTap: () => ShareLink.share(
              context,
              title: thread.title,
              text:
                  'Lihat utas "${thread.title}" di UnandSpace:\n${ShareLink.thread(thread.id)}',
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Tooltip(
                message: 'Bagikan',
                child: Icon(
                  Icons.share_outlined,
                  size: 16,
                  color: context.adaptiveTextSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle _threadContentStyle(BuildContext context) => TextStyle(
  fontSize: AppTypography.body,
  height: 1.45,
  color: context.adaptiveTextSecondary,
);

class _ThreadContentPreview extends StatelessWidget {
  const _ThreadContentPreview({required this.content});

  static const int _maxLines = 4;
  static const String _readMore = '... selebihnya';
  static TextStyle _readMoreStyle(BuildContext context) => TextStyle(
    color: context.adaptivePrimary,
    fontWeight: FontWeight.w700,
  );

  final String content;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textStyle = DefaultTextStyle.of(context).style
            .merge(_threadContentStyle(context));
        final textScaler = MediaQuery.textScalerOf(context);
        final textDirection = Directionality.of(context);
        final characters = content.runes.toList(growable: false);

        TextSpan spanFor(int characterCount) {
          final prefix = String.fromCharCodes(characters.take(characterCount))
              .trimRight();
          return TextSpan(
            style: textStyle,
            children: [
              TextSpan(text: prefix),
              TextSpan(text: _readMore, style: _readMoreStyle(context)),
            ],
          );
        }

        bool exceedsMaxLines(InlineSpan span) {
          final painter = TextPainter(
            text: span,
            textDirection: textDirection,
            textScaler: textScaler,
            maxLines: _maxLines,
            ellipsis: '\u2026',
          )..layout(maxWidth: constraints.maxWidth);
          final exceeds = painter.didExceedMaxLines;
          painter.dispose();
          return exceeds;
        }

        final fullTextPainter = TextPainter(
          text: TextSpan(text: content, style: textStyle),
          textDirection: textDirection,
          textScaler: textScaler,
          maxLines: _maxLines,
          ellipsis: '\u2026',
        )..layout(maxWidth: constraints.maxWidth);
        final isTruncated = fullTextPainter.didExceedMaxLines;
        fullTextPainter.dispose();

        final span = isTruncated
            ? spanFor(
                _largestFittingPrefix(
                  characters.length,
                  spanFor,
                  exceedsMaxLines,
                ),
              )
            : TextSpan(text: content, style: textStyle);

        return RichText(
          text: span,
          maxLines: _maxLines,
          overflow: TextOverflow.clip,
          textDirection: textDirection,
          textScaler: textScaler,
        );
      },
    );
  }

  int _largestFittingPrefix(
    int characterCount,
    TextSpan Function(int) spanFor,
    bool Function(InlineSpan) exceedsMaxLines,
  ) {
    var low = 0;
    var high = characterCount;
    while (low < high) {
      final middle = (low + high + 1) ~/ 2;
      if (exceedsMaxLines(spanFor(middle))) {
        high = middle - 1;
      } else {
        low = middle;
      }
    }
    return low;
  }
}