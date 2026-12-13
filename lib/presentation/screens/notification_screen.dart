import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/community.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/models/notification_item.dart';
import 'package:unand_space/repositories/community_repository.dart';
import 'package:unand_space/config/routing/app_routes.dart';
import 'package:unand_space/presentation/screens/community/community_detail_screen.dart';
import 'package:unand_space/presentation/screens/my_reports_screen.dart';
import 'package:unand_space/presentation/screens/thread_detail_screen.dart';
import 'package:unand_space/presentation/viewmodels/notification_view_model.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/presentation/widgets/app_bottom_nav.dart';
import 'package:unand_space/notification_service.dart';

import 'main_shell.dart';

/// Halaman Notifikasi UnandSpace.
/// Status notifikasi tetap sinkron dengan global Provider.
class NotificationScreen extends StatelessWidget {
  final bool showBottomNav;
  const NotificationScreen({super.key, this.showBottomNav = true});

  @override
  Widget build(BuildContext context) {
    return _NotificationBody(showBottomNav: showBottomNav);
  }
}

const _repliesTypes = {NotifType.reply, NotifType.mention};

const _activityTypes = {
  NotifType.announcement,
  NotifType.event,
  NotifType.moderation,
  NotifType.like,
  NotifType.verification,
};

List<NotificationItem> _only(
  List<NotificationItem> items,
  Set<NotifType> types,
) => items.where((n) => types.contains(n.type)).toList();

class _NotificationBody extends StatefulWidget {
  final bool showBottomNav;
  const _NotificationBody({this.showBottomNav = true});

  @override
  State<_NotificationBody> createState() => _NotificationBodyState();
}

