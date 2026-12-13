import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unand_space/models/report.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/core/theme/report_status_style.dart';
import 'package:unand_space/presentation/widgets/report_timeline.dart';
import 'my_reports_screen.dart' show StatusChip;

/// Detail satu laporan milik pengguna: status, kutipan konten, dan timeline.
class MyReportDetailScreen extends StatelessWidget {
  const MyReportDetailScreen({super.key, required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) =>
      FaizThemed(child: Builder(builder: _buildThemed));

  Widget _buildThemed(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String where = report.targetCommunityName ??
        '${report.targetType.label} oleh ${report.targetAuthorName}';

    return Scaffold(
      appBar: AppBar(title: const Text('Detail laporan')),
      body: ResponsiveCenter(
        child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: StatusChip(status: report.status),
          ),
          const SizedBox(height: 12),
          Text(report.reason.label,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              Flexible(
                child: Text(
                  '${report.displayCode} · $where',
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall
                      ?.copyWith(color: context.adaptiveTextSecondary),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: report.displayCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('ID laporan disalin')));
                },
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.copy_rounded,
                      size: 14, color: context.adaptivePrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.adaptiveSurfaceAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border(
                left: BorderSide(color: report.status.fgOf(context), width: 3),
              ),
            ),
            child: Text(
              '"${report.targetExcerpt}"',
              style: text.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: context.adaptiveTextSecondary),
            ),
          ),
          if (report.description != null) ...<Widget>[
            const SizedBox(height: 12),
            Text('Keterangan Anda',
                style: text.labelMedium
                    ?.copyWith(color: context.adaptiveTextSecondary)),
            const SizedBox(height: 2),
            Text(report.description!, style: text.bodyMedium),
          ],
          const SizedBox(height: 24),
          Text('Perkembangan',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.adaptiveSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.adaptiveBorder),
            ),
            child: ReportTimeline(report: report),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(Icons.lock_outline,
                  size: 14, color: context.adaptiveTextSecondary),
              const SizedBox(width: 6),
              Text('Identitas Anda dirahasiakan',
                  style: text.bodySmall
                      ?.copyWith(color: context.adaptiveTextSecondary)),
            ],
          ),
        ],
        ),
      ),
    );
  }
}
