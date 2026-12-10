import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/config/routing/app_routes.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/presentation/viewmodels/notification_view_model.dart';
import 'package:unand_space/presentation/widgets/app_bottom_nav.dart';
import 'package:unand_space/presentation/widgets/app_snackbar.dart';
import 'community/community_explore_screen.dart';
import 'home_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';

/// Shell utama aplikasi yang menyatukan 4 tab utama (Beranda, Komunitas,
/// Notifikasi, Profil) dengan satu Bottom Navigation Bar tetap (persistent)
/// agar perpindahan tab mulus, cepat, dan menjaga posisi scroll.
class MainShell extends StatefulWidget {
  final int initialIndex;
  final UserProfile currentUser;

  const MainShell({
    super.key,
    this.initialIndex = 0,
    required this.currentUser,
  });

  static MainShellState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<MainShellState>();

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int? _idx;
  int get _currentIndex => _idx ??= widget.initialIndex.clamp(0, 3);
  set _currentIndex(int v) => _idx = v;

  ValueNotifier<int>? _refreshHomeTrigger;
  ValueNotifier<int>? _scrollToTopTrigger;

  ValueNotifier<int> get _refreshTrigger =>
      _refreshHomeTrigger ??= ValueNotifier<int>(0);
  ValueNotifier<int> get _scrollTrigger =>
      _scrollToTopTrigger ??= ValueNotifier<int>(0);

  AnimationController? _fc;
  AnimationController get _fadeController => _fc ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
    value: 1.0,
  );

  Animation<double>? _fa;
  Animation<double> get _fadeAnimation => _fa ??= CurvedAnimation(
    parent: _fadeController,
    curve: Curves.easeOutCubic,
  );

  @override
  void dispose() {
    _refreshHomeTrigger?.dispose();
    _scrollToTopTrigger?.dispose();
    _fc?.dispose();
    super.dispose();
  }

  void setTab(int index) {
    final target = index.clamp(0, 3);
    if (target == _currentIndex) {
      if (target == 0) {
        _scrollTrigger.value++;
      }
      return;
    }
    setState(() {
      _currentIndex = target;
    });
    _fadeController.forward(from: 0.0);

    if (target == 2 && mounted) {
      context.read<NotificationViewModel>().refresh();
    }
  }

  Future<void> _openCreateThread() async {
    final newThread = await Navigator.pushNamed<ThreadPost>(
      context,
      AppRoutes.createThread,
      arguments: widget.currentUser,
    );

    if (!mounted || newThread == null) return;

    if (_currentIndex != 0) {
      setTab(0);
    }
    _refreshTrigger.value++;
    AppSnackbar.showSuccess(context, 'Postingan berhasil dibuat!');
  }

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationViewModel>().unreadCount;

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setTab(0);
        }
      },
      child: Scaffold(
        backgroundColor: context.adaptiveBackground,
        body: FadeTransition(
          opacity: _fadeAnimation,
          child: IndexedStack(
            index: _currentIndex,
            children: [
              HomeScreen(
                key: const ValueKey('home_tab_v2'),
                currentUser: widget.currentUser,
                showBottomNav: false,
                externalRefreshTrigger: _refreshTrigger,
                scrollToTopTrigger: _scrollTrigger,
              ),
              const CommunityExploreScreen(
                key: ValueKey('community_tab_v2'),
                showBottomNav: false,
              ),
              const NotificationScreen(
                key: ValueKey('notification_tab_v2'),
                showBottomNav: false,
              ),
              ProfileScreen(
                key: const ValueKey('profile_tab_v2'),
                currentUser: widget.currentUser,
                showBottomNav: false,
              ),
            ],
          ),
        ),
        bottomNavigationBar: AppBottomNav(
          currentIndex: _currentIndex,
          unreadCount: unread,
          onTap: setTab,
          onCreate: _openCreateThread,
        ),
      ),
    );
  }
}

