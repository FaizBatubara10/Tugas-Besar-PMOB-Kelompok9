// lib/screens/community/community_explore_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/data/community_dummy_data.dart';
import 'package:unand_space/models/community.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/repositories/community_repository.dart';
import 'package:unand_space/screens/community/community_detail_screen.dart';
import 'package:unand_space/screens/community/create_community_screen.dart';
import 'package:unand_space/routes/app_routes.dart';
import 'package:unand_space/theme/app_colors.dart';
import 'package:unand_space/theme/app_spacing.dart';
import 'package:unand_space/theme/app_text_styles.dart';
import 'package:unand_space/viewmodels/community_membership_view_model.dart';
import 'package:unand_space/viewmodels/notification_view_model.dart';
import 'package:unand_space/widgets/app_bottom_nav.dart';
import 'package:unand_space/widgets/community/community_avatar.dart';
import 'package:unand_space/widgets/community/community_join_button.dart';

/// Lebar maksimum konten: cukup lebar untuk web, tetap pas di ponsel.
const double _kMaxContentWidth = 1280;

/// Batas lebar konten (bukan lebar layar) untuk berpindah jumlah kolom.
const double _kTwoColumnBreakpoint = 560;
const double _kThreeColumnBreakpoint = 900;

/// Lebar layar (bukan konten) mulai dari mana tampilan diperbesar.
const double _kWideScreenWidth = 900;

/// Gabungkan komunitas dari repository dengan data dummy (tanpa duplikat id).
/// Hapus pemanggilan ini kalau dummy sudah dipindah ke CommunityRepository.
List<Community> _withDummy(List<Community> fromRepo) {
  final ids = fromRepo.map((c) => c.id).toSet();
  return [
    ...fromRepo,
    ...kDummyCommunities.where((c) => !ids.contains(c.id)),
  ];
}

/// Titik awal workflow Buat Komunitas.
class CommunityExploreScreen extends StatefulWidget {
  const CommunityExploreScreen({super.key});

  @override
  State<CommunityExploreScreen> createState() => _CommunityExploreScreenState();
}

class _CommunityExploreScreenState extends State<CommunityExploreScreen> {
  late Future<List<Community>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<CommunityRepository>().list();
  }

  void _reload() {
    setState(() {
      _future = context.read<CommunityRepository>().list();
    });
  }

  Future<void> _openDetail(Community community) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CommunityDetailScreen(community: community),
      ),
    );
    // Detail bisa mengubah atau menghapus komunitas, jadi muat ulang daftar.
    if (mounted) _reload();
  }

  Future<void> _openCreate() async {
    final result = await Navigator.of(context).push<CommunityFormResult>(
      MaterialPageRoute(builder: (_) => const CreateCommunityScreen()),
    );
    if (!mounted) return;
    _reload();
    final created = result?.community;
    if (created != null) await _openDetail(created);
  }

  void _onNavTap(int index) {
    switch (index) {
      case 0:
        Navigator.of(context)
            .pushNamedAndRemoveUntil<void>(AppRoutes.home, (_) => false);
        return;
      case 1:
        return;
      case 2:
        Navigator.pushNamed(context, AppRoutes.notification);
        return;
      case 3:
        Navigator.of(context)
            .pushNamed<void>(AppRoutes.profile, arguments: UserProfile.demo);
        return;
    }
  }

  Future<void> _openCreateThread() async {
    final created = await Navigator.of(context).pushNamed<ThreadPost>(
      AppRoutes.createThread,
      arguments: UserProfile.demo,
    );
    if (!mounted || created == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Postingan berhasil dibuat!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= _kWideScreenWidth;
    final unread = context.watch<NotificationViewModel>().unreadCount;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: _kMaxContentWidth,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Jelajah Komunitas',
                          style: AppTextStyles.appBarTitle
                              .copyWith(fontSize: wide ? 24 : null),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _openCreate,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Buat', style: AppTextStyles.button),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: FutureBuilder<List<Community>>(
                    future: _future,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snap.hasError) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Gagal memuat komunitas',
                                style: AppTextStyles.body,
                              ),
                              TextButton(
                                onPressed: _reload,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        );
                      }
                      return _ExploreBody(
                        communities: _withDummy(snap.data ?? const []),
                        onOpen: _openDetail,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      // Di layar lebar, menu bawah dibatasi selebar konten dan di tengah,
      // supaya ikonnya tidak tersebar sampai ke tepi layar.
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.outline)),
        ),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
            child: AppBottomNav(
              currentIndex: 1,
              unreadCount: unread,
              onTap: _onNavTap,
              onCreate: _openCreateThread,
            ),
          ),
        ),
      ),
    );
  }
}

