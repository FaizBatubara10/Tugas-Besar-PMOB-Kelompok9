// lib/screens/community/report_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/models/report.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/theme/app_spacing.dart';
import 'package:unand_space/core/theme/app_text_styles.dart';
import 'package:unand_space/core/utils/format.dart';
import 'package:unand_space/presentation/viewmodels/reports_provider.dart';
import 'package:unand_space/presentation/widgets/community/delete_content_dialog.dart';
import 'package:unand_space/presentation/widgets/community/feedback_dialog.dart';
import 'package:unand_space/presentation/widgets/community/report_chips.dart';

/// Membutuhkan ReportsProvider di atasnya (disediakan ReportQueueScreen).
class ReportDetailScreen extends StatelessWidget {
  const ReportDetailScreen({
    super.key,
    required this.reportId,
    required this.communityName,
  });

  final String reportId;
  final String communityName;

  Future<void> _reject(BuildContext context) async {
    final p = context.read<ReportsProvider>();
    final navigator = Navigator.of(context);
    final ok = await p.reject(reportId);
    if (!context.mounted) return;
    if (ok) {
      await FeedbackDialog.success(
        context,
        title: 'Laporan ditolak',
        message: 'Konten tetap tampil di komunitas.',
      );
      if (!context.mounted) return;
      navigator.pop();
    } else {
      await FeedbackDialog.error(
        context,
        title: 'Gagal menolak laporan',
        message: p.actionError ?? 'Terjadi kesalahan. Coba lagi.',
      );
    }
  }

  Future<void> _delete(BuildContext context, Report r) async {
    final p = context.read<ReportsProvider>();
    final navigator = Navigator.of(context);
    final confirmed = await DeleteContentDialog.show(
      context,
      contentLabel: r.targetType.label,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await p.deleteContent(reportId);
    if (!context.mounted) return;
    if (ok) {
      await FeedbackDialog.success(
        context,
        title: 'Konten dihapus',
        message: '${r.targetType.label} yang dilaporkan berhasil dihapus.',
      );
      if (!context.mounted) return;
      navigator.pop();
    } else {
      await FeedbackDialog.error(
        context,
        title: 'Gagal menghapus konten',
        message: p.actionError ?? 'Terjadi kesalahan. Coba lagi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReportsProvider>();
    final r = p.byId(reportId);
    if (r == null) {
      return const Scaffold(
        body: Center(child: Text('Laporan tidak ditemukan')),
      );
    }

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      appBar: AppBar(
        backgroundColor: context.adaptiveSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 1,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Detail Laporan', style: AppTextStyles.appBarTitle),
            Text('Moderasi UnandSpace', style: AppTextStyles.helper(context)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: context.adaptiveSurfaceAlt,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  r.displayCode,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.adaptiveTextSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Card(
                          child: Row(
                            children: [
                              ReportStatusBadge(status: r.status),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  '• Komunitas $communityName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.helper(context),
                                ),
                              ),
                              Text(
                                timeAgo(r.createdAt),
                                style: AppTextStyles.helper(context),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _ContentCard(report: r),
                        const SizedBox(height: AppSpacing.md),
                        _ReasonCard(report: r),
                      ],
                    ),
                  ),
                ),
                _ActionBar(
                  report: r,
                  busy: p.isBusy,
                  onReject: () => _reject(context),
                  onDelete: () => _delete(context, r),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: context.adaptiveBorder),
      ),
      child: child,
    );
  }
}

class _ContentCard extends StatelessWidget {
  const _ContentCard({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'KONTEN YANG DILAPORKAN',
                style: AppTextStyles.sectionCaps(context),
              ),
              const Spacer(),
              ContentTypeChip(type: report.targetType),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              CircleAvatar(
                backgroundColor: context.adaptiveSurfaceAlt,
                foregroundColor: context.adaptivePrimary,
                child: Text(
                  initialsOf(report.targetAuthorName),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(report.targetAuthorName, style: AppTextStyles.fieldLabel),
                    Text(
                      report.targetPostedAt == null
                          ? 'Waktu posting tidak tersedia'
                          : 'Diposting ${timeAgo(report.targetPostedAt!)}',
                      style: AppTextStyles.helper(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.adaptiveSurfaceAlt,
                border: Border(
                  left: BorderSide(color: context.adaptivePrimary, width: 4),
                ),
              ),
              child: Text(
                '“${report.targetExcerpt}”',
                style: AppTextStyles.input.copyWith(fontSize: 15, height: 1.5),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: context.adaptiveBorder),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Icon(
                Icons.arrow_upward,
                size: 16,
                color: context.adaptiveTextSecondary,
              ),
              const SizedBox(width: 4),
              Text('${report.upvotes} upvote', style: AppTextStyles.helper(context)),
              const SizedBox(width: AppSpacing.lg),
              Icon(
                Icons.chat_bubble_outline,
                size: 16,
                color: context.adaptiveTextSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                '${report.commentCount} komentar',
                style: AppTextStyles.helper(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReasonCard extends StatelessWidget {
  const _ReasonCard({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ALASAN PELAPORAN', style: AppTextStyles.sectionCaps(context)),
          const SizedBox(height: AppSpacing.md),
          ReasonChip(reason: report.reason),
          const SizedBox(height: AppSpacing.md),
          Text(report.reason.label, style: AppTextStyles.fieldLabel),
          const SizedBox(height: AppSpacing.xs),
          Text(report.reason.description, style: AppTextStyles.helper(context)),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: context.adaptiveBorder),
          const SizedBox(height: AppSpacing.md),
          const Text('Keterangan pelapor:', style: AppTextStyles.fieldLabel),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: context.adaptiveSurfaceAlt,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: context.adaptiveBorder),
            ),
            child: Text(
              '“${(report.description?.trim().isNotEmpty ?? false) ? report.description : 'Pelapor tidak menambahkan keterangan.'}”',
              style: AppTextStyles.body(context).copyWith(fontStyle: FontStyle.italic),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Icon(Icons.shield_outlined, size: 16, color: context.adaptiveTextHint),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Identitas pelapor bersifat anonim & terlindungi sistem.',
                  style: AppTextStyles.helper(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.report,
    required this.busy,
    required this.onReject,
    required this.onDelete,
  });

  final Report report;
  final bool busy;
  final VoidCallback onReject;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final pending = report.status == ReportStatus.menunggu;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        border: Border(top: BorderSide(color: context.adaptiveBorder)),
      ),
      child: pending
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Tolak: konten tetap tampil • Hapus: konten dihapus permanen',
                  style: AppTextStyles.helper(context),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : onReject,
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Tolak', style: AppTextStyles.button),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.adaptivePrimary,
                          side: BorderSide(
                            color: context.adaptivePrimary,
                            width: 1.5,
                          ),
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
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: busy ? null : onDelete,
                        icon: busy
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: context.adaptiveOnPrimary,
                                ),
                              )
                            : const Icon(Icons.delete_outline, size: 18),
                        label: const Text(
                          'Hapus Konten',
                          style: AppTextStyles.button,
                        ),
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
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ReportStatusBadge(status: report.status),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Laporan ini sudah diproses',
                  style: AppTextStyles.helper(context),
                ),
              ],
            ),
    );
  }
}
