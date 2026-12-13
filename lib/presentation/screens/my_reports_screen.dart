import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/models/report.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/core/theme/report_status_style.dart';
import 'package:unand_space/core/utils/time_ago.dart';
import 'package:unand_space/presentation/viewmodels/my_reports_view_model.dart';
import 'package:unand_space/presentation/widgets/report_timeline.dart';
import 'my_report_detail_screen.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<MyReportsViewModel>().resetFilter();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MyReportsViewModel>().load();
    });
  }

  @override
  Widget build(BuildContext context) =>
      FaizThemed(child: Builder(builder: _buildThemed));

  void _showPrivacyInfo(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) {
        final TextTheme text = Theme.of(ctx).textTheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.lock_outline, color: ctx.adaptivePrimary),
                  const SizedBox(width: 8),
                  Text('Kerahasiaan terjamin',
                      style: text.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Identitas Anda sebagai pelapor selalu dienkripsi dan '
                'dirahasiakan demi keamanan dan kenyamanan bersama seluruh '
                'civitas akademika Universitas Andalas.',
                style: text.bodyMedium
                    ?.copyWith(color: ctx.adaptiveTextSecondary),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildThemed(BuildContext context) {
    final MyReportsViewModel state = context.watch<MyReportsViewModel>();
    final List<Report> shown = state.filteredReports;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan saya'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Tentang kerahasiaan',
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showPrivacyInfo(context),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _FilterBar(state: state),
            Expanded(child: _body(state, shown)),
          ],
        ),
      ),
    );
  }

  Widget _body(MyReportsViewModel state, List<Report> shown) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null) {
      return _Message(
        icon: Icons.wifi_off_rounded,
        title: 'Laporan belum bisa dimuat',
        text: state.error!,
        action:
            FilledButton(onPressed: state.load, child: const Text('Coba lagi')),
      );
    }
    if (shown.isEmpty) {
      final bool filtered = state.selectedStatus != null;
      return _Message(
        icon: Icons.shield_outlined,
        title: filtered ? 'Tidak ada laporan di sini' : 'Belum ada laporan',
        text: filtered
            ? 'Coba pilih filter lain untuk melihat laporan Anda.'
            : 'Laporan yang Anda kirim akan muncul di sini beserta '
                'perkembangan statusnya.',
        footer: const _PrivacyLine(),
      );
    }

    // Kelompokkan per waktu: Hari ini, Minggu ini, Lebih lama.
    final List<Report> sorted = List<Report>.of(shown)
      ..sort((Report a, Report b) => b.createdAt.compareTo(a.createdAt));
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    String groupOf(Report r) {
      final DateTime d =
          DateTime(r.createdAt.year, r.createdAt.month, r.createdAt.day);
      final int diff = today.difference(d).inDays;
      if (diff <= 0) return 'HARI INI';
      if (diff < 7) return 'MINGGU INI';
      return 'LEBIH LAMA';
    }

    final List<Object> items = <Object>[];
    String? lastGroup;
    for (final Report r in sorted) {
      final String g = groupOf(r);
      if (g != lastGroup) {
        items.add(g);
        lastGroup = g;
      }
      items.add(r);
    }
    items.add(const _PrivacyLine());

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length,
      itemBuilder: (_, int i) {
        final Object item = items[i];
        if (item is String) {
          return Padding(
            padding: EdgeInsets.only(top: i == 0 ? 4 : 16, bottom: 8),
            child: Text(item,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.adaptiveTextSecondary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6)),
          );
        }
        if (item is Report) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ReportItem(report: item),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: item as Widget,
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Filter: chip yang bisa digeser, dengan fade di tepi kanan.
// -----------------------------------------------------------------------------
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.state});

  final MyReportsViewModel state;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (Rect r) => const LinearGradient(
        colors: <Color>[Colors.black, Colors.black, Colors.transparent],
        stops: <double>[0, 0.88, 1],
      ).createShader(r),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 24, 8),
        child: Row(
          children: <Widget>[
            _FilterChip('Semua', state.reports.length,
                state.selectedStatus == null, () => state.selectStatus(null)),
            for (final ReportStatus s in ReportStatus.values)
              _FilterChip(
                s == ReportStatus.menunggu ? 'Menunggu' : s.reporterLabel,
                state.countOf(s),
                state.selectedStatus == s,
                () => state.selectStatus(s),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip(this.label, this.count, this.active, this.onTap);

  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fg =
        active ? context.adaptiveOnPrimary : context.adaptiveTextPrimary;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: active ? context.adaptivePrimary : context.adaptiveSurface,
        shape: StadiumBorder(
          side: BorderSide(
              color: active ? context.adaptivePrimary : context.adaptiveBorder),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(label,
                      style: TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13, color: fg)),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.white.withValues(alpha: 0.2)
                          : context.adaptiveSurfaceAlt,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('$count',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: active
                                ? fg
                                : context.adaptiveTextSecondary)),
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

// -----------------------------------------------------------------------------
// Kartu laporan: ikon alasan | judul + waktu | konteks | chip status | progres.
// -----------------------------------------------------------------------------
class _ReportItem extends StatelessWidget {
  const _ReportItem({required this.report});

  final Report report;

  String get _context {
    final String where = report.targetCommunityName ??
        '${report.targetType.label} oleh ${report.targetAuthorName}';
    return '$where · "${report.targetExcerpt}"';
  }

  String get _time {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime d = DateTime(
        report.createdAt.year, report.createdAt.month, report.createdAt.day);
    final int diff = today.difference(d).inDays;
    if (diff <= 0) return timeAgo(report.createdAt);
    if (diff == 1) return 'Kemarin';
    return formatReportDay(report.createdAt);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ReportStatus s = report.status;
    final String? note = s.outcomeNote;

    return Material(
      color: context.adaptiveSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: context.adaptiveBorder),
      ),
      child: InkWell(
        customBorder:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
              builder: (_) => MyReportDetailScreen(report: report)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: s.bgOf(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(report.reason.icon, size: 20, color: s.fgOf(context)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            report.reason.shortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(_time,
                            style: text.bodySmall?.copyWith(
                                color: context.adaptiveTextSecondary)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _context,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall
                          ?.copyWith(color: context.adaptiveTextSecondary),
                    ),
                    const SizedBox(height: 8),
                    StatusChip(status: s),
                    if (note != null) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(note,
                          style: text.bodySmall?.copyWith(
                              color: context.adaptiveTextSecondary)),
                    ],
                    const SizedBox(height: 10),
                    ReportProgressBar(status: s),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip status: ikon + teks, tidak bergantung pada warna saja.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    final Color fg = status.fgOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: status.bgOf(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(status.icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(status.reporterLabel,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }
}

class _PrivacyLine extends StatelessWidget {
  const _PrivacyLine();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(Icons.lock_outline, size: 14, color: context.adaptiveTextSecondary),
        const SizedBox(width: 6),
        Text('Identitas pelapor selalu dirahasiakan',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.adaptiveTextSecondary)),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.text,
    this.action,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String text;
  final Widget? action;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: context.adaptivePrimaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: context.adaptivePrimary),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(text,
                textAlign: TextAlign.center,
                style: t.bodyMedium
                    ?.copyWith(color: context.adaptiveTextSecondary)),
            if (action != null) ...<Widget>[
              const SizedBox(height: 16),
              action!,
            ],
            if (footer != null) ...<Widget>[
              const SizedBox(height: 20),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}
