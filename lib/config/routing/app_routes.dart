import 'package:flutter/material.dart';

import 'package:unand_space/models/item.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/presentation/screens/catatan_form_screen.dart';
import 'package:unand_space/presentation/screens/create_thread_screen.dart';
import 'package:unand_space/presentation/screens/detail_screen.dart';
import 'package:unand_space/presentation/screens/login_page.dart';
import 'package:unand_space/presentation/screens/main_shell.dart';
import 'package:unand_space/presentation/screens/my_reports_screen.dart';
import 'package:unand_space/presentation/screens/not_found_screen.dart';
import 'package:unand_space/presentation/screens/user_profile_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String home = '/home';
  static const String communities = '/communities';
  static const String createThread = '/create-thread';
  static const String profile = '/profile';
  static const String detail = '/detail';
  static const String catatanForm = '/catatan-form';
  static const String notification = '/notifikasi';
  static const String myReports = '/laporan-saya';

  /// Profil publik pengguna lain. Argument WAJIB String (username).
  static const String userProfile = '/user-profile';

  /// Transisi antar tab utama (Beranda, Komunitas, Notifikasi, Profil):
  /// Menggunakan latar solid (opaque) agar halaman lama TIDAK menembus
  /// dan tidak menimbulkan efek bayang-bayang (ghosting).
  static PageRouteBuilder<T> _tabRoute<T>({
    required Widget page,
    required RouteSettings settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      opaque: true,
      transitionDuration: const Duration(milliseconds: 180),
      reverseTransitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Transisi halaman form/detail (100% solid slide tanpa ghosting).
  static PageRouteBuilder<T> _slideRoute<T>({
    required Widget page,
    required RouteSettings settings,
    Offset beginOffset = const Offset(1.0, 0.0),
    Duration duration = const Duration(milliseconds: 260),
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      opaque: true,
      transitionDuration: duration,
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final outCurved = CurvedAnimation(
          parent: secondaryAnimation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: beginOffset,
            end: Offset.zero,
          ).animate(curved),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.2, 0.0),
            ).animate(outCurved),
            child: child,
          ),
        );
      },
    );
  }

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return _tabRoute<void>(
          page: const UnandspaceCampusAuthentication(),
          settings: settings,
        );
      case communities:
        return _tabRoute<void>(
          page: MainShell(
            initialIndex: 1,
            currentUser: UserProfile.current,
          ),
          settings: settings,
        );
      case home:
        return _tabRoute<void>(
          page: MainShell(
            initialIndex: 0,
            currentUser: UserProfile.current,
          ),
          settings: settings,
        );
      case notification:
        return _tabRoute<void>(
          page: MainShell(
            initialIndex: 2,
            currentUser: UserProfile.current,
          ),
          settings: settings,
        );
      case myReports:
        return _slideRoute<void>(
          page: const MyReportsScreen(),
          settings: settings,
        );
      case userProfile:
        final username = settings.arguments;
        if (username is String && username.trim().isNotEmpty) {
          return _slideRoute<void>(
            page: UserProfileScreen(username: username.trim()),
            settings: settings,
          );
        }
        return null; // data kosong -> onUnknownRoute
      case profile:
        final args = settings.arguments;
        final user = args is UserProfile ? args : UserProfile.current;
        return _tabRoute<void>(
          page: MainShell(
            initialIndex: 3,
            currentUser: user,
          ),
          settings: settings,
        );
      case createThread:
        // Argument WAJIB UserProfile -> cek tipenya dulu
        final args = settings.arguments;
        if (args is UserProfile) {
          // <ThreadPost> = tipe data yang DIKEMBALIKAN saat pop
          return _slideRoute<ThreadPost>(
            page: CreateThreadScreen(author: args),
            settings: settings,
            beginOffset: const Offset(0.0, 1.0),
            duration: const Duration(milliseconds: 280),
          );
        }
        return _errorRoute<ThreadPost>(
          settings,
          'Data pengguna tidak dikirim ke form utas.',
        );
      case detail:
        final args = settings.arguments;
        if (args is Item) {
          return _slideRoute<void>(
            page: DetailScreen(item: args),
            settings: settings,
          );
        }
        return null; // data kosong -> onUnknownRoute
      case catatanForm:
        return _slideRoute<String>(
          page: const CatatanFormScreen(),
          settings: settings,
          beginOffset: const Offset(0.0, 1.0),
        );
      default:
        return null; // -> onUnknownRoute
    }
  }

  static Route<dynamic> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      builder: (_) => NotFoundScreen(routeName: settings.name),
      settings: settings,
    );
  }

  static Route<T> _errorRoute<T>(RouteSettings settings, String message) {
    return MaterialPageRoute<T>(
      settings: settings,
      builder: (context) => Scaffold(
        appBar: AppBar(title: const Text('Halaman Tidak Ditemukan')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.search_off, size: 72),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: const Text('Kembali'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}