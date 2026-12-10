import 'package:flutter/material.dart';
import 'package:unand_space/models/report.dart';
import 'package:unand_space/models/report_reason.dart';
import 'app_theme.dart';

/// Warna, ikon, dan label status laporan di satu tempat.
///
/// Model tetap tiga status (menunggu, diproses, ditolak), tetapi label yang
/// tampil ke pelapor dibuat lebih jelas:
///   menunggu -> "Menunggu ditinjau"  (amber)
///   diproses -> "Konten dihapus"     (hijau, final)
///   ditolak  -> "Tidak melanggar"    (abu, final)
extension ReportStatusStyle on ReportStatus {
  Color get fg => switch (this) {
        ReportStatus.menunggu => AppColors.statusWaitingFg,
        ReportStatus.diproses => AppColors.primary,
        ReportStatus.ditolak => AppColors.statusRejectedFg,
      };

  Color get bg => switch (this) {
        ReportStatus.menunggu => AppColors.statusWaitingBg,
        ReportStatus.diproses => AppColors.primaryLight,
        ReportStatus.ditolak => AppColors.statusRejectedBg,
      };

  Color fgOf(BuildContext context) {
    if (!context.isDarkMode) return fg;
    return switch (this) {
      ReportStatus.menunggu => AppColors.darkStatusWaitingFg,
      ReportStatus.diproses => AppColors.darkPrimary,
      ReportStatus.ditolak => AppColors.darkStatusRejectedFg,
    };
  }

  Color bgOf(BuildContext context) {
    if (!context.isDarkMode) return bg;
    return switch (this) {
      ReportStatus.menunggu => AppColors.darkStatusWaitingBg,
      ReportStatus.diproses => AppColors.darkPrimaryContainer,
      ReportStatus.ditolak => AppColors.darkStatusRejectedBg,
    };
  }

  IconData get icon => switch (this) {
        ReportStatus.menunggu => Icons.hourglass_bottom_rounded,
        ReportStatus.diproses => Icons.check_circle_outline_rounded,
        ReportStatus.ditolak => Icons.shield_outlined,
      };

  /// Label status untuk pelapor.
  String get reporterLabel => switch (this) {
        ReportStatus.menunggu => 'Menunggu ditinjau',
        ReportStatus.diproses => 'Konten dihapus',
        ReportStatus.ditolak => 'Tidak melanggar',
      };

  /// Keterangan hasil satu baris (kosong bila belum ada keputusan).
  String? get outcomeNote => switch (this) {
        ReportStatus.menunggu => null,
        ReportStatus.diproses => 'Pelanggar diberi sanksi',
        ReportStatus.ditolak => 'Konten tidak melanggar ketentuan',
      };

  /// Posisi di alur: 1 = diterima, 2 = ditinjau, 3 = keputusan.
  /// Dipakai progres mini dan timeline.
  int get stage => switch (this) {
        ReportStatus.menunggu => 2,
        ReportStatus.diproses => 3,
        ReportStatus.ditolak => 3,
      };

  bool get isFinal => this != ReportStatus.menunggu;
}

/// Ikon per alasan laporan, supaya daftar bisa dipindai dari kiri.
extension ReportReasonIcon on ReportReason {
  IconData get icon => switch (this) {
        ReportReason.kodeEtik => Icons.gavel_rounded,
        ReportReason.sara => Icons.warning_amber_rounded,
        ReportReason.spam => Icons.block_rounded,
        ReportReason.pelecehan => Icons.report_gmailerrorred_rounded,
        ReportReason.hoaks => Icons.info_outline_rounded,
        ReportReason.hakCipta => Icons.copyright_rounded,
        ReportReason.lainnya => Icons.flag_outlined,
      };
}
