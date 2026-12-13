import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/account_profile.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/config/routing/app_routes.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/core/utils/image_source.dart';
import 'package:unand_space/core/utils/photo_compressor.dart';
import 'package:unand_space/core/utils/share_link.dart';
import 'package:unand_space/presentation/viewmodels/notification_view_model.dart';
import 'package:unand_space/presentation/viewmodels/profile_view_model.dart';
import 'package:unand_space/presentation/widgets/app_bottom_nav.dart';
import 'package:unand_space/presentation/widgets/thread_card.dart';
import 'edit_profile_screen.dart';
import 'my_reports_screen.dart';
import 'settings_screen.dart';
import 'thread_detail_screen.dart';

class ProfileScreen extends StatefulWidget {
  final UserProfile currentUser;
  final bool showBottomNav;

  const ProfileScreen({
    super.key,
    required this.currentUser,
    this.showBottomNav = true,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  ThreadRepository get _repository => ThreadRepository.instance;

  int? _tab;
  int get _selectedTab => _tab ?? 0;
  set _selectedTab(int v) => _tab = v;

  @override
  void initState() {
    super.initState();
    // Samakan data profil dengan akun yang sedang login (hanya sekali).
    context.read<ProfileViewModel>().seedFrom(widget.currentUser.name);
    _loadMyThreads();
    _loadLikedThreads();
  }

  /// Id utas milik sendiri dari server (urutan dari server). null = belum
  /// dimuat atau gagal dimuat, lalu dipakai cadangan dari cache lokal.
  List<String>? _myThreadIds;

  Future<void> _loadMyThreads() async {
    try {
      final mine = await _repository.fetchMyThreads();
      if (!mounted) return;
      setState(() => _myThreadIds = mine.map((t) => t.id).toList());
    } catch (e) {
      debugPrint('Utas profil GAGAL dimuat: $e');
    }
  }

  // Utas milik sendiri dimuat dari server (umum + komunitas). Data tiap utas
  // tetap dibaca dari cache, supaya vote, edit, dan hapus langsung terlihat.
  // Utas anonim tidak ditampilkan di Profil.
  List<ThreadPost> get _myThreads {
    final ids = _myThreadIds;
    if (ids == null) {
      // Cadangan sebelum data server tiba (atau kalau gagal dimuat).
      return _repository.threads
          .where(
            (thread) =>
                !thread.isAnonymous &&
                thread.authorName == widget.currentUser.name,
          )
          .toList();
    }
    final cache = {for (final t in _repository.threads) t.id: t};
    return ids
        .map((id) => cache[id])
        .whereType<ThreadPost>()
        .where((thread) => !thread.isAnonymous)
        .toList();
  }

  /// Id utas yang disukai dari server (umum + komunitas). null = belum
  /// dimuat atau gagal dimuat, lalu dipakai cadangan dari cache lokal.
  List<String>? _likedThreadIds;

  Future<void> _loadLikedThreads() async {
    try {
      final liked = await _repository.fetchLikedThreads();
      if (!mounted) return;
      setState(() => _likedThreadIds = liked.map((t) => t.id).toList());
    } catch (e) {
      debugPrint('Favorit profil GAGAL dimuat: $e');
    }
  }

  // Daftar Favorit dimuat dari server. Data tiap utas tetap dibaca dari
  // cache, dan utas yang suka-nya dibatalkan langsung hilang dari daftar.
  List<ThreadPost> get _likedThreads {
    final ids = _likedThreadIds;
    if (ids == null) return _repository.likedThreadsBy(widget.currentUser.name);
    final cache = {for (final t in _repository.threads) t.id: t};
    return ids
        .map((id) => cache[id])
        .whereType<ThreadPost>()
        .where((thread) => thread.myVote == 1)
        .toList();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  void _onNavTap(int index) {
    if (index == 3) return;
    if (index == 0 || index == 1) {
      Navigator.of(context).pushNamedAndRemoveUntil<void>(
        index == 0 ? AppRoutes.home : AppRoutes.communities,
        (_) => false,
      );
      return;
    }
    Navigator.pushNamed(context, AppRoutes.notification);
  }

  void _openSettings() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  Future<void> _openEditProfile() async {
    final vm = context.read<ProfileViewModel>();
    final updated = await Navigator.push<AccountProfile>(
      context,
      MaterialPageRoute<AccountProfile>(
        builder: (_) => EditProfileScreen(initial: vm.profile),
      ),
    );
    if (!mounted || updated == null) return;
    vm.saveProfile(updated);
    _showMessage('Profil berhasil diperbarui.');
  }

  Future<void> _pickAvatarFrom(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: source,
        maxWidth: kIsWeb ? null : 1600,
        maxHeight: kIsWeb ? null : 1600,
        imageQuality: kIsWeb ? null : 90,
      );
      if (file == null || !mounted) return;
      final rawBytes = await file.readAsBytes();
      if (rawBytes.length > 5 * 1024 * 1024) {
        if (!mounted) return;
        _showMessage('Ukuran foto maksimal 5 MB.');
        return;
      }
      final processedBytes = await compressAvatarPhoto(rawBytes);
      if (!mounted) return;
      final dataUri = 'data:image/jpeg;base64,${base64Encode(processedBytes)}';
      await context.read<ProfileViewModel>().updateAvatar(dataUri);
      if (!mounted) return;
      _showMessage('Foto profil berhasil diperbarui.');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Tidak dapat mengakses kamera/galeri.');
    }
  }

  Future<void> _removeAvatar() async {
    await context.read<ProfileViewModel>().updateAvatar(null);
    if (!mounted) return;
    _showMessage('Foto profil dihapus.');
  }

  void _showAvatarOptionsSheet(AccountProfile account) {
    final hasPhoto =
        account.avatarAsset != null && account.avatarAsset!.trim().isNotEmpty;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Foto Profil',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            ListTile(
              leading: Icon(
                Icons.photo_library_outlined,
                color: context.adaptivePrimary,
              ),
              title: const Text(
                'Pilih dari Galeri',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickAvatarFrom(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(
                Icons.photo_camera_outlined,
                color: context.adaptivePrimary,
              ),
              title: const Text(
                'Ambil Foto Kamera',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickAvatarFrom(ImageSource.camera);
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: context.adaptiveError,
                ),
                title: Text(
                  'Hapus Foto Profil',
                  style: TextStyle(
                    color: context.adaptiveError,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _removeAvatar();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.pushNamed<ThreadPost>(
      context,
      AppRoutes.createThread,
      arguments: widget.currentUser,
    );
    if (!mounted || created == null) return;
    setState(() {});
    _loadMyThreads();
    _showMessage('Postingan berhasil dibuat!');
  }

  Future<void> _openThreadDetail(ThreadPost thread) async {
    _repository.upsertThread(thread);
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ThreadDetailScreen(
          thread: thread,
          currentUser: widget.currentUser,
          isOwnPost: thread.authorName == widget.currentUser.name,
          isFollowed: false,
          onToggleFollow: () {},
        ),
      ),
    );
    if (!mounted) return;
    setState(() {});
    _loadLikedThreads();
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<ProfileViewModel>().profile;
    final myThreads = _myThreads;
    final likedThreads = _likedThreads;
    final displayedThreads = _selectedTab == 0 ? myThreads : likedThreads;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 56,
        automaticallyImplyLeading: false,
        leadingWidth: widget.showBottomNav ? 44 : 16,
        leading: widget.showBottomNav
            ? IconButton(
                tooltip: 'Kembali',
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back, size: 22),
              )
            : null,
        title: Padding(
          padding: EdgeInsets.only(left: widget.showBottomNav ? 0 : 16),
          child: const Text('Profil Saya'),
        ),
        titleSpacing: 0,
        actions: [
          IconButton(
            tooltip: 'Edit profil',
            onPressed: _openEditProfile,
            icon: const Icon(Icons.edit_outlined, size: 20),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 34, height: 40),
          ),
          IconButton(
            tooltip: 'Bagikan profil',
            onPressed: () => ShareLink.share(
              context,
              text:
                  'Lihat profilku di UnandSpace:\n${ShareLink.profile(account.username)}',
            ),
            icon: const Icon(Icons.ios_share_outlined, size: 20),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 34, height: 40),
          ),
          IconButton(
            tooltip: 'Laporan saya',
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute<void>(builder: (_) => const MyReportsScreen()),
            ),
            icon: const Icon(Icons.flag_outlined, size: 20),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 34, height: 40),
          ),
          const SizedBox(width: 2),
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined, size: 20),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 34, height: 40),
          ),
          const SizedBox(width: 12),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: context.adaptiveBorder),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveCenter(
          maxWidth: AppBreakpoints.feedMaxWidth,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _buildHeaderBannerAndAvatar(account),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIdentityDetails(account),
                    _buildBioAndLink(account),
                    const SizedBox(height: 16),
                    _buildStats(myThreads),
                    const SizedBox(height: 18),
                    _buildTabs(myThreads.length, likedThreads.length),
                    const SizedBox(height: 14),
                    if (displayedThreads.isEmpty) _buildEmptyState(),
                  ],
                ),
              ),
              // Daftar utas selebar layar, sama seperti di Beranda.
              ...displayedThreads.map(_buildThread),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? AppBottomNav(
              currentIndex: 3,
              unreadCount: context.watch<NotificationViewModel>().unreadCount,
              onTap: _onNavTap,
              onCreate: _openCreateForm,
            )
          : null,
    );
  }

  Widget _buildHeaderBannerAndAvatar(AccountProfile account) {
    final dark = context.isDarkMode;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Cover banner hijau Unand dengan aksen dekoratif
        Container(
          height: 108,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: dark
                  ? const [Color(0xFF0A3D21), Color(0xFF145A32)]
                  : const [Color(0xFF0D6B38), Color(0xFF1E874B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -24,
                top: -28,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Positioned(
                right: 48,
                bottom: -36,
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Baris Avatar (menumpuk banner)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 62, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => _showAvatarOptionsSheet(account),
                child: Stack(
                  children: [
                    Container(
                      width: 86,
                      height: 86,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: context.adaptiveSurface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Builder(
                        builder: (context) {
                          final avatarProvider = imageProviderFor(
                            account.avatarAsset,
                          );
                          if (avatarProvider != null) {
                            return CircleAvatar(
                              radius: 39,
                              backgroundColor: context.adaptivePrimaryContainer,
                              backgroundImage: avatarProvider,
                            );
                          }
                          return Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  context.adaptivePrimary,
                                  context.adaptivePrimary.withValues(
                                    alpha: 0.78,
                                  ),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _initials(account.fullName),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: context.adaptivePrimary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.adaptiveSurface,
                            width: 2.5,
                          ),
                        ),
                        child: Icon(Icons.camera_alt_rounded, size: 13, color: context.adaptiveOnPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIdentityDetails(AccountProfile account) {
    final badge = (!account.hideYearFromPublic && account.yearLabel.isNotEmpty)
        ? account.yearLabel
        : widget.currentUser.badge;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  account.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.adaptiveTextPrimary,
                    fontSize: 21,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              if (badge.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: context.adaptivePrimaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.school_outlined,
                        size: 12,
                        color: context.adaptivePrimary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        badge,
                        style: TextStyle(
                          color: context.adaptivePrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '@${account.username}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.adaptiveTextSecondary,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBioAndLink(AccountProfile account) {
    final hasBio = account.bio.trim().isNotEmpty;
    final hasLink = account.linkedinUrl.trim().isNotEmpty;
    if (!hasBio && !hasLink) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasBio)
            Text(
              account.bio.trim(),
              style: TextStyle(
                color: context.adaptiveTextPrimary,
                fontSize: 13.5,
                height: 1.48,
              ),
            ),
          if (hasBio && hasLink) const SizedBox(height: 8),
          if (hasLink)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _showMessage(account.linkedinUrl.trim()),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: context.adaptiveSurfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.link_rounded,
                      size: 15,
                      color: context.adaptivePrimary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _shortUrl(account.linkedinUrl.trim()),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.adaptivePrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _shortUrl(String raw) {
    return raw
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'^www\.'), '');
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Widget _buildStats(List<ThreadPost> myThreads) {
    final totalLikes = myThreads.fold<int>(0, (sum, t) => sum + t.upvotes);
    final totalReplies = myThreads.fold<int>(0, (sum, t) => sum + t.comments);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.adaptiveBorder),
        boxShadow: context.isDarkMode
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _buildStatCell(
              Icons.forum_outlined,
              '${myThreads.length}',
              'Utas',
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              indent: 4,
              endIndent: 4,
              color: context.adaptiveBorder,
            ),
            _buildStatCell(
              Icons.chat_bubble_outline_rounded,
              '$totalReplies',
              'Tanggapan',
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              indent: 4,
              endIndent: 4,
              color: context.adaptiveBorder,
            ),
            _buildStatCell(
              Icons.thumb_up_outlined,
              '$totalLikes',
              'Suka',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCell(IconData icon, String value, String label) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: context.adaptivePrimary),
              const SizedBox(width: 5),
              Text(
                value,
                style: TextStyle(
                  color: context.adaptiveTextPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: context.adaptiveTextSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(int myThreadsCount, int likedThreadsCount) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.adaptiveSurfaceVariant,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _buildTabItem(
            0,
            Icons.article_outlined,
            'Utas Saya',
            '$myThreadsCount',
          ),
          _buildTabItem(
            1,
            Icons.favorite_border_rounded,
            'Disukai',
            '$likedThreadsCount',
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(int index, IconData icon, String label, String count) {
    final selected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? context.adaptiveSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: selected && !context.isDarkMode
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? context.adaptivePrimary
                    : context.adaptiveTextSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? context.adaptiveTextPrimary
                      : context.adaptiveTextSecondary,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? context.adaptivePrimaryContainer
                      : context.adaptiveSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  count,
                  style: TextStyle(
                    color: selected
                        ? context.adaptivePrimary
                        : context.adaptiveTextSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isThreads = _selectedTab == 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: context.adaptivePrimaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isThreads
                  ? Icons.add_comment_outlined
                  : Icons.favorite_border_rounded,
              size: 28,
              color: context.adaptivePrimary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isThreads ? 'Belum ada utas' : 'Belum ada utas yang kamu sukai',
            style: TextStyle(
              color: context.adaptiveTextPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isThreads
                ? 'Mulai diskusi pertama Anda dan temui teman satu kampus.'
                : 'Utas yang Anda sukai akan muncul di tab Disukai ini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.adaptiveTextSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: isThreads
                ? _openCreateForm
                : () => Navigator.of(context).pushNamedAndRemoveUntil<void>(
                      AppRoutes.home,
                      (_) => false,
                    ),
            icon: Icon(
              isThreads ? Icons.edit_outlined : Icons.explore_outlined,
              size: 18,
            ),
            label: Text(isThreads ? 'Buat utas pertama' : 'Jelajahi beranda'),
          ),
        ],
      ),
    );
  }

  Widget _buildThread(ThreadPost thread) {
    final isOwnPost = thread.authorName == widget.currentUser.name;
    return ThreadCard(
      thread: thread,
      isOwnPost: isOwnPost,
      isFollowed: false,
      onToggleFollow: () {},
      showFollowButton: false,
      showCommunityLabel: true,
      onOpenDetails: () => _openThreadDetail(thread),
    );
  }
}