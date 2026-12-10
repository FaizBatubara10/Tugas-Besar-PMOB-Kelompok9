import 'package:flutter/material.dart';
import 'package:unand_space/core/theme/app_theme.dart';

/// Gaya teks bersama.
///
/// Gaya yang berwarna bergantung pada tema (terang/gelap), jadi dipanggil
/// sebagai fungsi dengan [BuildContext], contoh: `AppTextStyles.helper(context)`.
/// Gaya tanpa warna memakai warna bawaan tema sehingga otomatis ikut mode gelap.
abstract final class AppTextStyles {
  // --- Tanpa warna: mengikuti DefaultTextStyle / tema aktif ---
  static const appBarTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
  );
  static const fieldLabel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );
  static const input = TextStyle(fontSize: 16);
  static const button = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);
  static const dialogTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w800,
  );

  // --- Berwarna: ikut tema aktif ---
  static TextStyle hint(BuildContext context) =>
      TextStyle(fontSize: 16, color: context.adaptiveTextHint);

  static TextStyle helper(BuildContext context) =>
      TextStyle(fontSize: 12, color: context.adaptiveTextSecondary);

  static TextStyle error(BuildContext context) => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: context.adaptiveError,
  );

  static TextStyle sectionCaps(BuildContext context) => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    color: context.adaptiveTextSecondary,
  );

  static TextStyle body(BuildContext context) => TextStyle(
    fontSize: 14,
    height: 1.5,
    color: context.adaptiveTextSecondary,
  );
}
