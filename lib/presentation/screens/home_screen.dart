import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/config/routing/app_routes.dart';
import 'package:unand_space/presentation/viewmodels/notification_view_model.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/presentation/viewmodels/home_view_model.dart';
import 'package:unand_space/presentation/viewmodels/hidden_content_view_model.dart';
import 'package:unand_space/presentation/viewmodels/profile_view_model.dart';
import 'thread_detail_screen.dart';
import 'create_thread_screen.dart';
import 'main_shell.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/core/utils/image_source.dart';
import 'package:unand_space/presentation/widgets/app_bottom_nav.dart';
import 'package:unand_space/presentation/widgets/app_snackbar.dart';
import 'package:unand_space/presentation/widgets/state_views.dart';
import 'package:unand_space/presentation/widgets/thread_card.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  // Data pengguna yang sedang login
  final UserProfile currentUser;
  final bool showBottomNav;
  final ValueNotifier<int>? externalRefreshTrigger;
  final ValueNotifier<int>? scrollToTopTrigger;
  const HomeScreen({
    super.key,
    required this.currentUser,
    this.showBottomNav = true,
    this.externalRefreshTrigger,
    this.scrollToTopTrigger,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeViewModel? _vm;
  ScrollController? _sc;

  HomeViewModel get _viewModel {
    var vm = _vm;
    if (vm == null) {
      vm = HomeViewModel(
        hiddenContent: context.read<HiddenContentViewModel>(),
      )..loadThreads();
      _vm = vm;
    }
    return vm;
  }

  ScrollController get _scrollController => _sc ??= ScrollController();

  @override
  void initState() {
    super.initState();
    // Samakan data profil dengan akun yang sedang login (hanya sekali).
    context.read<ProfileViewModel>().seedFrom(widget.currentUser.name);
    _viewModel;
    widget.externalRefreshTrigger?.addListener(_onExternalThreadCreated);
    widget.scrollToTopTrigger?.addListener(_scrollToTop);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalRefreshTrigger != widget.externalRefreshTrigger) {
      oldWidget.externalRefreshTrigger?.removeListener(_onExternalThreadCreated);
      widget.externalRefreshTrigger?.addListener(_onExternalThreadCreated);
    }
    if (oldWidget.scrollToTopTrigger != widget.scrollToTopTrigger) {
      oldWidget.scrollToTopTrigger?.removeListener(_scrollToTop);
      widget.scrollToTopTrigger?.addListener(_scrollToTop);
    }
  }

  @override
  void dispose() {
    widget.externalRefreshTrigger?.removeListener(_onExternalThreadCreated);
    widget.scrollToTopTrigger?.removeListener(_scrollToTop);
    _sc?.dispose();
    _vm?.dispose();
    super.dispose();
  }

  void _onExternalThreadCreated() {
    if (!mounted) return;
    _viewModel.onThreadCreated();
    _scrollToTop();
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openCreateForm() async {
    final newThread = await Navigator.pushNamed<ThreadPost>(
      context,
      AppRoutes.createThread,
      arguments: widget.currentUser,
    );

    if (!mounted || newThread == null) return;

    // Beranda hanya berisi utas umum; utas komunitas tampil di halaman
    // komunitasnya. Muat ulang dari server (bukan menyisipkan lokal).
    _viewModel.onThreadCreated();

    AppSnackbar.showSuccess(context, 'Postingan berhasil dibuat!');

    // Setelah membuat utas, buka halaman detailnya (sesuai PRD).
    _openThreadDetails(newThread);
  }

  void _openThreadDetails(ThreadPost thread) {
    final isOwnPost = thread.authorName == widget.currentUser.name;
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ThreadDetailScreen(
          thread: thread,
          currentUser: widget.currentUser,
          isOwnPost: isOwnPost,
          isFollowed: _viewModel.isFollowing(thread),
          onToggleFollow: () => _viewModel.toggleFollow(thread),
        ),
      ),
    ).then((_) {
      if (mounted) _viewModel.refreshThreads();
    });
  }

  Future<void> _editThread(ThreadPost thread) async {
    final updated = await Navigator.push<ThreadPost>(
      context,
      MaterialPageRoute<ThreadPost>(
        builder: (_) => CreateThreadScreen(
          author: widget.currentUser,
          editingThread: thread,
        ),
      ),
    );
    if (!mounted || updated == null) return;
    _viewModel.refreshThreads();
    AppSnackbar.showSuccess(context, 'Utas berhasil diperbarui.');
  }

  Future<void> _deleteThread(ThreadPost thread) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus utas?'),
        content: const Text(
          'Utas akan disembunyikan dari komunitas. Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || shouldDelete != true) return;
    try {
      await ThreadRepository.instance.deleteThread(
        threadId: thread.id,
        authorName: widget.currentUser.name,
      );
      if (!mounted) return;
      _viewModel.refreshThreads();
      AppSnackbar.showSuccess(context, 'Utas berhasil dihapus.');
    } on ThreadException catch (error) {
      if (mounted) AppSnackbar.showError(context, error.message);
    }
  }

  void _onNavTap(int index) {
    final shell = MainShell.maybeOf(context);
    if (shell != null) {
      shell.setTab(index);
      return;
    }
    if (index == 0) return; // sudah di Beranda
    if (index == 1) {
      Navigator.of(context).pushNamedAndRemoveUntil<void>(
        AppRoutes.communities,
        (_) => false,
        arguments: widget.currentUser,
      );
      return;
    }
    if (index == 2) {
      Navigator.of(context).pushNamedAndRemoveUntil<void>(
        AppRoutes.notification,
        (_) => false,
        arguments: widget.currentUser,
      );
      return;
    }
    if (index == 3) {
      Navigator.of(context).pushNamedAndRemoveUntil<void>(
        AppRoutes.profile,
        (_) => false,
        arguments: widget.currentUser,
      );
      return;
    }
    _showSoon('Halaman ini belum tersedia.');
  }

  void _showSoon(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  Future<void> _openSearch() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SearchScreen(currentUser: widget.currentUser),
      ),
    );
    if (mounted) _viewModel.refreshThreads();
  }

  @override
  Widget build(BuildContext context) {
    // Nama sapaan diambil dari data profil pengguna.
    final fullName = context.watch<ProfileViewModel>().profile.fullName;
    final dark = context.isDarkMode;
    final topPad = MediaQuery.paddingOf(context).top;
    final statusBarColor =
        dark ? AppColors.darkPrimaryContainer : AppColors.primary;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Scaffold(
        backgroundColor: dark ? null : AppColors.surfaceAlt,
        body: Column(
          children: [
            // Area status bar tetap rapi saat header hijau menyusut ke atas
            Container(height: topPad, color: statusBarColor),
            Expanded(
              child: ResponsiveCenter(
                maxWidth: AppBreakpoints.feedMaxWidth,
                child: RefreshIndicator(
                  color: context.adaptivePrimary,
                  onRefresh: () async => _viewModel.refreshThreads(),
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _buildHeader(fullName),
                      ),
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _FilterBarDelegate(
                          backgroundColor:
                              dark ? AppColors.darkBackground : AppColors.surfaceAlt,
                          child: _buildFilterChips(),
                        ),
                      ),
                      ..._buildContentSlivers(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: widget.showBottomNav
            ? AppBottomNav(
                currentIndex: 0,
                unreadCount:
                    context.watch<NotificationViewModel>().unreadCount,
                onTap: _onNavTap,
                onCreate: _openCreateForm,
              )
            : null,
      ),
    );
  }

  String _firstName(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    return parts.isEmpty ? '' : parts.first;
  }

  /// Blok header: logo, sapaan, avatar, pencarian, dan tab dalam satu
  /// area gradien hijau yang otomatis ikut menyusut ke atas saat di-scroll.
  Widget _buildHeader(String fullName) {
    final dark = context.isDarkMode;
    final firstName = _firstName(fullName);
    final greeting = firstName.isEmpty ? 'Halo 👋' : 'Halo, $firstName 👋';
    final onHeader = dark ? AppColors.darkTextPrimary : Colors.white;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [AppColors.darkPrimaryContainer, AppColors.darkSurface]
              : const [AppColors.primary, AppColors.accent],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipOval(
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 44,
                    height: 44,
                    color: Colors.white,
                    child: const Icon(Icons.school, color: AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'UnandSpace',
                      style: TextStyle(
                        fontSize: AppTypography.pageTitle,
                        fontWeight: FontWeight.w800,
                        color: onHeader,
                      ),
                    ),
                    Text(
                      greeting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppTypography.label,
                        color: onHeader.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              // Menu debug hanya tampil pada mode debug.
              if (kDebugMode)
                PopupMenuButton<String>(
                  onSelected: (_) => _viewModel.toggleSimulateError(),
                  itemBuilder: (context) => [
                    CheckedPopupMenuItem(
                      value: 'error',
                      checked: _viewModel.simulateError,
                      child: const Text('Simulasikan error kirim'),
                    ),
                  ],
                  tooltip: 'Menu lainnya',
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.more_vert, color: onHeader),
                  ),
                ),
              const SizedBox(width: 4),
              Builder(
                builder: (context) {
                  final avatarAsset =
                      context.watch<ProfileViewModel>().profile.avatarAsset;
                  final avatarProvider = imageProviderFor(avatarAsset);
                  return GestureDetector(
                    onTap: () => _onNavTap(3),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white.withValues(alpha: 0.22),
                      backgroundImage: avatarProvider,
                      child: avatarProvider != null
                          ? null
                          : Text(
                              UserProfile.initialsOf(fullName),
                              style: TextStyle(
                                color: onHeader,
                                fontWeight: FontWeight.w800,
                                fontSize: AppTypography.label,
                              ),
                            ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildSearch(),
          const SizedBox(height: 12),
          _buildTabs(onHeader),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    final dark = context.isDarkMode;
    return Material(
      color: dark ? AppColors.darkSurfaceVariant : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _openSearch,
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              const SizedBox(width: 12),
              Icon(Icons.search, color: context.adaptivePrimary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Cari topik, mata kuliah, komunitas...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.adaptiveTextSecondary,
                    fontSize: AppTypography.body,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Filter',
                onPressed: () => _showSoon('Filter lanjutan belum tersedia.'),
                icon: Icon(
                  Icons.tune,
                  size: 20,
                  color: context.adaptiveTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabs(Color onHeader) {
    final dark = context.isDarkMode;
    Widget tab(int index, String label) {
      final selected = _viewModel.tabIndex == index;
      final selectedBg = dark ? AppColors.darkPrimary : Colors.white;
      final selectedFg = dark ? AppColors.darkOnPrimary : AppColors.primary;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _viewModel.selectTab(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: selected ? selectedBg : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTypography.body,
                fontWeight: FontWeight.w700,
                color: selected ? selectedFg : onHeader.withValues(alpha: 0.85),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [tab(0, 'Untuk Anda'), tab(1, 'Diikuti')]),
    );
  }

  Widget _buildFilterChips() {
    const labels = {
      FeedFilter.terbaru: 'Terbaru',
      FeedFilter.terpopuler: 'Terpopuler',
      FeedFilter.belumTerjawab: 'Belum Terjawab',
    };
    const icons = {
      FeedFilter.terbaru: Icons.schedule,
      FeedFilter.terpopuler: Icons.local_fire_department_outlined,
      FeedFilter.belumTerjawab: Icons.help_outline,
    };
    final filters = labels.keys.toList();
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: labels.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final selected = _viewModel.filter == filter;
          final fg = selected
              ? context.adaptiveOnPrimary
              : context.adaptiveTextSecondary;
          return ChoiceChip(
            avatar: Icon(icons[filter], size: 16, color: fg),
            label: Text(labels[filter]!),
            selected: selected,
            showCheckmark: false,
            selectedColor: context.adaptivePrimary,
            backgroundColor: context.adaptiveSurface,
            side: BorderSide(
              color: selected ? context.adaptivePrimary : context.adaptiveBorder,
            ),
            shape: const StadiumBorder(),
            labelStyle: TextStyle(
              fontSize: AppTypography.label,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
            onSelected: (_) => _viewModel.selectFilter(filter),
          );
        },
      ),
    );
  }

  List<Widget> _buildContentSlivers() {
    switch (_viewModel.status) {
      case ViewStatus.loading:
        return const [
          SliverFillRemaining(
            hasScrollBody: false,
            child: LoadingView(message: 'Memuat utas...'),
          ),
        ];
      case ViewStatus.error:
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: ErrorView(
              message: _viewModel.errorMessage,
              onRetry: _viewModel.loadThreads,
            ),
          ),
        ];
      case ViewStatus.success:
        return _buildFeedSlivers();
    }
  }

  List<Widget> _buildFeedSlivers() {
    final threads = _viewModel.visibleThreads;
    if (threads.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyView(
            icon: Icons.forum_outlined,
            message: _viewModel.emptyMessage,
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.only(top: 2, bottom: 16),
        sliver: SliverList.builder(
          itemCount: threads.length + (_viewModel.hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == threads.length) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: _viewModel.isLoadingMore
                      ? const CircularProgressIndicator()
                      : _viewModel.loadMoreError != null
                      ? Column(
                          children: [
                            Text(
                              _viewModel.loadMoreError!,
                              textAlign: TextAlign.center,
                            ),
                            TextButton(
                              onPressed: _viewModel.loadMore,
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        )
                      : TextButton(
                          onPressed: _viewModel.loadMore,
                          child: const Text('Muat utas lainnya'),
                        ),
                ),
              );
            }
            final t = threads[index];
            final isOwnPost = t.authorName == widget.currentUser.name;
            return ThreadCard(
              showCommunityLabel: true,
              thread: t,
              floating: false,
              isOwnPost: isOwnPost,
              isFollowed: _viewModel.isFollowing(t),
              onToggleFollow: () async {
                final callbackContext = context;
                final error = await _viewModel.toggleFollow(t);
                if (!callbackContext.mounted) return;
                if (error != null) {
                  AppSnackbar.showError(callbackContext, error);
                }
              },
              onOpenDetails: () => _openThreadDetails(t),
              onEdit: isOwnPost ? () => _editThread(t) : null,
              onDelete: isOwnPost ? () => _deleteThread(t) : null,
              onVote: isOwnPost
                  ? null
                  : (vote) async {
                      final callbackContext = context;
                      final error = await _viewModel.voteThread(
                        threadId: t.id,
                        userName: widget.currentUser.name,
                        vote: vote,
                      );
                      if (!callbackContext.mounted) return;
                      if (error != null) {
                        AppSnackbar.showError(callbackContext, error);
                      }
                    },
            );
          },
        ),
      ),
    ];
  }
}

class _FilterBarDelegate extends SliverPersistentHeaderDelegate {
  final Color backgroundColor;
  final Widget child;

  const _FilterBarDelegate({
    required this.backgroundColor,
    required this.child,
  });

  @override
  double get minExtent => 52;

  @override
  double get maxExtent => 52;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: backgroundColor,
        boxShadow: overlapsContent
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _FilterBarDelegate oldDelegate) {
    return true;
  }
}
