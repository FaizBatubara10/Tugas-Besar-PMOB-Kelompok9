import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/data/community_dummy_data.dart';
import 'package:unand_space/models/community.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/repositories/community_repository.dart';
import 'package:unand_space/presentation/screens/community/community_detail_screen.dart';
import 'package:unand_space/presentation/screens/community/create_community_screen.dart';
import 'package:unand_space/config/routing/app_routes.dart';
import 'package:unand_space/core/theme/app_spacing.dart';
import 'package:unand_space/core/theme/app_text_styles.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/presentation/viewmodels/community_membership_view_model.dart';
import 'package:unand_space/presentation/viewmodels/notification_view_model.dart';
import 'package:unand_space/presentation/widgets/app_bottom_nav.dart';
import 'package:unand_space/presentation/widgets/community/category_badge.dart';
import 'package:unand_space/presentation/widgets/community/community_avatar.dart';
import 'package:unand_space/presentation/widgets/community/community_join_button.dart';

/// Warna adaptif untuk halaman Jelajah Komunitas — tersinkron dengan AppTheme.
extension _CommunityExploreTheme on BuildContext {
  Color get _exploreBackground => adaptiveBackground;

  Color get _exploreSurface => adaptiveSurface;

  Color get _exploreChip => adaptiveSurfaceVariant;

  Color get _exploreOutline => adaptiveBorder;

  Color get _explorePrimary => adaptivePrimary;

  Color get _exploreTextPrimary => adaptiveTextPrimary;

  Color get _exploreTextSecondary => adaptiveTextSecondary;

  Color get _exploreTextHint => adaptiveTextHint;
}

const double _kMaxContentWidth = AppBreakpoints.maxAppWidth;
const double _kTwoColumnBreakpoint = AppBreakpoints.twoColumn;
const double _kThreeColumnBreakpoint = AppBreakpoints.threeColumn;
const double _kWideScreenWidth = AppBreakpoints.wideScreen;

/// Gabungkan data repository dan data dummy tanpa duplikasi ID.
List<Community> _withDummy(List<Community> fromRepo) {
  final ids = fromRepo.map((c) => c.id).toSet();

  return [...fromRepo, ...kDummyCommunities.where((c) => !ids.contains(c.id))];
}

/// Label singkat untuk badge kategori di kartu komunitas.
String _shortCategoryLabel(CommunityCategory category) {
  switch (category) {
    case CommunityCategory.hima:
      return 'HIMA';
    case CommunityCategory.bem:
      return 'Fakultas';
    case CommunityCategory.ukm:
      return 'UKM Kampus';
    case CommunityCategory.studyGroup:
      return 'Belajar & Riset';
    case CommunityCategory.hobby:
      return 'Minat & Hobi';
  }
}

class CommunityExploreScreen extends StatefulWidget {
  final bool showBottomNav;
  const CommunityExploreScreen({super.key, this.showBottomNav = true});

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

