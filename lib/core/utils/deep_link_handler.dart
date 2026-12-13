import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

import 'package:unand_space/core/utils/deep_link.dart';
import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/presentation/screens/thread_detail_screen.dart';
import 'package:unand_space/services/api_service.dart';

/// Mendengarkan tautan unandspace://... lalu membuka halaman yang dituju.
/// Kalau pengguna belum login, tautan disimpan dan dibuka setelah login.
class DeepLinkHandler {
  DeepLinkHandler._();

  static GlobalKey<NavigatorState>? _navKey;
  static StreamSubscription<Uri>? _sub;
  static DeepLink? _pending;

  /// Panggil sekali di main(). uriLinkStream juga mengirim tautan yang
  /// membuka aplikasi dari keadaan mati.
  static void init(GlobalKey<NavigatorState> navigatorKey) {
    _navKey = navigatorKey;
    _sub?.cancel();
    _sub = AppLinks().uriLinkStream.listen(_onUri, onError: (_) {});
  }

  static void _onUri(Uri uri) {
    final link = DeepLink.parse(uri);
    if (link == null) return;
    if (ApiService.instance.token == null) {
      _pending = link;
      return;
    }
    _open(link);
  }

  /// Panggil setelah login berhasil untuk membuka tautan yang tertunda.
  static void openPending() {
    final link = _pending;
    if (link == null) return;
    _pending = null;
    // Beri waktu Beranda terpasang sebelum halaman baru didorong.
    Future<void>.delayed(
      const Duration(milliseconds: 400),
      () => _open(link),
    );
  }

  static Future<void> _open(DeepLink link) async {
    final nav = _navKey?.currentState;
    if (nav == null) return;
    if (link.type == 'utas') {
      await _openThread(nav, link.id);
    }
    // komunitas dan profil menyusul.
  }

  static Future<void> _openThread(NavigatorState nav, String id) async {
    final ThreadPost? thread =
        await ThreadRepository.instance.fetchThreadById(id);
    if (!nav.mounted) return;

    if (thread == null) {
      ScaffoldMessenger.maybeOf(nav.context)?.showSnackBar(
        const SnackBar(content: Text('Utas tidak lagi tersedia.')),
      );
      return;
    }

    await nav.push(
      MaterialPageRoute<void>(
        builder: (_) => ThreadDetailScreen(
          thread: thread,
          currentUser: UserProfile.current,
          isOwnPost: thread.authorName == UserProfile.current.name,
          isFollowed: false,
          onToggleFollow: () {},
        ),
      ),
    );
  }
}