class _NotificationBodyState extends State<_NotificationBody>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _activeTab = 0;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this);

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() => _activeTab = _tabController.index);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationViewModel>().refresh();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onNavTap(int index) {
    if (index == 2) return;

    if (index == 0 || index == 1) {
      Navigator.of(context).pushNamedAndRemoveUntil<void>(
        index == 0 ? AppRoutes.home : AppRoutes.communities,
        (_) => false,
      );
      return;
    }

    Navigator.of(context)
        .pushNamed<void>(AppRoutes.profile, arguments: UserProfile.current);
  }

  Future<void> _openCreateForm() async {
    final vm = context.read<NotificationViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final created = await Navigator.pushNamed<ThreadPost>(
      context,
      AppRoutes.createThread,
      arguments: UserProfile.current,
    );

    if (!mounted || created == null) return;

    vm.refresh();

    messenger.showSnackBar(
      const SnackBar(content: Text('Postingan berhasil dibuat!')),
    );
  }

  Future<void> _handleNotifTap(
    BuildContext context,
    NotificationViewModel vm,
    String id,
  ) async {
    vm.markAsRead(id);

    final item = vm.getById(id);
    if (item == null) return;

    switch (item.destination) {
      case NotifDestination.thread:
        final destId = item.destinationId;
        if (destId == null) return;

        final ThreadPost? post = await ThreadRepository.instance
            .fetchThreadById(destId);

        if (!context.mounted) return;

        if (post == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Utas tidak lagi tersedia.')),
          );
          return;
        }

        final thread = post;

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ThreadDetailScreen(
              thread: thread,
              currentUser: UserProfile.current,
              isOwnPost: thread.authorName == UserProfile.current.name,
              isFollowed: false,
              onToggleFollow: () {},
            ),
          ),
        );

        if (context.mounted) {
          vm.refresh();
        }
        break;

      case NotifDestination.community:
        final destId = item.destinationId;
        if (destId == null) return;

        final repo = context.read<CommunityRepository>();
        final communities = await repo.list();

        Community? community;

        for (final c in communities) {
          if (c.id == destId) {
            community = c;
          }
        }

        if (!context.mounted) return;

        if (community == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Komunitas tidak ditemukan.')),
          );
          return;
        }

        final target = community;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CommunityDetailScreen(community: target),
          ),
        );
        break;

      case NotifDestination.myReports:
        if (context.mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MyReportsScreen()),
          );

          if (context.mounted) {
            vm.refresh();
          }
        }
        break;

      case NotifDestination.communityExplore:
        if (context.mounted) {
          final shell = MainShell.maybeOf(context);
          if (shell != null) {
            shell.setTab(1);
          } else {
            Navigator.pushNamed(context, AppRoutes.communities);
          }
        }
        break;

      case NotifDestination.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FaizThemed(child: Builder(builder: _buildThemed));
  }

  Widget _buildThemed(BuildContext context) {
    final vm = context.watch<NotificationViewModel>();
    final unread = vm.unreadCount;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: _buildAppBar(context, unread, vm),
      body: ResponsiveCenter(
        maxWidth: AppBreakpoints.feedMaxWidth,
        child: Column(
          children: [
            Container(
              color: theme.scaffoldBackgroundColor,
              padding: const EdgeInsets.fromLTRB(0, 0, 0, 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _TabChip(
                      label: 'Semua',
                      selected: _activeTab == 0,
                      onTap: () {
                        _tabController.animateTo(0);
                        setState(() => _activeTab = 0);
                      },
                    ),
                    const SizedBox(width: 8),
                    _TabChip(
                      label: 'Balasan & Disebut',
                      selected: _activeTab == 1,
                      onTap: () {
                        _tabController.animateTo(1);
                        setState(() => _activeTab = 1);
                      },
                    ),
                    const SizedBox(width: 8),
                    _TabChip(
                      label: 'Aktivitas Komunitas',
                      selected: _activeTab == 2,
                      onTap: () {
                        _tabController.animateTo(2);
                        setState(() => _activeTab = 2);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const _FcmRegistrationCard(),
            Divider(height: 1, color: theme.dividerColor),
            Expanded(
              child: vm.isLoading && vm.items.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : vm.errorMessage != null && vm.items.isEmpty
                  ? _ErrorNotif(message: vm.errorMessage!, onRetry: vm.refresh)
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _NotifList(
                          todayItems: vm.todayItems,
                          previousItems: vm.previousItems,
                          allRead: vm.allRead,
                          onRefresh: vm.refresh,
                          hasMore: vm.hasMore,
                          onLoadMore: vm.loadMore,
                          onTap: (id) => _handleNotifTap(context, vm, id),
                        ),
                        _NotifList(
                          todayItems: _only(vm.todayItems, _repliesTypes),
                          previousItems: _only(vm.previousItems, _repliesTypes),
                          allRead: vm.allRead,
                          onRefresh: vm.refresh,
                          hasMore: vm.hasMore,
                          onLoadMore: vm.loadMore,
                          onTap: (id) => _handleNotifTap(context, vm, id),
                        ),
                        _NotifList(
                          todayItems: _only(vm.todayItems, _activityTypes),
                          previousItems: _only(
                            vm.previousItems,
                            _activityTypes,
                          ),
                          allRead: vm.allRead,
                          onRefresh: vm.refresh,
                          hasMore: vm.hasMore,
                          onLoadMore: vm.loadMore,
                          onTap: (id) => _handleNotifTap(context, vm, id),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? AppBottomNav(
              currentIndex: 2,
              unreadCount: unread,
              onTap: _onNavTap,
              onCreate: _openCreateForm,
            )
          : null,
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    int unread,
    NotificationViewModel vm,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AppBar(
      backgroundColor: theme.scaffoldBackgroundColor,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      leading: widget.showBottomNav
          ? IconButton(
              icon: Icon(Icons.arrow_back, color: colors.onSurface),
              onPressed: () => Navigator.maybePop(context),
            )
          : null,
      title: Row(
        children: [
          ClipOval(
            child: Image.asset(
              'assets/images/logo.png',
              width: 30,
              height: 30,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'UnandSpace',
                style: TextStyle(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              Text(
                'Universitas Andalas',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: CircleAvatar(
            radius: 18,
            backgroundColor: colors.primaryContainer,
            child: Icon(
              Icons.person,
              color: colors.onPrimaryContainer,
              size: 20,
            ),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Notifikasi',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              if (unread > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$unread baru',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const Spacer(),
              if (!vm.allRead)
                GestureDetector(
                  onTap: vm.markAllAsRead,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.done_all, size: 13, color: colors.primary),
                      const SizedBox(width: 3),
                      Text(
                        'Tandai dibaca',
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Daftar notifikasi
// ─────────────────────────────────────────────────────────────────────────────

class _NotifList extends StatelessWidget {
  const _NotifList({
    required this.todayItems,
    required this.previousItems,
    required this.allRead,
    required this.onRefresh,
    required this.hasMore,
    required this.onLoadMore,
    required this.onTap,
  });

  final List<NotificationItem> todayItems;
  final List<NotificationItem> previousItems;
  final bool allRead;
  final Future<void> Function() onRefresh;
  final bool hasMore;
  final VoidCallback onLoadMore;
  final void Function(String id) onTap;

  @override
  Widget build(BuildContext context) {
    final empty = todayItems.isEmpty && previousItems.isEmpty;
    final todayUnread = todayItems.where((n) => !n.isRead).length;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: empty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.5,
                  child: const _EmptyNotif(),
                ),
                if (hasMore) _LoadMoreButton(onPressed: onLoadMore),
              ],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                if (todayItems.isNotEmpty) ...[
                  _SectionHeader(
                    label: 'HARI INI',
                    badge: todayUnread > 0 ? '$todayUnread baru' : null,
                  ),
                  ...todayItems.map((n) => _NotifTile(item: n, onTap: onTap)),
                ],
                if (previousItems.isNotEmpty) ...[
                  const _SectionHeader(label: 'SEBELUMNYA'),
                  ...previousItems.map(
                    (n) => _NotifTile(item: n, onTap: onTap),
                  ),
                ],
                if (hasMore) _LoadMoreButton(onPressed: onLoadMore),
                if (allRead && !hasMore) const _AllReadFooter(),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header seksi HARI INI / SEBELUMNYA
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, this.badge});

  final String label;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colors.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge!,
                style: TextStyle(
                  fontSize: 10,
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Kartu notifikasi
// ─────────────────────────────────────────────────────────────────────────────

class _NotifTile extends StatefulWidget {
  const _NotifTile({required this.item, required this.onTap});

  final NotificationItem item;
  final void Function(String) onTap;

  @override
  State<_NotifTile> createState() => _NotifTileState();
}

class _NotifTileState extends State<_NotifTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _dotController;
  late Animation<double> _dotFade;

  @override
  void initState() {
    super.initState();

    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
      value: widget.item.isRead ? 0.0 : 1.0,
    );

    _dotFade = CurvedAnimation(parent: _dotController, curve: Curves.easeOut);
  }

  @override
  void didUpdateWidget(_NotifTile oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!oldWidget.item.isRead && widget.item.isRead) {
      _dotController.reverse();
    } else if (oldWidget.item.isRead && !widget.item.isRead) {
      _dotController.forward();
    }
  }

  @override
  void dispose() {
    _dotController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
      color: item.isRead
          ? theme.cardColor
          : colors.primary.withValues(alpha: 0.13),
      child: InkWell(
        onTap: () => widget.onTap(item.id),
        splashColor: colors.primary.withValues(alpha: 0.12),
        highlightColor: colors.primary.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _NotifAvatar(type: item.type),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurface,
                          height: 1.4,
                          fontWeight: item.isRead
                              ? FontWeight.w400
                              : FontWeight.w500,
                        ),
                        children: [
                          TextSpan(
                            text: item.actorName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: ' ${item.message}'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          item.timeAgo,
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (item.destination != NotifDestination.none) ...[
                          const SizedBox(width: 6),
                          Text(
                            '·',
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _destinationLabel(item.destination),
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              FadeTransition(
                opacity: _dotFade,
                child: Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 4, left: 8),
                  decoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _destinationLabel(NotifDestination dest) {
    switch (dest) {
      case NotifDestination.thread:
        return 'Lihat utas';
      case NotifDestination.community:
        return 'Lihat komunitas';
      case NotifDestination.myReports:
        return 'Lihat laporan';
      case NotifDestination.communityExplore:
        return 'Jelajahi komunitas';
      case NotifDestination.none:
        return '';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Avatar ikon notifikasi
// ─────────────────────────────────────────────────────────────────────────────

class _NotifAvatar extends StatelessWidget {
  const _NotifAvatar({required this.type});

  final NotifType type;

  @override
  Widget build(BuildContext context) {
    final cfg = _config(type, context);

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: cfg.bg, shape: BoxShape.circle),
      child: Icon(cfg.icon, color: cfg.fg, size: 22),
    );
  }

  _AvatarConfig _config(NotifType type, BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    switch (type) {
      case NotifType.moderation:
        return _AvatarConfig(
          icon: Icons.shield_outlined,
          bg: colors.primaryContainer,
          fg: colors.onPrimaryContainer,
        );

      case NotifType.reply:
        return _AvatarConfig(
          icon: Icons.person,
          bg: _tint(context, const Color(0xFFE8EAF6), bg: true),
          fg: _tint(context, const Color(0xFF3949AB)),
        );

      case NotifType.like:
        return _AvatarConfig(
          icon: Icons.arrow_upward,
          bg: _tint(context, const Color(0xFFFFF8E1), bg: true),
          fg: _tint(context, const Color(0xFFF9A825)),
        );

      case NotifType.announcement:
        return _AvatarConfig(
          icon: Icons.campaign_outlined,
          bg: colors.primaryContainer,
          fg: colors.onPrimaryContainer,
        );

      case NotifType.verification:
        return _AvatarConfig(
          icon: Icons.account_balance_outlined,
          bg: _tint(context, const Color(0xFFE8F5E9), bg: true),
          fg: _tint(context, const Color(0xFF2E7D32)),
        );

      case NotifType.mention:
        return _AvatarConfig(
          icon: Icons.alternate_email,
          bg: _tint(context, const Color(0xFFF3E5F5), bg: true),
          fg: _tint(context, const Color(0xFF7B1FA2)),
        );

      case NotifType.event:
        return _AvatarConfig(
          icon: Icons.event_outlined,
          bg: colors.primaryContainer,
          fg: colors.onPrimaryContainer,
        );
    }
  }
}

class _AvatarConfig {
  const _AvatarConfig({required this.icon, required this.bg, required this.fg});

  final IconData icon;
  final Color bg;
  final Color fg;
}

// ─────────────────────────────────────────────────────────────────────────────
// Chip tab notifikasi
// ─────────────────────────────────────────────────────────────────────────────

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? colors.onPrimary : colors.onSurface,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tampilan saat notifikasi kosong
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyNotif extends StatelessWidget {
  const _EmptyNotif();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                size: 40,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Belum Ada Notifikasi',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Notifikasi terbaru akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: colors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Footer ketika semua notifikasi sudah dibaca
// ─────────────────────────────────────────────────────────────────────────────

class _AllReadFooter extends StatelessWidget {
  const _AllReadFooter();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Column(
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 28,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            'Kamu sudah membaca semua notifikasi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tombol muat lebih banyak
// ─────────────────────────────────────────────────────────────────────────────

class _LoadMoreButton extends StatelessWidget {
  const _LoadMoreButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Center(
        child: TextButton(
          onPressed: onPressed,
          child: Text(
            'Muat Lebih Banyak',
            style: TextStyle(
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tampilan ketika terjadi error
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorNotif extends StatelessWidget {
  const _ErrorNotif({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 44, color: colors.error),
            const SizedBox(height: 12),
            Text(
              'Terjadi Kesalahan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Warna pastel avatar notifikasi: di mode gelap, latar dibuat transparan
/// dan ikon dicerahkan agar kontras tetap baik di atas permukaan gelap.
Color _tint(BuildContext context, Color base, {bool bg = false}) {
  if (!context.isDarkMode) return base;
  return bg
      ? base.withValues(alpha: 0.22)
      : Color.lerp(base, Colors.white, 0.45)!;
}

class _FcmRegistrationCard extends StatelessWidget {
  const _FcmRegistrationCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Status perangkat FCM', style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          ValueListenableBuilder<AuthorizationStatus?>(
            valueListenable: NotificationService.authorizationStatus,
            builder: (_, status, _) {
              return Text('Izin notifikasi: ${status ?? "belum diketahui"}');
            },
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<String?>(
            valueListenable: NotificationService.installationId,
            builder: (context, id, _) {
              if (id == null) {
                return const Text('Mendaftarkan perangkat ke FCM...');
              }
              return Row(
                children: [
                  Expanded(child: SelectableText(id)),
                  IconButton(
                    tooltip: 'Salin Installation ID',
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: id));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Installation ID berhasil disalin'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
