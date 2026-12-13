import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unand_space/data/repositories/follow_store.dart';
import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/presentation/viewmodels/hidden_content_view_model.dart';
import 'package:unand_space/presentation/widgets/app_snackbar.dart';
import 'package:unand_space/presentation/widgets/state_views.dart';
import 'package:unand_space/presentation/widgets/thread_card.dart';
import 'create_thread_screen.dart';
import 'thread_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.currentUser});

  final UserProfile currentUser;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _suggestedKeywords = [
    'Skripsi',
    'Parkiran',
    'SIA Unand',
    'Magang',
    'Beasiswa',
    'Dosen Pembimbing',
  ];

  final _searchController = TextEditingController();
  final _repository = ThreadRepository.instance;

  String _query = '';

  List<ThreadPost> get _results {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return const [];

    final hidden = context.read<HiddenContentViewModel>();

    final matches = _repository.threads.where((thread) {
      if (hidden.isThreadHidden(thread.id)) return false;

      return thread.title.toLowerCase().contains(query) ||
          thread.content.toLowerCase().contains(query) ||
          thread.topics.any(
            (topic) => topic.toLowerCase().contains(query),
          ) ||
          thread.displayAuthor.toLowerCase().contains(query);
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return matches;
  }

  @override
  void initState() {
    super.initState();
    // Tombol Ikuti memakai status bersama (server), jadi layar ikut diperbarui
    // saat status berubah di tempat lain.
    FollowStore.instance.addListener(_onFollowChanged);
  }

  void _onFollowChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleFollow(ThreadPost thread) async {
    final id = thread.authorId;
    final error = id == null
        ? 'Pengguna ini tidak dapat diikuti.'
        : await FollowStore.instance.toggle(id);
    if (!mounted) return;
    if (error != null) AppSnackbar.showError(context, error);
  }

  @override
  void dispose() {
    FollowStore.instance.removeListener(_onFollowChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _search([String? value]) {
    final query = (value ?? _searchController.text).trim();

    _searchController.text = query;
    setState(() => _query = query);
    FocusScope.of(context).unfocus();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  void _openThread(ThreadPost thread) {
    final isOwnPost = thread.authorName == widget.currentUser.name;

    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ThreadDetailScreen(
          thread: thread,
          currentUser: widget.currentUser,
          isOwnPost: isOwnPost,
          isFollowed: FollowStore.instance.isFollowing(thread.authorId),
          onToggleFollow: () => _toggleFollow(thread),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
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

    setState(() {});
    AppSnackbar.showSuccess(context, 'Utas berhasil diperbarui.');
  }

  Future<void> _deleteThread(ThreadPost thread) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus utas?'),
        content: const Text(
          'Utas akan disembunyikan dari komunitas. '
          'Tindakan ini tidak dapat dibatalkan.',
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
      await _repository.deleteThread(
        threadId: thread.id,
        authorName: widget.currentUser.name,
      );

      if (!mounted) return;

      setState(() {});
      AppSnackbar.showSuccess(context, 'Utas berhasil dihapus.');
    } on ThreadException catch (error) {
      if (mounted) {
        AppSnackbar.showError(context, error.message);
      }
    }
  }

  Future<void> _vote(ThreadPost thread, int vote) async {
    try {
      await _repository.voteThread(
        threadId: thread.id,
        userName: widget.currentUser.name,
        vote: vote,
      );

      if (mounted) setState(() {});
    } on ThreadException catch (error) {
      if (mounted) {
        AppSnackbar.showError(context, error.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Bangun ulang hasil saat ada utas yang disembunyikan
    // atau ditampilkan kembali.
    context.watch<HiddenContentViewModel>();

    final query = _query;
    final results = _results;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Pencarian'),
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveCenter(
          maxWidth: AppBreakpoints.feedMaxWidth,
          child: Column(
            children: [
              _buildSearchField(),
              Expanded(
                child: query.isEmpty
                    ? _buildIntroduction()
                    : results.isEmpty
                        ? EmptyView(
                            icon: Icons.search_off,
                            message:
                                'Tidak ada utas yang cocok dengan "$query".',
                          )
                        : _buildResults(results),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: SizedBox(
        height: 48,
        child: TextField(
          controller: _searchController,
          style: TextStyle(
            fontSize: AppTypography.body,
            color: colors.onSurface,
          ),
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value.trim()),
          onSubmitted: _search,
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Cari topik, mata kuliah, atau utas...',
            hintStyle: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: AppTypography.body,
            ),
            prefixIcon: Icon(
              Icons.search,
              color: colors.primary,
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 40,
              minHeight: 40,
            ),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: _clearSearch,
                    icon: Icon(
                      Icons.close,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
            filled: true,
            fillColor: colors.surfaceContainerHighest,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: colors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntroduction() {
    final colors = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
      children: [
        Text(
          'Temukan percakapan',
          style: TextStyle(
            color: colors.onSurface,
            fontSize: AppTypography.sectionTitle,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Cari topik yang sedang dibahas di komunitas Unand.',
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: AppTypography.label,
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Coba cari',
          style: TextStyle(
            color: colors.onSurface,
            fontSize: AppTypography.body,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 12,
          children: _suggestedKeywords.map((keyword) {
            return ActionChip(
              avatar: Icon(
                Icons.trending_up,
                size: 16,
                color: colors.primary,
              ),
              label: Text(keyword),
              labelStyle: TextStyle(
                fontSize: AppTypography.label,
                color: colors.onSurface,
              ),
              backgroundColor: colors.surface,
              side: BorderSide(color: colors.outline),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onPressed: () => _search(keyword),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildResults(List<ThreadPost> threads) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: threads.length,
      itemBuilder: (context, index) {
        final thread = threads[index];
        final isOwnPost = thread.authorName == widget.currentUser.name;

        return ThreadCard(
              showCommunityLabel: true,
          thread: thread,
          isOwnPost: isOwnPost,
          isFollowed: FollowStore.instance.isFollowing(thread.authorId),
          onToggleFollow: () => _toggleFollow(thread),
          onOpenDetails: () => _openThread(thread),
          onEdit: isOwnPost ? () => _editThread(thread) : null,
          onDelete: isOwnPost ? () => _deleteThread(thread) : null,
          onVote: isOwnPost ? null : (vote) => _vote(thread, vote),
        );
      },
    );
  }
}
