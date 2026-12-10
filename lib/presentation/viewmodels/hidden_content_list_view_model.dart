import 'package:flutter/foundation.dart';

import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/thread_comment.dart';
import 'package:unand_space/models/thread_post.dart';
import 'hidden_content_view_model.dart';

/// Satu komentar yang disembunyikan beserta judul utas induknya.
class HiddenCommentItem {
  const HiddenCommentItem({required this.comment, required this.threadTitle});

  final ThreadComment comment;
  final String threadTitle;
}

/// Mengubah id utas/komentar yang disembunyikan menjadi data yang bisa
/// ditampilkan di layar "Utas & Komentar Disembunyikan".
///
/// Utas atau komentar yang sudah dihapus penulisnya dilewati.
class HiddenContentListViewModel extends ChangeNotifier {
  HiddenContentListViewModel({
    required HiddenContentViewModel hiddenContent,
    ThreadRepository? repository,
  }) : _hidden = hiddenContent,
       _repository = repository ?? ThreadRepository.instance {
    _hidden.addListener(_onHiddenChanged);
    _loadMissing();
  }

  final HiddenContentViewModel _hidden;
  final ThreadRepository _repository;
  final Map<String, List<ThreadComment>> _commentsByThread = {};
  bool _isLoading = true;
  bool _disposed = false;

  bool get isLoading => _isLoading;

  List<ThreadPost> get threads {
    final available = {for (final t in _repository.threads) t.id: t};
    final result = <ThreadPost>[];
    for (final id in _hidden.hiddenThreadIds) {
      final thread = available[id];
      if (thread != null) result.add(thread);
    }
    return result;
  }

  List<HiddenCommentItem> get comments {
    final titles = {for (final t in _repository.threads) t.id: t.title};
    final result = <HiddenCommentItem>[];
    for (final ref in _hidden.hiddenComments) {
      final title = titles[ref.threadId];
      final loaded = _commentsByThread[ref.threadId];
      if (title == null || loaded == null) continue;
      for (final comment in loaded) {
        if (comment.id == ref.commentId && !comment.isDeleted) {
          result.add(HiddenCommentItem(comment: comment, threadTitle: title));
          break;
        }
      }
    }
    return result;
  }

  void unhideThread(String threadId) => _hidden.unhideThread(threadId);

  void hideThread(String threadId) => _hidden.hideThread(threadId);

  void unhideComment(ThreadComment comment) =>
      _hidden.unhideComment(comment.threadId, comment.id);

  void hideComment(ThreadComment comment) =>
      _hidden.hideComment(comment.threadId, comment.id);

  void unhideAllThreads() => _hidden.unhideAllThreads();

  void unhideAllComments() => _hidden.unhideAllComments();

  Future<void> _loadMissing() async {
    final missing = _hidden.hiddenComments
        .map((ref) => ref.threadId)
        .toSet()
        .where((id) => !_commentsByThread.containsKey(id))
        .toList();
    for (final id in missing) {
      final loaded = await _repository.fetchComments(id);
      if (_disposed) return;
      _commentsByThread[id] = loaded;
    }
    _isLoading = false;
    _notify();
  }

  void _onHiddenChanged() {
    _notify();
    _loadMissing();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _hidden.removeListener(_onHiddenChanged);
    super.dispose();
  }
}