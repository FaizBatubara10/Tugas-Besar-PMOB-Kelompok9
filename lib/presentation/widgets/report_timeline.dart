import 'package:flutter/material.dart';
import 'package:unand_space/models/report.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/theme/report_status_style.dart';

const List<String> _bulan = <String>[
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Tanggal absolut singkat, contoh: "30 Okt, 16.40".
String formatReportDate(DateTime t) {
  final String jam = t.hour.toString().padLeft(2, '0');
  final String menit = t.minute.toString().padLeft(2, '0');
  return '${t.day} ${_bulan[t.month - 1]}, $jam.$menit';
}

/// Timeline 3 tahap laporan: diterima -> ditinjau -> keputusan.
/// Satu sumber kebenaran untuk layar konfirmasi dan layar detail.
class ReportTimeline extends StatelessWidget {
  const ReportTimeline({super.key, required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final ReportStatus s = report.status;
    final List<_Step> steps = <_Step>[
      _Step('Laporan diterima', formatReportDate(report.createdAt)),
      const _Step('Ditinjau moderator', null),
      switch (s) {
        ReportStatus.menunggu =>
          const _Step('Keputusan dikirim ke notifikasi', null),
        ReportStatus.diproses => _Step('Konten dihapus', s.outcomeNote),
        ReportStatus.ditolak => _Step('Tidak melanggar', s.outcomeNote),
      },
    ];

    return Column(
      children: <Widget>[
        for (int i = 0; i < steps.length; i++)
          _StepRow(
            step: steps[i],
            state: i + 1 < s.stage || (s.isFinal && i + 1 <= s.stage)
                ? _State.done
                : (i + 1 == s.stage ? _State.current : _State.pending),
            isLast: i == steps.length - 1,
          ),
      ],
    );
  }
}

enum _State { done, current, pending }

class _Step {
  const _Step(this.title, this.subtitle);
  final String title;
  final String? subtitle;
}

class _StepRow extends StatelessWidget {
  const _StepRow(
      {required this.step, required this.state, required this.isLast});

  final _Step step;
  final _State state;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Color primary = context.adaptivePrimary;
    final Color line = context.adaptiveBorder;

    final Widget dot = switch (state) {
      _State.done => Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
          child: Icon(Icons.check_rounded,
              size: 14, color: context.adaptiveOnPrimary),
        ),
      _State.current => Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: primary, width: 2),
          ),
          child: Center(
            child: Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: primary, shape: BoxShape.circle)),
          ),
        ),
      _State.pending => Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: line, width: 2),
          ),
        ),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 20,
            child: Column(
              children: <Widget>[
                dot,
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: state == _State.done ? primary : line,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    step.title,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: state == _State.pending
                          ? FontWeight.w400
                          : FontWeight.w600,
                      color: state == _State.pending
                          ? context.adaptiveTextSecondary
                          : null,
                    ),
                  ),
                  if (step.subtitle != null || state == _State.current)
                    Text(
                      step.subtitle ?? 'Sedang berlangsung',
                      style: text.bodySmall
                          ?.copyWith(color: context.adaptiveTextSecondary),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Progres mini tiga segmen untuk kartu di daftar laporan.
class ReportProgressBar extends StatelessWidget {
  const ReportProgressBar({super.key, required this.status});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (int i = 1; i <= 3; i++) ...<Widget>[
          Expanded(
            child: Container(
              height: 3,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: i < status.stage || (status.isFinal && i == status.stage)
                    ? context.adaptivePrimary
                    : (i == status.stage
                        ? status.fgOf(context)
                        : context.adaptiveBorder),
              ),
            ),
          ),
          if (i < 3) const SizedBox(width: 3),
        ],
      ],
    );
  }
}

/// Tanggal tanpa jam, contoh: "28 Okt".
String formatReportDay(DateTime t) => '${t.day} ${_bulan[t.month - 1]}';
