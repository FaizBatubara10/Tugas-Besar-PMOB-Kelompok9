import 'package:flutter/material.dart';

/// Breakpoint dan batas lebar konten bersama untuk tampilan mobile & web.
abstract final class AppBreakpoints {
  /// Batas maksimum seluruh shell aplikasi di layar desktop/web.
  static const double maxAppWidth = 1280;

  /// Batas layar lebar (mengaktifkan NavigationRail & skala teks web).
  static const double wideScreen = 900;

  /// Batas rail diperluas (ikon + label horizontal).
  static const double expandedRail = 1120;

  /// Grid dua kolom untuk daftar komunitas.
  static const double twoColumn = 560;

  /// Grid tiga kolom untuk daftar komunitas.
  static const double threeColumn = 900;

  /// Lebar maksimum area feed, profil, notifikasi, dan diskusi di web.
  static const double feedMaxWidth = 760;

  /// Lebar maksimum form, pengaturan, dan detail laporan di web.
  static const double formMaxWidth = 600;
}

/// Membatasi lebar konten di layar lebar (web/tablet) agar tetap proporsional
/// tanpa mengubah tampilan di layar ponsel.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.formMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
