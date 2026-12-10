import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Pembuat tautan, pembuka menu bagikan, dan penyalin ke clipboard.
class ShareLink {
  ShareLink._();

  /// Awalan semua tautan. Ganti dengan alamat web/deep link aplikasi kalau
  /// sudah punya domain sendiri; format tautan lain tidak perlu diubah.
  static const String base = 'unandspace://';

  static String thread(String id) => '${base}utas/$id';

  static String community(String id) => '${base}komunitas/$id';

  static String profile(String username) => '${base}profil/$username';

  /// Buka menu bagikan bawaan HP (WhatsApp, Telegram, dll). Kalau menu
  /// tidak bisa dibuka, teks disalin ke clipboard sebagai cadangan.
  static Future<void> share(
    BuildContext context, {
    required String text,
    String? title,
  }) async {
    Rect? origin;
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      origin = box.localToGlobal(Offset.zero) & box.size;
    }
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          title: title,
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      await copy(
        context,
        text,
        successMessage: 'Menu bagikan tidak tersedia. Teks disalin.',
      );
    }
  }

  /// Salin [url] ke clipboard lalu beri tahu pengguna lewat snackbar.
  static Future<void> copy(
    BuildContext context,
    String url, {
    required String successMessage,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await Clipboard.setData(ClipboardData(text: url));
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(successMessage),
            duration: const Duration(seconds: 2),
          ),
        );
    } catch (_) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal menyalin tautan. Coba lagi.'),
            duration: Duration(seconds: 2),
          ),
        );
    }
  }
}