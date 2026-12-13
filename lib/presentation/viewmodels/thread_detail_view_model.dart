import 'package:flutter/foundation.dart';

import 'package:unand_space/data/repositories/follow_store.dart';
import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/attachments.dart';
import 'package:unand_space/models/thread_comment.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'hidden_content_view_model.dart';

enum CommentSort { newest, top }

class ThreadDetailViewModel extends ChangeNotifier {
  ThreadDetailViewModel({
    required bool isFollowed,
    required this.onToggleFollow,
    ThreadPost? thread,
    this.currentUser,
    ThreadRepository? repository,
    this._hiddenContent,
  }) : _localFollowed = isFollowed,
       _repository = repository ?? ThreadRepository.instance {
    _thread = thread;
    // Daftar komentar diperbarui otomatis saat ada komentar yang disembunyikan
    // atau ditampilkan kembali.
    _hiddenContent?.addListener(_onHiddenChanged);
    FollowStore.instance.addListener(_onFollowChanged);
  }

  bool _localFollowed;
  final VoidCallback onToggleFollow;
  final UserProfile? currentUser;
  final ThreadRepository _repository;
  final HiddenContentViewModel? _hiddenContent;
  ThreadPost? _thread;
  List<ThreadComment> _comments = [];
  CommentSort _commentSort = CommentSort.newest;
  String? _errorMessage;
  bool _isLoadingComments = false;
  bool _disposed = false;

  ThreadPost? get thread => _thread;

  /// Status ikuti penulis. Memakai data server bila id penulis diketahui;
  /// kalau tidak, memakai status lokal dari layar pemanggil.
  bool get isFollowed {
    final id = _thread?.authorId;
    return id != null ? FollowStore.instance.isFollowing(id) : _localFollowed;
  }
  String? get errorMessage => _errorMessage;
  bool get isLoadingComments => _isLoadingComments;
  CommentSort get commentSort => _commentSort;
  bool get isOwnThread =>
      currentUser != null && _thread?.authorName == currentUser!.name;

  List<ThreadComment> get comments {
    // Komentar yang disembunyikan tidak ditampilkan, termasuk balasannya
    // (balasan hanya dijangkau lewat komentar induknya).
    final available = _comments
        .where(
          (comment) =>
              !_isHidden(comment) &&
              (!comment.isDeleted ||
                  _comments.any((child) => child.parentId == comment.id)),
        )
        .toList();
    int compare(ThreadComment first, ThreadComment second) {
      if (_commentSort == CommentSort.top) {
        final scoreComparison = second.score.compareTo(first.score);
        if (scoreComparison != 0) return scoreComparison;
      }
      return second.createdAt.compareTo(first.createdAt);
    }

    final ordered = <ThreadComment>[];
    void visit(ThreadComment comment) {
      ordered.add(comment);
      final replies =
          available.where((item) => item.parentId == comment.id).toList()
            ..sort(compare);
      for (final reply in replies) {
        visit(reply);
      }
    }

    final roots =
        available.where((comment) => comment.parentId == null).toList()
          ..sort(compare);
    for (final root in roots) {
      visit(root);
    }
    return List.unmodifiable(ordered);
  }

  List<ThreadComment> get rootComments =>
      List.unmodifiable(comments.where((comment) => comment.parentId == null));

  List<ThreadComment> repliesFor(ThreadComment comment) =>
      List.unmodifiable(comments.where((item) => item.parentId == comment.id));

  int get commentCount => comments.where((comment) => !comment.isDeleted).length;

  bool _isHidden(ThreadComment comment) =>
      _hiddenContent?.isCommentHidden(comment.threadId, comment.id) ?? false;

  /// Ikuti atau berhenti mengikuti penulis. Mengembalikan pesan error,
  /// atau null bila berhasil.
  Future<String?> toggleFollow() async {
    final id = _thread?.authorId;
    if (id == null) {
      _localFollowed = !_localFollowed;
      onToggleFollow();
      _notifyListeners();
      return null;
    }
    return FollowStore.instance.toggle(id);
  }

