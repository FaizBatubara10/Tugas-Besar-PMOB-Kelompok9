import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/community.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/repositories/community_repository.dart';
import 'package:unand_space/presentation/screens/community/edit_community_screen.dart';
import 'package:unand_space/presentation/screens/community/manage_moderators_screen.dart';
import 'package:unand_space/presentation/screens/community/report_queue_screen.dart';
import 'package:unand_space/presentation/screens/community/rules_edit_screen.dart';
import 'package:unand_space/presentation/screens/create_thread_screen.dart';
import 'package:unand_space/presentation/screens/thread_detail_screen.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/theme/app_spacing.dart';
import 'package:unand_space/core/theme/app_text_styles.dart';
import 'package:unand_space/core/utils/image_source.dart';
import 'package:unand_space/core/utils/share_link.dart';
import 'package:unand_space/presentation/viewmodels/community_membership_view_model.dart';
import 'package:unand_space/presentation/viewmodels/threads_provider.dart';
import 'package:unand_space/presentation/widgets/community/category_badge.dart';
import 'package:unand_space/presentation/widgets/community/community_avatar.dart';
import 'package:unand_space/presentation/widgets/community/feedback_dialog.dart';
import 'package:unand_space/presentation/widgets/community/thread_widgets.dart';

enum _MenuAction { reports, edit, rules, moderators }

class CommunityDetailScreen extends StatefulWidget {
  const CommunityDetailScreen({super.key, required this.community});

  final Community community;

  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen>
    with SingleTickerProviderStateMixin {
  late Community _community = widget.community;
  late final TabController _tabs = TabController(length: 2, vsync: this);
  late Future<List<Moderator>> _moderators;
  late final ThreadsProvider _threads;

  bool get _canModerate =>
      _community.myRole == CommunityRole.creator ||
      _community.myRole == CommunityRole.moderator;

  @override
  void initState() {
    super.initState();

    final repo = context.read<CommunityRepository>();

    _moderators = repo.listModerators(widget.community.id);
    _threads = ThreadsProvider(
      repository: repo,
      communityId: widget.community.id,
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    _threads.dispose();
    super.dispose();
  }

  Future<void> _openEdit() async {
    final navigator = Navigator.of(context);

    final result = await navigator.push<CommunityFormResult>(
      MaterialPageRoute(
        builder: (_) => EditCommunityScreen(community: _community),
      ),
    );

    if (!mounted || result == null) return;

    if (result.deleted) {
      navigator.pop();
    } else if (result.community != null) {
      final updated = result.community!;
      setState(() {
        _community = Community(
          id: updated.id,
          name: updated.name,
          description: updated.description,
          category: updated.category,
          isPublic: updated.isPublic,
          iconUrl: updated.iconUrl,
          coverUrl: updated.coverUrl,
          rules: updated.rules,
          createdAt: updated.createdAt ?? _community.createdAt,
          creatorName: updated.creatorName ?? _community.creatorName,
          memberCount: updated.memberCount,
          myRole: updated.myRole != CommunityRole.guest
              ? updated.myRole
              : _community.myRole,
          isJoinedByDefault:
              updated.isJoinedByDefault || _community.isJoinedByDefault,
        );
      });
    }
  }

  Future<void> _openRules() async {
    final result = await Navigator.of(context).push<Community>(
      MaterialPageRoute(builder: (_) => RulesEditScreen(community: _community)),
    );

    if (!mounted || result == null) return;

    setState(() {
      _community = Community(
        id: result.id,
        name: result.name,
        description: result.description,
        category: result.category,
        isPublic: result.isPublic,
        iconUrl: result.iconUrl,
        coverUrl: result.coverUrl,
        rules: result.rules,
        createdAt: result.createdAt ?? _community.createdAt,
        creatorName: result.creatorName ?? _community.creatorName,
        memberCount: result.memberCount,
        myRole: result.myRole != CommunityRole.guest
            ? result.myRole
            : _community.myRole,
        isJoinedByDefault:
            result.isJoinedByDefault || _community.isJoinedByDefault,
      );
    });
  }

  Future<void> _openModerators() async {
    final repo = context.read<CommunityRepository>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ManageModeratorsScreen(community: _community),
      ),
    );

    if (!mounted) return;

    setState(() {
      _moderators = repo.listModerators(_community.id);
    });
  }

