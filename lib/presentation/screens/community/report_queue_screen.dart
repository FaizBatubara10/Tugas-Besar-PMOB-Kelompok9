// lib/screens/community/report_queue_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/models/community.dart';
import 'package:unand_space/models/report.dart';
import 'package:unand_space/repositories/community_repository.dart';
import 'package:unand_space/presentation/screens/community/report_detail_screen.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/theme/app_spacing.dart';
import 'package:unand_space/core/theme/app_text_styles.dart';
import 'package:unand_space/core/utils/format.dart';
import 'package:unand_space/presentation/viewmodels/reports_provider.dart';
import 'package:unand_space/presentation/widgets/community/report_chips.dart';

/// Dibuka dari menu titik tiga "Antrean Laporan" (moderator dan pembuat).
class ReportQueueScreen extends StatelessWidget {
  const ReportQueueScreen({super.key, required this.community});

  final Community community;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => ReportsProvider(
        repository: ctx.read<CommunityRepository>(),
        communityId: community.id,
      ),
      child: _QueueView(communityName: community.name),
    );
  }
}

class _QueueView extends StatelessWidget {
  const _QueueView({required this.communityName});

  final String communityName;

  void _open(BuildContext context, Report r) {
    final provider = context.read<ReportsProvider>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: ReportDetailScreen(
            reportId: r.id,
            communityName: communityName,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReportsProvider>();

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
            const Text('Antrean Laporan', style: AppTextStyles.appBarTitle),
            Text(communityName, style: AppTextStyles.helper(context)),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.lg),
            child: Center(child: _ModeratorBadge()),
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
                const _FilterBar(),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      if (p.isLoading) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (p.loadError != null) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(p.loadError!, style: AppTextStyles.body(context)),
                              TextButton(
                                onPressed: p.load,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        );
                      }
                      final items = p.visible;
                      if (items.isEmpty) return _EmptyState(status: p.filter);
                      return ListView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  p.filter == ReportStatus.menunggu
                                      ? 'Menampilkan ${items.length} laporan aktif'
                                      : 'Menampilkan ${items.length} laporan',
                                  style: AppTextStyles.helper(context),
                                ),
                              ),
                              Text(
                                'Tekan kartu untuk meninjau',
                                style: AppTextStyles.helper(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          for (final r in items)
                            _ReportCard(
                              report: r,
                              onTap: () => _open(context, r),
                            ),
                          const SizedBox(height: AppSpacing.sm),
                          const _GuidelineCard(),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeratorBadge extends StatelessWidget {
  const _ModeratorBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: context.adaptivePrimaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: (context.isDarkMode ? context.adaptivePrimary.withValues(alpha: 0.4) : const Color(0xFFBFE8CC))),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_user, size: 14, color: context.adaptivePrimary),
          SizedBox(width: 6),
          Text(
            'Moderator',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: context.adaptivePrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReportsProvider>();
    return Container(
      width: double.infinity,
      color: context.adaptiveSurface,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final s in ReportStatus.values)
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: _FilterChip(
                  label: s.moderatorLabel,
                  count: s == ReportStatus.menunggu ? p.countOf(s) : null,
                  selected: p.filter == s,
                  onTap: () => p.setFilter(s),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.adaptiveOnPrimary : context.adaptiveTextPrimary;
    return Material(
      color: selected ? context.adaptivePrimary : context.adaptiveSurfaceAlt,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 10,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(fontWeight: FontWeight.w700, color: fg),
              ),
              if (count != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white24 : context.adaptiveBorder,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.onTap});

  final Report report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: context.adaptiveSurface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          side: BorderSide(color: context.adaptiveBorder),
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
                    ContentTypeChip(type: report.targetType),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        '• Laporan ${report.displayCode}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.helper(context),
                      ),
                    ),
                    Text(
                      timeAgo(report.createdAt),
                      style: AppTextStyles.helper(context),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  '“${report.targetExcerpt}”',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.input.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Divider(height: 1, color: context.adaptiveBorder),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    ReasonChip(reason: report.reason),
                    const SizedBox(width: AppSpacing.sm),
                    ReportStatusBadge(status: report.status),
                    const Spacer(),
                    Icon(
                      Icons.chevron_right,
                      color: context.adaptiveTextSecondary,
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

class _GuidelineCard extends StatelessWidget {
  const _GuidelineCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.adaptivePrimaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: (context.isDarkMode ? context.adaptivePrimary.withValues(alpha: 0.4) : const Color(0xFFBFE8CC))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: context.adaptivePrimaryContainer,
            child: Icon(Icons.gavel, size: 18, color: context.adaptivePrimary),
          ),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pedoman Tindakan Moderator',
                  style: AppTextStyles.fieldLabel,
                ),
                SizedBox(height: AppSpacing.xs),
                Text(
                  'Tinjau bukti laporan secara objektif sesuai aturan komunitas. '
                  'Tolak jika laporan tidak terbukti, hapus jika konten melanggar.',
                  style: AppTextStyles.helper(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.status});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    final isPending = status == ReportStatus.menunggu;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: context.adaptivePrimaryContainer,
                shape: BoxShape.circle,
                border: Border.all(color: (context.isDarkMode ? context.adaptivePrimary.withValues(alpha: 0.4) : const Color(0xFFBFE8CC))),
              ),
              child: Icon(
                Icons.check_circle_outline,
                size: 36,
                color: context.adaptivePrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              isPending
                  ? 'Tidak ada laporan menunggu'
                  : 'Belum ada laporan ${status.moderatorLabel.toLowerCase()}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.adaptiveTextPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              isPending
                  ? 'Semua laporan di komunitas ini sudah diproses.'
                  : 'Laporan dengan status ini akan tampil di sini.',
              style: AppTextStyles.body(context),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