  Future<void> loadComments() async {
    final thread = _thread;
    if (thread == null) return;
    _isLoadingComments = true;
    _errorMessage = null;
    _notifyListeners();
    try {
      _comments = await _repository.fetchComments(thread.id);
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingComments = false;
      _notifyListeners();
    }
  }

  void setCommentSort(CommentSort sort) {
    _commentSort = sort;
    _notifyListeners();
  }

  Future<String?> addComment(
    String content, {
    String? parentId,
    List<Uint8List> photos = const [],
    DocumentAttachment? document,
  }) async {
    final thread = _thread;
    final user = currentUser;
    if (thread == null || user == null) return 'Data pengguna tidak tersedia.';
    try {
      await _repository.addComment(
        threadId: thread.id,
        authorName: user.name,
        authorBadge: user.badge,
        content: content,
        parentId: parentId,
        photos: photos,
        document: document,
      );
      _comments = await _repository.fetchComments(thread.id);
      _refreshThread();
      _notifyListeners();
      return null;
    } catch (error) {
      return error.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> editComment(ThreadComment comment, String content) async {
    final user = currentUser;
    final thread = _thread;
    if (user == null || thread == null) return 'Data pengguna tidak tersedia.';
    try {
      await _repository.updateComment(
        threadId: thread.id,
        commentId: comment.id,
        authorName: user.name,
        content: content,
      );
      _comments = await _repository.fetchComments(thread.id);
      _notifyListeners();
      return null;
    } catch (error) {
      return error.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> deleteComment(ThreadComment comment) async {
    final user = currentUser;
    final thread = _thread;
    if (user == null || thread == null) return 'Data pengguna tidak tersedia.';
    try {
      await _repository.deleteComment(
        threadId: thread.id,
        commentId: comment.id,
        authorName: user.name,
      );
      _comments = await _repository.fetchComments(thread.id);
      _refreshThread();
      _notifyListeners();
      return null;
    } catch (error) {
      return error.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> voteComment(ThreadComment comment, int vote) async {
    final user = currentUser;
    final thread = _thread;
    if (user == null || thread == null) return 'Data pengguna tidak tersedia.';
    try {
      await _repository.voteComment(
        threadId: thread.id,
        commentId: comment.id,
        userName: user.name,
        vote: vote,
      );
      _comments = await _repository.fetchComments(thread.id);
      _notifyListeners();
      return null;
    } catch (error) {
      return error.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> voteThread(int vote) async {
    final user = currentUser;
    final thread = _thread;
    if (user == null || thread == null) return 'Data pengguna tidak tersedia.';
    try {
      await _repository.voteThread(
        threadId: thread.id,
        userName: user.name,
        vote: vote,
      );
      _refreshThread();
      _notifyListeners();
      return null;
    } catch (error) {
      return error.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> acceptAnswer(ThreadComment comment) async {
    final user = currentUser;
    final thread = _thread;
    if (user == null || thread == null) return 'Data pengguna tidak tersedia.';
    try {
      await _repository.acceptAnswer(
        threadId: thread.id,
        commentId: comment.id,
        authorName: user.name,
      );
      _refreshThread();
      _notifyListeners();
      return null;
    } catch (error) {
      return error.toString().replaceFirst('Exception: ', '');
    }
  }

  void updateThread(ThreadPost thread) {
    _thread = thread;
    _notifyListeners();
  }

  void _refreshThread() {
    final id = _thread?.id;
    if (id == null) return;
    for (final thread in _repository.threads) {
      if (thread.id == id) {
        _thread = thread;
        return;
      }
    }
  }

  void _onHiddenChanged() => _notifyListeners();

  void _onFollowChanged() => _notifyListeners();

  void _notifyListeners() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _hiddenContent?.removeListener(_onHiddenChanged);
    FollowStore.instance.removeListener(_onFollowChanged);
    super.dispose();
  }
}