/// Filter kategori pada chip di bawah kolom cari.
/// Semua kategori di [CommunityCategory] punya chip sendiri.
enum _CategoryFilter {
  all('Semua', null),
  fakultas('Fakultas', CommunityCategory.bem),
  hima('HIMA', CommunityCategory.hima),
  ukm('UKM Kampus', CommunityCategory.ukm),
  studyGroup('Belajar & Riset', CommunityCategory.studyGroup),
  hobby('Minat & Hobi', CommunityCategory.hobby);

  const _CategoryFilter(this.label, this.category);
  final String label;
  final CommunityCategory? category;
}

enum _SortMode {
  popular('Anggota terbanyak'),
  name('Nama A–Z'),
  newest('Terbaru');

  const _SortMode(this.label);
  final String label;
}

class _ExploreBody extends StatefulWidget {
  const _ExploreBody({required this.communities, required this.onOpen});

  final List<Community> communities;
  final ValueChanged<Community> onOpen;

  @override
  State<_ExploreBody> createState() => _ExploreBodyState();
}

class _ExploreBodyState extends State<_ExploreBody> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  _CategoryFilter _filter = _CategoryFilter.all;
  _SortMode _sort = _SortMode.popular;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Community> _visible(CommunityMembershipViewModel vm) {
    final q = _query.trim().toLowerCase();
    final list = widget.communities.where((c) {
      if (_filter.category != null && c.category != _filter.category) {
        return false;
      }
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          c.description.toLowerCase().contains(q) ||
          c.category.label.toLowerCase().contains(q);
    }).toList();

    switch (_sort) {
      case _SortMode.popular:
        list.sort(
            (a, b) => vm.memberCountOf(b).compareTo(vm.memberCountOf(a)));
      case _SortMode.name:
        list.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case _SortMode.newest:
        list.sort((a, b) {
          final ad = a.createdAt;
          final bd = b.createdAt;
          if (ad == null && bd == null) return 0;
          if (ad == null) return 1;
          if (bd == null) return -1;
          return bd.compareTo(ad);
        });
    }
    return list;
  }

  void _openMyCommunities() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _MyCommunitiesScreen(
          communities: widget.communities,
          onOpen: widget.onOpen,
        ),
      ),
    );
  }

  void _clearSearch() {
    _searchCtrl.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    // Skala teks layar lebar diatur global di main.dart.
    final wide = MediaQuery.sizeOf(context).width >= _kWideScreenWidth;
    return _buildList(context, wide);
  }

  Widget _buildList(BuildContext context, bool wide) {
    final vm = context.watch<CommunityMembershipViewModel>();
    final mine = vm.memberOf(widget.communities);
    final visible = _visible(vm);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _query = v),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Cari komunitas, himpunan, atau UKM...',
            hintStyle: AppTextStyles.helper,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_query.isNotEmpty)
                  IconButton(
                    tooltip: 'Hapus pencarian',
                    icon: const Icon(Icons.close),
                    onPressed: _clearSearch,
                  ),
                PopupMenuButton<_SortMode>(
                  tooltip: 'Urutkan',
                  icon: const Icon(Icons.tune),
                  onSelected: (m) => setState(() => _sort = m),
                  itemBuilder: (_) => [
                    for (final m in _SortMode.values)
                      CheckedPopupMenuItem<_SortMode>(
                        value: m,
                        checked: _sort == m,
                        child: Text(m.label),
                      ),
                  ],
                ),
              ],
            ),
            filled: true,
            fillColor: AppColors.surfaceTint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: const BorderSide(color: AppColors.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: const BorderSide(color: AppColors.outline),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in _CategoryFilter.values)
                _FilterChip(
                  f.label,
                  selected: _filter == f,
                  onTap: () => setState(() => _filter = f),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // ─── Komunitas Saya ──────────────────────────────────────────────
        Row(
          children: [
            const Icon(Icons.stars_outlined, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            const Expanded(
              child: Text(
                'Komunitas Saya',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: mine.isEmpty ? null : _openMyCommunities,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Lihat Semua (${mine.length})',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (mine.isEmpty)
          const Text(
            'Kamu belum bergabung ke komunitas mana pun. Pilih komunitas di bawah atau tekan + Buat.',
            style: AppTextStyles.body,
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth >= _kTwoColumnBreakpoint) {
                // Web / tablet: tampilkan semua kartu, tanpa geser horizontal.
                return Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final c in mine)
                      SizedBox(
                        height: wide ? 172 : 140,
                        child: _MyCommunityCard(
                          community: c,
                          memberCount: vm.memberCountOf(c),
                          width: wide ? 270 : 220,
                          large: wide,
                          onTap: () => widget.onOpen(c),
                        ),
                      ),
                  ],
                );
              }
              // Ponsel: satu baris kartu yang bisa digeser ke samping.
              final cardWidth = box.maxWidth * 0.4;
              return SizedBox(
                height: 132,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: mine.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.md),
                  itemBuilder: (_, i) => _MyCommunityCard(
                    community: mine[i],
                    memberCount: vm.memberCountOf(mine[i]),
                    width: cardWidth,
                    onTap: () => widget.onOpen(mine[i]),
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: AppSpacing.xl),

        // ─── Temukan Komunitas ───────────────────────────────────────────
        Row(
          children: [
            const Expanded(
              child: Text(
                'Temukan Komunitas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              '${visible.length} komunitas',
              style: AppTextStyles.helper,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(
              child: Text(
                'Komunitas tidak ditemukan.',
                style: AppTextStyles.body,
              ),
            ),
          )
        else
          _CommunityGrid(
            communities: visible,
            memberCountOf: vm.memberCountOf,
            onOpen: widget.onOpen,
            large: wide,
          ),
      ],
    );
  }
}

/// Halaman "Lihat Semua" untuk komunitas yang diikuti pengguna.
class _MyCommunitiesScreen extends StatelessWidget {
  const _MyCommunitiesScreen({
    required this.communities,
    required this.onOpen,
  });

  final List<Community> communities;
  final ValueChanged<Community> onOpen;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CommunityMembershipViewModel>();
    final mine = vm.memberOf(communities)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final wide = MediaQuery.sizeOf(context).width >= _kWideScreenWidth;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Komunitas Saya (${mine.length})'),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
            child: mine.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        'Kamu belum bergabung ke komunitas mana pun.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      _CommunityGrid(
                        communities: mine,
                        memberCountOf: vm.memberCountOf,
                        onOpen: onOpen,
                        large: wide,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip(this.label, {required this.onTap, this.selected = false});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: ActionChip(
        label: Text(label),
        onPressed: onTap,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: selected ? AppColors.onPrimary : AppColors.textPrimary,
        ),
        backgroundColor: selected ? AppColors.primary : AppColors.chip,
        side: BorderSide.none,
        shape: const StadiumBorder(),
      ),
    );
  }
}

