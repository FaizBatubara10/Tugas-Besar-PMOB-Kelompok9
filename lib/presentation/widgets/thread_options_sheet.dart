// Paket Flutter Material (widget UI)
import 'package:flutter/material.dart';

// Tema aplikasi (warna dan konstanta)
import 'package:unand_space/core/theme/app_theme.dart';

// =============================================================================
// INPUT / EVENT (FR-04): Bottom sheet opsi konten.
// Menampilkan pilihan aksi untuk utas atau komentar:
//   - "Laporkan": memulai workflow laporan (memanggil callback onReport)
//   - "Sembunyikan": menyembunyikan konten dari tampilan pengguna (memanggil
//     callback onHide)
// =============================================================================

/// Bottom sheet opsi konten (gaya Figma "Opsi Utas").
///
/// Contoh utas:
///   showContentOptionsSheet(
///     context,
///     onReport: _openReportForm,
///     onHide: _hideThread,
///   );
/// Contoh komentar:
///   showContentOptionsSheet(
///     context,
///     title: 'Opsi Komentar',
///     reportLabel: 'Laporkan Komentar',
///     hideLabel: 'Sembunyikan Komentar Ini',
///     onReport: _openReportForm,
///     onHide: _hideComment,
///   );
Future<void> showContentOptionsSheet(
  BuildContext context, {
  required VoidCallback onReport, // Callback yang dipanggil saat "Laporkan" dipilih
  required VoidCallback onHide, // Callback yang dipanggil saat "Sembunyikan" dipilih
  String title = 'Opsi Utas',           // Judul sheet (berbeda untuk utas/komentar)
  String reportLabel = 'Laporkan Utas', // Label tombol laporkan
  String hideLabel = 'Sembunyikan Utas Ini', // Label tombol sembunyikan
  String hideSubtitle = 'Jangan tampilkan ini di beranda Anda lagi.',
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (BuildContext sheetContext) {
      return FaizThemed(child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              const Divider(height: 1),
                // INPUT / EVENT: Opsi "Laporkan" — memulai workflow laporan
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.dangerBg,
                  child: Icon(Icons.flag_outlined, color: AppColors.dangerFg),
                ),
                title: Text(
                  reportLabel,
                  style: const TextStyle(
                    color: AppColors.dangerFg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Laporan bersifat anonim dan akan diteruskan ke tim '
                  'moderasi UnandSpace untuk ditinjau.',
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop(); // Tutup sheet
                  onReport(); // button Panggil callback untuk buka form laporan
                },
              ),
              // INPUT / EVENT: Opsi "Sembunyikan" — menyembunyikan konten
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.surfaceAlt,
                  child: Icon(Icons.visibility_off_outlined,
                      color: AppColors.textSecondary),
                ),
                title: Text(
                  hideLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(hideSubtitle),
                onTap: () {
                  Navigator.of(sheetContext).pop(); // Tutup sheet
                  onHide(); // Panggil callback untuk menyembunyikan konten
                },
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                  ),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text('Batal'),
                ),
              ),
            ],
          ),
        ),
      ));
    },
  );
}