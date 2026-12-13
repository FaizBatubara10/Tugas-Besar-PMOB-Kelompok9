import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/data/repositories/follow_store.dart';
import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/public_profile.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/presentation/screens/thread_detail_screen.dart';
import 'package:unand_space/presentation/widgets/app_snackbar.dart';
import 'package:unand_space/presentation/widgets/thread_card.dart';

/// Profil publik pengguna lain: nama, username, bio, LinkedIn, karma, dan
/// daftar utas publiknya. Utas anonim tidak pernah ditampilkan.
class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key, required this.username});

  final String username;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  static const int _pageSize = 20;

  final ThreadRepository _repository = ThreadRepository.instance;

  PublicProfile? _profile;
  List<ThreadPost> _threads = const [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final profile = await _repository.fetchPublicProfile(widget.username);
      final threads = await _repository.fetchThreadsByAuthor(
        widget.username,
        page: 1,
        limit: _pageSize,
      );
      if (!mounted) return;
      FollowStore.instance.seed(profile.id, profile.isFollowing);
      setState(() {
        _profile = profile;
        _threads = threads;
        _page = 1;
        _hasMore = threads.length >= _pageSize;
        _isLoading = false;
      });
    } on ThreadException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    try {
      final next = await _repository.fetchThreadsByAuthor(
        widget.username,
        page: _page + 1,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _page += 1;
        _threads = [..._threads, ...next];
        _hasMore = next.length >= _pageSize;
        _isLoadingMore = false;
      });
    } on ThreadException catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      AppSnackbar.showError(context, error.message);
    }
  }

  Future<void> _openThread(ThreadPost thread) async {
    final profile = _profile;
    if (profile == null) return;
    // Masukkan ke cache supaya vote dan komentar di halaman detail berjalan.
    _repository.upsertThread(thread);
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ThreadDetailScreen(
          thread: thread,
          currentUser: UserProfile.current,
          isOwnPost: profile.isMe,
          isFollowed: false,
          onToggleFollow: () {},
        ),
      ),
    );
    if (!mounted) return;
    // Sinkronkan utas yang barusan dibuka (vote berubah, atau dihapus).
    final cached = {for (final c in _repository.threads) c.id: c};
    setState(() {
      _threads = [
        for (final t in _threads)
          if (t.id != thread.id)
            t
          else if (cached[t.id] != null)
            cached[t.id]!,
      ];
    });
  }

  Future<void> _toggleFollow() async {
    final profile = _profile;
    if (profile == null) return;
    final error = await FollowStore.instance.toggle(profile.id);
    if (!mounted) return;
    if (error != null) AppSnackbar.showError(context, error);
  }

  Future<void> _copyLinkedin(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    AppSnackbar.showSuccess(context, 'Tautan LinkedIn disalin.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('@${widget.username}')),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: AppBreakpoints.feedMaxWidth,
          child: ListenableBuilder(
            listenable: FollowStore.instance,
            builder: (context, _) => _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final profile = _profile;
    if (_error != null || profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_off_outlined,
                size: 56,
                color: context.adaptiveTextSecondary,
              ),
              const SizedBox(height: 12),
              Text(
                _error ?? 'Profil tidak dapat dimuat.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.adaptiveTextPrimary),
              ),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          _buildHeader(context, profile),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
            child: Text(
              'Utas',
              style: TextStyle(
                color: context.adaptiveTextPrimary,
                fontSize: AppTypography.sectionTitle,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (_threads.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Belum ada utas publik.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.adaptiveTextSecondary),
              ),
            )
          else
            for (final thread in _threads)
              ThreadCard(
                thread: thread,
                isOwnPost: profile.isMe,
                isFollowed: false,
                onToggleFollow: () {},
                showFollowButton: false,
                openAuthorOnTap: false,
                showCommunityLabel: true,
                onOpenDetails: () => _openThread(thread),
              ),
          if (_hasMore)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: _isLoadingMore
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                        onPressed: _loadMore,
                        child: const Text('Muat lebih banyak'),
                      ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, PublicProfile profile) {
    final joined = profile.joinedLabel;
    final store = FollowStore.instance;
    final following = store.isFollowing(profile.id);
    final busy = store.isBusy(profile.id);
    // Jumlah dari server, disesuaikan bila status ikuti berubah di layar ini.
    final followers = profile.followersCount +
        (following ? 1 : 0) -
        (profile.isFollowing ? 1 : 0);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        border: Border(bottom: BorderSide(color: context.adaptiveBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: context.adaptiveAvatarBg,
                child: Text(
                  UserProfile.initialsOf(profile.fullName),
                  style: TextStyle(
                    color: context.adaptivePrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName,
                      style: TextStyle(
                        color: context.adaptiveTextPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${profile.username}',
                      style: TextStyle(
                        color: context.adaptiveTextSecondary,
                        fontSize: AppTypography.body,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (profile.bio.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              profile.bio,
              style: TextStyle(
                color: context.adaptiveTextPrimary,
                fontSize: AppTypography.body,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              _countLabel(context, followers, 'Pengikut'),
              const SizedBox(width: 20),
              _countLabel(context, profile.followingCount, 'Mengikuti'),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _infoChip(context, Icons.star_outline, '${profile.karma} karma'),
              if (joined != null)
                _infoChip(context, Icons.calendar_today_outlined, joined),
              if (profile.linkedinUrl != null)
                InkWell(
                  onTap: () => _copyLinkedin(profile.linkedinUrl!),
                  borderRadius: BorderRadius.circular(8),
                  child: _infoChip(
                    context,
                    Icons.link,
                    'LinkedIn (ketuk untuk salin)',
                    highlight: true,
                  ),
                ),
            ],
          ),
          if (!profile.isMe) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: following
                  ? OutlinedButton(
                      onPressed: busy ? null : _toggleFollow,
                      child: const Text('Mengikuti'),
                    )
                  : FilledButton(
                      onPressed: busy ? null : _toggleFollow,
                      child: const Text('Ikuti'),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _countLabel(BuildContext context, int count, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: TextStyle(
            color: context.adaptiveTextPrimary,
            fontSize: AppTypography.body,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: context.adaptiveTextSecondary,
            fontSize: AppTypography.label,
          ),
        ),
      ],
    );
  }

  Widget _infoChip(
    BuildContext context,
    IconData icon,
    String text, {
    bool highlight = false,
  }) {
    final color =
        highlight ? context.adaptivePrimary : context.adaptiveTextSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: AppTypography.label,
            fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}