class _MyCommunityCard extends StatelessWidget {
  const _MyCommunityCard({
    required this.community,
    required this.memberCount,
    required this.width,
    required this.onTap,
    this.large = false,
  });

  final Community community;
  final int memberCount;
  final double width;
  final VoidCallback onTap;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          side: const BorderSide(color: AppColors.outline),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CommunityAvatar(community: community, radius: large ? 30 : 22),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  community.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '$memberCount Anggota',
                  style: AppTextStyles.helper,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Daftar komunitas responsif: 1 kolom di ponsel, 2 di tablet, 3 di web lebar.
class _CommunityGrid extends StatelessWidget {
  const _CommunityGrid({
    required this.communities,
    required this.memberCountOf,
    required this.onOpen,
    this.large = false,
  });

  final List<Community> communities;
  final int Function(Community) memberCountOf;
  final ValueChanged<Community> onOpen;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth >= _kThreeColumnBreakpoint
            ? 3
            : box.maxWidth >= _kTwoColumnBreakpoint
                ? 2
                : 1;
        final rows = <Widget>[];
        for (var i = 0; i < communities.length; i += columns) {
          final slice = communities.skip(i).take(columns).toList();
          rows.add(
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = 0; j < columns; j++) ...[
                      if (j > 0) const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: j < slice.length
                            ? _CommunityTile(
                                community: slice[j],
                                memberCount: memberCountOf(slice[j]),
                                onTap: () => onOpen(slice[j]),
                                large: large,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }
        return Column(children: rows);
      },
    );
  }
}

/// Kartu komunitas pada daftar "Temukan Komunitas", lengkap dengan tombol
/// Gabung / Bergabung. [large] dipakai di layar lebar (web).
class _CommunityTile extends StatelessWidget {
  const _CommunityTile({
    required this.community,
    required this.memberCount,
    required this.onTap,
    this.large = false,
  });

  final Community community;
  final int memberCount;
  final VoidCallback onTap;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(large ? AppSpacing.lg : AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CommunityAvatar(community: community, radius: large ? 30 : 24),
              SizedBox(width: large ? AppSpacing.lg : AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      community.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: large ? 16 : null,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      community.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.helper,
                    ),
                    SizedBox(height: large ? AppSpacing.md : AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                community.category.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.helper,
                              ),
                              Text(
                                '$memberCount Anggota',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.helper,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        CommunityJoinButton(
                          community: community,
                          height: large ? 40 : 34,
                        ),
                      ],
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