    if (mounted) _reload();
  }

  Future<void> _openCreate() async {
    final result = await Navigator.of(context).push<CommunityFormResult>(
      MaterialPageRoute(builder: (_) => const CreateCommunityScreen()),
    );

    if (!mounted) return;

    _reload();

    final created = result?.community;
    if (created != null) {
      await _openDetail(created);
    }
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
            .pushNamed<void>(AppRoutes.profile, arguments: UserProfile.current);
        return;
    }
  }

  Future<void> _openCreateThread() async {
    final created = await Navigator.of(context).pushNamed<ThreadPost>(
      AppRoutes.createThread,
      arguments: UserProfile.current,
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
      backgroundColor: context._exploreBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Jelajah Komunitas',
                          style: AppTextStyles.appBarTitle.copyWith(
                            fontSize: wide ? 24 : null,
                            color: context._exploreTextPrimary,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _openCreate,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Buat', style: AppTextStyles.button),
                        style: FilledButton.styleFrom(
                          backgroundColor: context._explorePrimary,
                          foregroundColor: context.adaptiveOnPrimary,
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
                              Text(
                                'Gagal memuat komunitas',
                                style: AppTextStyles.body(context).copyWith(
                                  color: context._exploreTextSecondary,
                                ),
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
      bottomNavigationBar: widget.showBottomNav
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: context._exploreSurface,
                border: Border(top: BorderSide(color: context._exploreOutline)),
              ),
              child: Align(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: _kMaxContentWidth),
                  child: AppBottomNav(
                    currentIndex: 1,
                    unreadCount: unread,
                    onTap: _onNavTap,
                    onCreate: _openCreateThread,
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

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

  List<Community> _filteredCommunities(
    CommunityMembershipViewModel membership,
  ) {
    final query = _query.trim().toLowerCase();

    final result = widget.communities.where((community) {
      final matchesQuery =
          query.isEmpty ||
          community.name.toLowerCase().contains(query) ||
          community.description.toLowerCase().contains(query);

      final matchesCategory =
          _filter.category == null || community.category == _filter.category;

      return matchesQuery && matchesCategory;
    }).toList();

    switch (_sort) {
      case _SortMode.popular:
        result.sort((a, b) => b.memberCount.compareTo(a.memberCount));
        break;

      case _SortMode.name:
        result.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        break;

      case _SortMode.newest:
        result.sort((a, b) => b.id.compareTo(a.id));
        break;
    }

    // Komunitas yang diikuti selalu di atas. Urutan di dalam tiap kelompok
    // tetap mengikuti pilihan urutan, jadi komunitas yang tidak diikuti lagi
    // kembali ke kelompok bawah di posisi biasanya.
    return [
      ...result.where(membership.isMember),
      ...result.where((community) => !membership.isMember(community)),
    ];
  }

  void _openMyCommunities() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _MyCommunitiesScreen(
          communities: widget.communities,
          onOpen: widget.onOpen,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final membershipVM = context.watch<CommunityMembershipViewModel>();
    final wide = MediaQuery.sizeOf(context).width >= _kWideScreenWidth;

    final visible = _filteredCommunities(membershipVM);

    final mine = membershipVM.memberOf(widget.communities)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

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
          onChanged: (value) {
            setState(() {
              _query = value;
            });
          },
          style: TextStyle(color: context._exploreTextPrimary),
          decoration: InputDecoration(
            hintText: 'Cari komunitas...',
            hintStyle: TextStyle(color: context._exploreTextHint),
            prefixIcon: Icon(
              Icons.search,
              color: context._exploreTextSecondary,
            ),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {
                        _query = '';
                      });
                    },
                    icon: Icon(
                      Icons.close,
                      color: context._exploreTextSecondary,
                    ),
                  )
                : null,
            filled: true,
            fillColor: context._exploreSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              borderSide: BorderSide(color: context._exploreOutline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              borderSide: BorderSide(color: context._exploreOutline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              borderSide: BorderSide(
                color: context._explorePrimary,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final category in _CategoryFilter.values)
                _FilterChip(
                  category.label,
                  selected: _filter == category,
                  onTap: () {
                    setState(() {
                      _filter = category;
                    });
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // --- SECTION: Komunitas Saya (hanya muncul kalau sudah bergabung) ---
        if (mine.isNotEmpty) ...[
          Row(
            children: [
              Icon(Icons.stars, color: context._explorePrimary, size: 20),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Komunitas Saya',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: context._exploreTextPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: _openMyCommunities,
                child: Text(
                  'Lihat Semua (${mine.length})',
                  style: TextStyle(
                    color: context._explorePrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 128,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: mine.length,
              itemBuilder: (context, index) {
                final community = mine[index];
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.md),
                  child: _MyCommunityCard(
                    community: community,
                    memberCount: membershipVM.memberCountOf(community),
                    onTap: () => widget.onOpen(community),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],

        // --- SECTION: Temukan Komunitas ---
        Row(
          children: [
            Expanded(
              child: Text(
                'Temukan Komunitas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: context._exploreTextPrimary,
                ),
              ),
            ),
            PopupMenuButton<_SortMode>(
              tooltip: 'Urutkan komunitas',
              initialValue: _sort,
              onSelected: (value) {
                setState(() {
                  _sort = value;
                });
              },
              icon: Icon(Icons.sort, color: context._exploreTextPrimary),
              color: context._exploreSurface,
              itemBuilder: (context) => [
                for (final mode in _SortMode.values)
                  PopupMenuItem(
                    value: mode,
                    child: Text(
                      mode.label,
                      style: TextStyle(color: context._exploreTextPrimary),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                Icon(
                  Icons.search_off,
                  size: 42,
                  color: context._exploreTextSecondary,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Komunitas tidak ditemukan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context._exploreTextPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Coba kata kunci atau kategori lain.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context._exploreTextSecondary),
                ),
              ],
            ),
          )
        else
          _CommunityGrid(
            communities: visible,
            memberCountOf: membershipVM.memberCountOf,
            onOpen: widget.onOpen,
            large: wide,
          ),
      ],
    );
  }
}

/// Kartu kecil untuk baris horizontal "Komunitas Saya".
class _MyCommunityCard extends StatelessWidget {
  const _MyCommunityCard({
    required this.community,
    required this.memberCount,
    required this.onTap,
  });

  final Community community;
  final int memberCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context._exploreSurface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: BorderSide(color: context._exploreOutline),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 120,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CommunityAvatar(community: community, radius: 20),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  community.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: context._exploreTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$memberCount Anggota',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: context._exploreTextSecondary,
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

class _MyCommunitiesScreen extends StatelessWidget {
  const _MyCommunitiesScreen({required this.communities, required this.onOpen});

  final List<Community> communities;
  final ValueChanged<Community> onOpen;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CommunityMembershipViewModel>();

    final mine = vm.memberOf(communities)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final wide = MediaQuery.sizeOf(context).width >= _kWideScreenWidth;

    return Scaffold(
      backgroundColor: context._exploreBackground,
      appBar: AppBar(
        title: Text(
          'Komunitas Saya (${mine.length})',
          style: TextStyle(color: context._exploreTextPrimary),
        ),
        backgroundColor: context._exploreBackground,
        foregroundColor: context._exploreTextPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
            child: mine.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        'Kamu belum bergabung ke komunitas mana pun.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context._exploreTextSecondary),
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
          color: selected ? context.adaptiveOnPrimary : context._exploreTextPrimary,
        ),
        backgroundColor: selected
            ? context._explorePrimary
            : context._exploreChip,
        side: BorderSide.none,
        shape: const StadiumBorder(),
      ),
    );
  }
}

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
      color: context._exploreSurface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: BorderSide(color: context._exploreOutline),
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            community.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: large ? 16 : null,
                              color: context._exploreTextPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: CategoryBadge(
                            label: _shortCategoryLabel(community.category),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      community.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context._exploreTextSecondary),
                    ),
                    SizedBox(height: large ? AppSpacing.md : AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            '$memberCount Anggota',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context._exploreTextSecondary,
                            ),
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