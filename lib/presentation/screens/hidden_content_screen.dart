import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
import 'package:unand_space/presentation/viewmodels/hidden_content_list_view_model.dart';
import 'package:unand_space/presentation/viewmodels/hidden_content_view_model.dart';
import 'package:unand_space/presentation/widgets/settings_widgets.dart';

/// Daftar utas dan komentar yang disembunyikan, lengkap dengan tombol
/// "Tampilkan kembali".
class HiddenContentScreen extends StatelessWidget {
  const HiddenContentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<HiddenContentListViewModel>(
      create: (context) => HiddenContentListViewModel(
        hiddenContent: context.read<HiddenContentViewModel>(),
      ),
      child: const _HiddenContentView(),
    );
  }
}

class _HiddenContentView extends StatefulWidget {
  const _HiddenContentView();

  @override
  State<_HiddenContentView> createState() => _HiddenContentViewState();
}

class _HiddenContentViewState extends State<_HiddenContentView> {
  int _selectedTab = 0; // 0 = utas, 1 = komentar

  void _showSnack(String message, {VoidCallback? onUndo}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 3),
          action: onUndo == null
              ? null
              : SnackBarAction(label: 'Urungkan', onPressed: onUndo),
        ),
      );
  }

  void _unhideThread(ThreadPost thread) {
    final vm = context.read<HiddenContentListViewModel>();
    vm.unhideThread(thread.id);
    _showSnack(
      'Utas ditampilkan kembali',
      onUndo: () => vm.hideThread(thread.id),
    );
  }

  void _unhideComment(HiddenCommentItem item) {
    final vm = context.read<HiddenContentListViewModel>();
    vm.unhideComment(item.comment);
    _showSnack(
      'Komentar ditampilkan kembali',
      onUndo: () => vm.hideComment(item.comment),
    );
  }

  Future<void> _confirmUnhideAll() async {
    final vm = context.read<HiddenContentListViewModel>();
    final isThread = _selectedTab == 0;
    final count = isThread ? vm.threads.length : vm.comments.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isThread ? 'Tampilkan semua utas?' : 'Tampilkan semua komentar?',
        ),
        content: Text(
          isThread
              ? '$count utas akan muncul kembali di Beranda dan hasil '
                  'pencarian.'
              : '$count komentar akan muncul kembali di halaman utas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Tampilkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (isThread) {
      vm.unhideAllThreads();
    } else {
      vm.unhideAllComments();
    }
    _showSnack(
      isThread
          ? 'Semua utas ditampilkan kembali'
          : 'Semua komentar ditampilkan kembali',
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HiddenContentListViewModel>();
    final threads = vm.threads;
    final comments = vm.comments;

    return Scaffold(
      appBar: const SettingsAppBar(title: 'Utas & Komentar Disembunyikan'),
      body: SafeArea(
        top: false,
        child: ResponsiveCenter(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(
                  'Konten yang kamu sembunyikan hanya hilang dari tampilanmu '
                  'dan tidak dihapus.',
                  style: TextStyle(color: context.adaptiveTextSecondary, fontSize: 12),
                ),
              ),
              const SizedBox(height: 8),
              _buildTabs(threads.length, comments.length),
              Expanded(child: _buildBody(vm, threads, comments)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabs(int threadCount, int commentCount) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: 42,
        child: Row(
          children: [
            _tab('Utas', '$threadCount', 0),
            _tab('Komentar', '$commentCount', 1),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, String count, int index) {
    final selected = _selectedTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? context.adaptivePrimary : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? context.adaptiveTextPrimary
                      : context.adaptiveTextSecondary,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? context.adaptiveSurfaceAlt
                      : context.adaptiveSurfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  count,
                  style: TextStyle(
                    color: selected
                        ? context.adaptiveTextPrimary
                        : context.adaptiveTextSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    HiddenContentListViewModel vm,
    List<ThreadPost> threads,
    List<HiddenCommentItem> comments,
  ) {
    if (vm.isLoading) {
      return Center(
        child: CircularProgressIndicator(color: context.adaptivePrimary),
      );
    }

    final isThread = _selectedTab == 0;
    final isEmpty = isThread ? threads.isEmpty : comments.isEmpty;
    if (isEmpty) return _buildEmptyState(isThread);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _confirmUnhideAll,
            style: TextButton.styleFrom(
              foregroundColor: context.adaptivePrimary,
            ),
            child: const Text(
              'Tampilkan semua',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        if (isThread)
          for (final thread in threads)
            _itemCard(
              meta: '${thread.community} • ${thread.timeLabel}',
              title: thread.title,
              body: thread.content,
              bodyLines: 2,
              onUnhide: () => _unhideThread(thread),
            )
        else
          for (final item in comments)
            _itemCard(
              meta: '${item.comment.authorName} • ${item.comment.timeLabel}',
              body: item.comment.content,
              bodyLines: 3,
              footnote: 'Di utas: ${item.threadTitle}',
              onUnhide: () => _unhideComment(item),
            ),
      ],
    );
  }

  Widget _buildEmptyState(bool isThread) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.visibility_outlined,
              size: 48,
              color: context.adaptiveTextSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              isThread
                  ? 'Belum ada utas yang disembunyikan.'
                  : 'Belum ada komentar yang disembunyikan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.adaptiveTextSecondary, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemCard({
    required String meta,
    required String body,
    required int bodyLines,
    required VoidCallback onUnhide,
    String? title,
    String? footnote,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: context.adaptiveBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: context.adaptiveTextSecondary, fontSize: 12),
          ),
          if (title != null) ...[
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.adaptiveTextPrimary,
                fontSize: 15,
                height: 1.25,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            body,
            maxLines: bodyLines,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.adaptiveTextSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          if (footnote != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.forum_outlined,
                  size: 13,
                  color: context.adaptiveTextSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    footnote,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.adaptiveTextSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onUnhide,
              icon: const Icon(Icons.visibility_outlined, size: 16),
              label: const Text(
                'Tampilkan kembali',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.adaptivePrimary,
                side: BorderSide(color: context.adaptivePrimary),
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}