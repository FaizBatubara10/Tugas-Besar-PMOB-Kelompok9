import 'package:flutter/foundation.dart';

import 'package:unand_space/data/repositories/follow_store.dart';
import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/thread_post.dart';
import 'hidden_content_view_model.dart';

enum ViewStatus { loading, success, error }

enum FeedFilter { terbaru, terpopuler, belumTerjawab }

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    ThreadRepository? repository,
    this._hiddenContent,
  }) : _repository = repository ?? ThreadRepository.instance {
    // Daftar utas diperbarui otomatis saat ada utas yang disembunyikan atau
    // ditampilkan kembali.
    _hiddenContent?.addListener(_onHiddenChanged);
    FollowStore.instance.addListener(_onFollowChanged);
  }

  static const int pageSize = 10;

  /// Beranda hanya menampilkan utas umum (tanpa komunitas). Utas komunitas
  /// hanya tampil di halaman komunitasnya.
  static const String _scope = 'umum';

  final ThreadRepository _repository;
  final HiddenContentViewModel? _hiddenContent;
  ViewStatus _status = ViewStatus.loading;
  List<ThreadPost> _threads = [];
  String _errorMessage = '';
  int _tabIndex = 0;
  FeedFilter _filter = FeedFilter.terbaru;
  String _query = '';
  bool _disposed = false;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  String? _loadMoreError;

  ViewStatus get status => _status;
  String get errorMessage => _errorMessage;
  int get tabIndex => _tabIndex;
  FeedFilter get filter => _filter;
  String get query => _query;
  bool get simulateError => _repository.simulateError;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get loadMoreError => _loadMoreError;

  /// Tab "Diikuti" memuat feed dari server (utas pengguna yang diikuti).
  String? get _feed => _tabIndex == 1 ? 'for_you' : null;

  bool isFollowing(ThreadPost thread) =>
      FollowStore.instance.isFollowing(thread.authorId);

  List<ThreadPost> get visibleThreads {
    var list = _threads
        .where((thread) => !(_hiddenContent?.isThreadHidden(thread.id) ?? false))
        .toList();

    if (_tabIndex == 1) {
      list = list
          .where((thread) =>
              !thread.isAnonymous &&
              FollowStore.instance.isFollowing(thread.authorId))
          .toList();
    }

    if (_query.isNotEmpty) {
      final query = _query.toLowerCase();
      list = list
          .where(
            (thread) =>
                thread.title.toLowerCase().contains(query) ||
                thread.content.toLowerCase().contains(query) ||
                thread.topics.any((topic) => topic.toLowerCase().contains(query)),
          )
          .toList();
    }

    switch (_filter) {
      case FeedFilter.terpopuler:
        list.sort((a, b) => b.upvotes.compareTo(a.upvotes));
      case FeedFilter.belumTerjawab:
        list = list.where((thread) => thread.comments == 0).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case FeedFilter.terbaru:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return list;
  }

  String get emptyMessage {
    if (_query.isNotEmpty) return 'Tidak ada utas yang cocok dengan "$_query".';
    if (_tabIndex == 1) return 'Belum ada utas dari akun yang kamu ikuti.';
    if (_filter == FeedFilter.belumTerjawab) {
      return 'Semua utas sudah ada tanggapan.';
    }
    return 'Belum ada utas. Jadilah yang pertama!';
  }

  Future<void> loadThreads() async {
    if (_status != ViewStatus.loading) {
      _status = ViewStatus.loading;
      _notifyListeners();
    }
    try {
      final threads = await _repository.fetchThreads(
        limit: pageSize,
        communityId: _scope,
        feed: _feed,
      );
      if (_disposed) return;
      _threads = threads;
      _hasMore = threads.length >= pageSize;
      _status = ViewStatus.success;
      _notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _status = ViewStatus.error;
      _notifyListeners();
    }

  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore || _status != ViewStatus.success) return;
    _isLoadingMore = true;
    _loadMoreError = null;
    _notifyListeners();
    try {
      final nextPage = await _repository.fetchThreads(
        offset: _threads.length,
        limit: pageSize,
        communityId: _scope,
        feed: _feed,
      );
      if (_disposed) return;
      final known = _threads.map((t) => t.id).toSet();
      _threads.addAll(nextPage.where((t) => !known.contains(t.id)));
      _hasMore = nextPage.length >= pageSize;
    } catch (error) {
      if (_disposed) return;
      _loadMoreError = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingMore = false;
      _notifyListeners();
    }
  }

  void setQuery(String query) {
    _query = query.trim();
    _notifyListeners();
  }

  void selectTab(int index) {
    if (_tabIndex == index) return;
    _tabIndex = index;
    _threads = [];
    _hasMore = false;
    _notifyListeners();
    loadThreads();
  }

  void selectFilter(FeedFilter filter) {
    _filter = filter;
    _notifyListeners();
  }

  /// Ikuti atau berhenti mengikuti penulis utas (tersimpan di server).
  /// Mengembalikan pesan error, atau null bila berhasil.
  Future<String?> toggleFollow(ThreadPost thread) async {
    final id = thread.authorId;
    if (id == null) return 'Pengguna ini tidak dapat diikuti.';
    return FollowStore.instance.toggle(id);
  }

  void toggleSimulateError() {
    _repository.simulateError = !_repository.simulateError;
    _notifyListeners();
  }

  void onThreadCreated() {
    _tabIndex = 0;
    _filter = FeedFilter.terbaru;
    _query = '';
    refreshThreads();
    _notifyListeners();
  }

  /// Muat ulang halaman pertama utas umum dari server tanpa menampilkan
  /// layar loading. Jika gagal, daftar yang sudah ada dipertahankan.
  Future<void> refreshThreads() async {
    try {
      final threads = await _repository.fetchThreads(
        limit: pageSize,
        communityId: _scope,
        feed: _feed,
      );
      if (_disposed) return;
      _threads = threads;
      _hasMore = threads.length >= pageSize;
      _status = ViewStatus.success;
    } catch (_) {
      if (_disposed) return;
      if (_status == ViewStatus.loading) _status = ViewStatus.success;
    }
    _notifyListeners();
  }

  /// Menyelaraskan daftar dengan cache repository (vote, jumlah komentar,
  /// utas terhapus) tanpa memuat ulang dari server.
  void _syncFromCache() {
    final cache = {for (final t in _repository.threads) t.id: t};
    _threads = [
      for (final t in _threads)
        if (cache.containsKey(t.id)) cache[t.id]!,
    ];
  }

  Future<String?> voteThread({
    required String threadId,
    required String userName,
    required int vote,
  }) async {
    try {
      await _repository.voteThread(
        threadId: threadId,
        userName: userName,
        vote: vote,
      );
      _syncFromCache();
      _notifyListeners();
      return null;
    } catch (error) {
      return error.toString().replaceFirst('Exception: ', '');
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