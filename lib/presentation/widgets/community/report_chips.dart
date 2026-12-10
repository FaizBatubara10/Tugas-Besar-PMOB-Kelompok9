// lib/widgets/community/report_chips.dart
import 'package:flutter/material.dart';
import 'package:unand_space/models/report.dart';
import 'package:unand_space/models/report_reason.dart';
import 'package:unand_space/models/report_target.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/theme/app_spacing.dart';

/// Pasangan warna (teks, latar) untuk tiap alasan laporan.
/// Di mode gelap, warna terang dipakai sebagai teks dan latarnya dibuat
/// transparan agar tetap nyaman dibaca di atas permukaan gelap.
(Color, Color) _reasonColors(BuildContext context, ReportReason r) {
  final (Color fg, Color bg) = switch (r) {
    ReportReason.spam => (const Color(0xFFD6336C), const Color(0xFFFFE9F0)),
    ReportReason.hoaks => (const Color(0xFFB45F06), const Color(0xFFFFF4E0)),
    ReportReason.sara => (const Color(0xFF9A3412), const Color(0xFFFFEDD5)),
    ReportReason.pelecehan => (
      const Color(0xFF7E3FBF),
      const Color(0xFFF3E8FF),
    ),
    ReportReason.kodeEtik => (AppColors.error, AppColors.dangerBg),
    ReportReason.hakCipta => (const Color(0xFF0B4A99), const Color(0xFFDCEBFF)),
    ReportReason.lainnya => (
      AppColors.textSecondary,
      const Color(0xFFEEF1F6),
    ),
  };
  if (!context.isDarkMode) return (fg, bg);
  return (Color.lerp(fg, Colors.white, 0.5)!, fg.withValues(alpha: 0.22));
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.fg,
    required this.bg,
    this.dot = false,
    this.icon,
  });

  final String label;
  final Color fg;
  final Color bg;
  final bool dot;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 6),
          ],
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

class ReasonChip extends StatelessWidget {
  const ReasonChip({super.key, required this.reason});

  final ReportReason reason;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = _reasonColors(context, reason);
    return _Pill(label: reason.shortLabel, fg: fg, bg: bg, dot: true);
  }
}

class ReportStatusBadge extends StatelessWidget {
  const ReportStatusBadge({super.key, required this.status});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (status) {
      ReportStatus.menunggu => (
        context.adaptivePrimary,
        context.adaptivePrimaryContainer,
      ),
      ReportStatus.ditolak => (
        context.adaptiveTextSecondary,
        context.adaptiveSurfaceAlt,
      ),
      ReportStatus.diproses => (
        context.adaptiveError,
        context.adaptiveDangerBg,
      ),
    };
    return _Pill(label: status.moderatorLabel, fg: fg, bg: bg, dot: true);
  }
}

class ContentTypeChip extends StatelessWidget {
  const ContentTypeChip({super.key, required this.type});

  final ReportTargetType type;

  @override
  Widget build(BuildContext context) {
    return _Pill(
      label: type.label,
      fg: context.adaptiveTextPrimary,
      bg: context.adaptiveSurfaceAlt,
      icon: type == ReportTargetType.thread
          ? Icons.article_outlined
          : Icons.chat_bubble_outline,
    );
  }
}