  Future<void> _openReports() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportQueueScreen(community: _community),
      ),
    );

    if (!mounted) return;

    _threads.load();
  }

  Future<void> _openCreateCommunityThread() async {
    final created = await Navigator.of(context).push<ThreadPost>(
      MaterialPageRoute(
        builder: (_) => CreateThreadScreen(
          author: UserProfile.current,
          initialCommunity: _community.name,
        ),
      ),
    );

    if (!mounted || created == null) return;

    _threads.load();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Utas berhasil diposting di ${_community.name}!'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  PopupMenuItem<_MenuAction> _item(
    _MenuAction value,
    IconData icon,
    String label,
  ) {
    return PopupMenuItem<_MenuAction>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: AppSpacing.md),
          Text(label),
        ],
      ),
    );
  }

  Widget? _menu() {
    if (!_canModerate) return null;

    final isCreator = _community.myRole == CommunityRole.creator;

    return PopupMenuButton<_MenuAction>(
      icon: const Icon(Icons.more_vert),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      onSelected: (action) {
        switch (action) {
          case _MenuAction.reports:
            _openReports();
            break;
          case _MenuAction.edit:
            _openEdit();
            break;
          case _MenuAction.rules:
            _openRules();
            break;
          case _MenuAction.moderators:
            _openModerators();
            break;
        }
      },
      itemBuilder: (_) => <PopupMenuEntry<_MenuAction>>[
        _item(_MenuAction.reports, Icons.flag_outlined, 'Antrean Laporan'),
        if (isCreator) ...[
          const PopupMenuDivider(),
          _item(_MenuAction.edit, Icons.edit_outlined, 'Ubah Komunitas'),
          _item(_MenuAction.rules, Icons.gavel_outlined, 'Atur Aturan'),
          _item(
            _MenuAction.moderators,
            Icons.admin_panel_settings_outlined,
            'Kelola Moderator',
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final menu = _menu();
    final isMember =
        context.watch<CommunityMembershipViewModel>().isMember(_community);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colors.onSurface,
        title: Text(
          'Komunitas',
          style: theme.textTheme.titleLarge?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          ?menu,
        ],
      ),
      floatingActionButton: isMember
          ? FloatingActionButton.extended(
              onPressed: _openCreateCommunityThread,
              backgroundColor: context.adaptivePrimary,
              foregroundColor: context.adaptiveOnPrimary,
              icon: const Icon(Icons.edit_outlined),
              label: const Text(
                'Buat Utas',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DetailHeader(community: _community),
                        TabBar(
                          controller: _tabs,
                          tabs: const [
                            Tab(text: 'Utas'),
                            Tab(text: 'Tentang'),
                          ],
                          labelColor: colors.primary,
                          indicatorColor: colors.primary,
                          unselectedLabelColor: colors.onSurfaceVariant,
                          dividerColor: colors.outline,
                        ),
                        ListenableBuilder(
                          listenable: _tabs,
                          builder: (_, _) {
                            if (_tabs.index == 0) {
                              return ChangeNotifierProvider.value(
                                value: _threads,
                                child: _ThreadsTab(
                                  communityName: _community.name,
                                  canModerate: _canModerate,
                                ),
                              );
                            }

                            return _AboutTab(
                              community: _community,
                              moderators: _moderators,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailHeader extends StatelessWidget {
  const _DetailHeader({required this.community});

  final Community community;

  void _onJoin(BuildContext context) {
    context.read<CommunityMembershipViewModel>().join(community);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kamu bergabung ke ${community.name}.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _onLeave(BuildContext context) async {
    final vm = context.read<CommunityMembershipViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    if (!vm.canLeave(community)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Pembuat dan moderator tidak bisa keluar dari komunitasnya.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari komunitas?'),
        content: Text(
          'Kamu tidak akan lagi menerima kabar dari '
          '"${community.name}".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    vm.leave(community);

    messenger.showSnackBar(
      SnackBar(
        content: Text('Kamu keluar dari ${community.name}.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cover = imageProviderFor(community.coverUrl);

    const half = AppSpacing.iconAvatar / 2;

    final vm = context.watch<CommunityMembershipViewModel>();
    final joined = vm.isMember(community);
    final memberCount = vm.memberCountOf(community);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: half),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AspectRatio(
                aspectRatio: AppSpacing.coverAspectRatio,
                child: cover != null
                    ? Image(image: cover, fit: BoxFit.cover)
                    : Container(
                        color: context.adaptiveSurfaceAlt,
                        child: Icon(
                          Icons.groups,
                          size: 48,
                          color: context.adaptivePrimary,
                        ),
                      ),
              ),
              Positioned(
                left: AppSpacing.lg,
                bottom: -half,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: CommunityAvatar(
                    community: community,
                    radius: half - 3,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      community.name,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  CategoryBadge(label: community.category.label),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                community.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    '$memberCount Anggota',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        if (joined) {
                          _onLeave(context);
                        } else {
                          _onJoin(context);
                        }
                      },
                      icon: Icon(
                        joined ? Icons.check : Icons.person_add_alt,
                        size: 18,
                      ),
                      label: Text(
                        joined ? 'Mengikuti' : 'Bergabung',
                        style: joined
                            ? AppTextStyles.button.copyWith(
                                color: context.adaptivePrimary,
                              )
                            : AppTextStyles.button,
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: joined
                            ? context.adaptiveSurfaceAlt
                            : context.adaptivePrimary,
                        foregroundColor: joined
                            ? context.adaptivePrimary
                            : context.adaptiveOnPrimary,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  _OutlinedIconBox(
                    icon: Icons.notifications_none,
                    onTap: () {},
                  ),
                  const SizedBox(width: AppSpacing.md),
                  _OutlinedIconBox(
                    icon: Icons.share_outlined,
                    onTap: () => ShareLink.share(
                      context,
                      text:
                          'Gabung komunitas ${community.name} di UnandSpace:\n${ShareLink.community(community.id)}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ],
    );
  }
}

class _OutlinedIconBox extends StatelessWidget {
  const _OutlinedIconBox({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      width: 48,
      height: 48,
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          side: BorderSide(color: colors.outline),
        ),
        child: InkWell(
          onTap: onTap,
          child: Icon(icon, size: 22, color: colors.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// Tab Utas: banner utas tersemat, lalu daftar utas.
class _ThreadsTab extends StatelessWidget {
  const _ThreadsTab({required this.communityName, required this.canModerate});

  final String communityName;
  final bool canModerate;

  Future<void> _togglePin(BuildContext context, ThreadPost thread) async {
    final provider = context.read<ThreadsProvider>();
    final wasPinned = thread.isPinned;

    final ok = wasPinned
        ? await provider.unpin(thread.id)
        : await provider.pin(thread.id);

    if (!context.mounted) return;

    if (ok) {
      await FeedbackDialog.success(
        context,
        title: wasPinned ? 'Sematan dilepas' : 'Utas disematkan',
        message: wasPinned
            ? 'Utas tidak lagi disematkan di komunitas.'
            : 'Utas ditampilkan di bagian atas komunitas.',
      );
    } else {
      await FeedbackDialog.error(
        context,
        title: wasPinned ? 'Gagal melepas sematan' : 'Gagal menyematkan utas',
        message: provider.actionError ?? 'Terjadi kesalahan. Coba lagi.',
      );
    }
  }

  Widget? _menuFor(BuildContext context, ThreadPost thread) {
    if (!canModerate) return null;

    return ThreadMenuButton(
      isPinned: thread.isPinned,
      onTogglePin: () {
        _togglePin(context, thread);
      },
    );
  }

  Future<void> _openThreadDetail(
    BuildContext context,
    ThreadPost thread,
  ) async {
    final provider = context.read<ThreadsProvider>();
    final currentUser = UserProfile.current;
    final syncedThread = thread.copyWith(community: communityName);
    ThreadRepository.instance.upsertThread(syncedThread);

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ThreadDetailScreen(
          thread: syncedThread,
          currentUser: currentUser,
          isOwnPost: syncedThread.authorName == currentUser.name,
          isFollowed: false,
          onToggleFollow: () {},
        ),
      ),
    );

    if (!context.mounted) return;
    await provider.load();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ThreadsProvider>();

    if (provider.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.xl * 2),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.loadError != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Text(
              provider.loadError!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
            ),
            TextButton(
              onPressed: provider.load,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    if (provider.threads.isEmpty) {
      return const _ThreadsEmptyState();
    }

    final pinned = provider.pinned;

    return Padding(
      padding: const EdgeInsets.only(bottom: 88),
      child: Column(
        children: [
          if (pinned != null)
            PinnedThreadBanner(
              thread: pinned,
              communityName: communityName,
              menu: _menuFor(context, pinned),
              onTap: () => _openThreadDetail(context, pinned),
            ),
          for (final thread in provider.regular)
            ThreadCard(
              thread: thread,
              menu: _menuFor(context, thread),
              onTap: () => _openThreadDetail(context, thread),
            ),
        ],
      ),
    );
  }
}

/// Tampilan saat komunitas belum memiliki utas.
class _ThreadsEmptyState extends StatelessWidget {
  const _ThreadsEmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.xl * 2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.forum_outlined, size: 56, color: colors.onSurfaceVariant),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Belum ada utas',
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Jadilah yang pertama memulai diskusi di komunitas ini.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime date) {
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class _AboutTab extends StatelessWidget {
  const _AboutTab({required this.community, required this.moderators});

  final Community community;
  final Future<List<Moderator>> moderators;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rules = community.rules;
    final created = community.createdAt;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle('Informasi Komunitas'),
          if (created != null)
            _InfoRow(
              Icons.calendar_today_outlined,
              'Tanggal Dibuat',
              _formatDate(created),
            ),
          _InfoRow(
            Icons.category_outlined,
            'Kategori',
            community.category.label,
          ),
          const SizedBox(height: AppSpacing.lg),
          const _SectionTitle('Deskripsi'),
          Text(
            community.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const _SectionTitle('Tim Moderator Komunitas'),
          FutureBuilder<List<Moderator>>(
            future: moderators,
            builder: (context, snapshot) {
              final list = snapshot.data;

              if (list == null) {
                if (snapshot.hasError) {
                  return Text(
                    'Gagal memuat moderator',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface,
                    ),
                  );
                }

                return const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (list.isEmpty) {
                return Text(
                  'Belum ada data moderator.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                );
              }

              return Column(
                children: [
                  for (final moderator in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: colors.surfaceContainerHighest,
                            foregroundColor: colors.primary,
                            child: Text(
                              moderator.name.isEmpty
                                  ? '?'
                                  : moderator.name
                                        .substring(0, 1)
                                        .toUpperCase(),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  moderator.name,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  moderator.isCreator
                                      ? 'Pembuat komunitas'
                                      : 'Moderator',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          CategoryBadge(
                            label: moderator.isCreator ? 'Pembuat' : 'Mod',
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          if (rules != null && rules.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            const _SectionTitle('Aturan Komunitas'),
            Text(
              rules,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: theme.textTheme.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 20, color: colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
