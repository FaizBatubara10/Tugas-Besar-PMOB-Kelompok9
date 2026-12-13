import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;

import 'package:characters/characters.dart';

import 'package:unand_space/data/repositories/follow_store.dart';
import 'package:unand_space/models/attachments.dart';
import 'package:unand_space/models/public_profile.dart';
import 'package:unand_space/models/thread_comment.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/services/api_service.dart';

/// Exception khusus untuk kegagalan membuat/mengambil utas.
class ThreadException implements Exception {
  final String message;
  const ThreadException(this.message);

  @override
  String toString() => message;
}

/// Data layer. Daftar utas, buat utas, vote, dan komentar memakai backend;
/// edit/hapus utas masih lokal.
/// Singleton agar Home dan Form memakai sumber data yang sama.
class ThreadRepository {
  ThreadRepository._();
  static final ThreadRepository instance = ThreadRepository._();

  /// true -> createThread selalu gagal (untuk demo error state).
  bool simulateError = false;

  final List<ThreadPost> _threads = [];
  final Map<String, List<ThreadComment>> _comments = {};
  final Map<String, Map<String, int>> _threadVotes = {};
  final Map<String, Map<String, int>> _commentVotes = {};
  int _commentIdSequence = 0;

  /// Membuang semua cache lokal (dipanggil saat logout / ganti akun).
  void reset() {
    _threads.clear();
    _comments.clear();
    _threadVotes.clear();
    _commentVotes.clear();
    _commentIdSequence = 0;
    FollowStore.instance.reset();
  }

  List<ThreadPost> get threads => List.unmodifiable(
    _threads
        .where((thread) => !thread.isDeleted)
        .map(
          // Jumlah komentar dihitung ulang hanya jika komentarnya sudah
          // dimuat; kalau belum, pakai angka dari server.
          (thread) => _comments.containsKey(thread.id)
              ? thread.copyWith(comments: _activeCommentCount(thread.id))
              : thread,
        ),
  );

  List<ThreadPost> likedThreadsBy(String userName) => List.unmodifiable(
    threads.where((thread) => thread.myVote == 1),
  );

  int _activeCommentCount(String threadId) =>
      (_comments[threadId] ?? const <ThreadComment>[])
          .where((comment) => !comment.isDeleted)
          .length;

  /// [communityId]: 'umum' = hanya utas umum (tanpa komunitas); id komunitas
  /// = hanya komunitas itu; null = semua. [feed]: 'for_you' = utas dari
  /// pengguna yang diikuti (dikombinasikan dengan filter di atas).
  Future<List<ThreadPost>> fetchThreads({
    int offset = 0,
    int limit = 10,
    String? communityId,
    String? feed,
    bool mine = false,
    bool liked = false,
  }) async {
    try {
      final page = (offset ~/ limit) + 1;
      final res = await ApiService.instance.get(
        '/threads',
        queryParams: {
          'page': '$page',
          'limit': '$limit',
          'community_id': ?communityId,
          'feed': ?feed,
          if (mine) 'mine': '1',
          if (liked) 'liked': '1',
        },
      );
      if (res is! List) {
        throw const ThreadException('Respons daftar utas dari server tidak valid.');
      }
      final serverThreads = res
          .map((item) => _threadFromMap(Map<String, dynamic>.from(item)))
          .toList();

      for (final st in serverThreads) {
        final idx = _threads.indexWhere((t) => t.id == st.id);
        if (idx >= 0) {
          _threads[idx] = st;
        } else {
          _threads.add(st);
        }
      }
      return serverThreads;
    } on ApiException catch (e) {
      debugPrint('fetchThreads GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
  }

  /// Semua utas milik pengguna yang sedang login (umum maupun komunitas),
  /// diambil dari server halaman demi halaman. Dipakai halaman Profil supaya
  /// tidak bergantung pada cache Beranda yang hanya berisi utas umum.
  Future<List<ThreadPost>> fetchMyThreads() async {
    const pageSize = 20; // batas maksimum limit di server
    const maxPages = 10;
    final all = <ThreadPost>[];
    for (var page = 0; page < maxPages; page++) {
      final batch = await fetchThreads(
        offset: page * pageSize,
        limit: pageSize,
        mine: true,
      );
      all.addAll(batch);
      if (batch.length < pageSize) break;
    }
    return all;
  }

  /// Username publik dari respons server. Dikosongkan untuk konten anonim
  /// supaya identitas penulis tidak pernah sampai ke tampilan.
  String? _publicUsername(Map<String, dynamic> m, {required bool anonymous}) {
    if (anonymous) return null;
    final raw = m['author_username']?.toString().trim() ?? '';
    return raw.isEmpty ? null : raw;
  }

  /// Semua utas yang di-upvote pengguna yang sedang login (tab Favorit),
  /// umum maupun komunitas, diambil dari server halaman demi halaman.
  Future<List<ThreadPost>> fetchLikedThreads() async {
    const pageSize = 20; // batas maksimum limit di server
    const maxPages = 10;
    final all = <ThreadPost>[];
    for (var page = 0; page < maxPages; page++) {
      final batch = await fetchThreads(
        offset: page * pageSize,
        limit: pageSize,
        liked: true,
      );
      all.addAll(batch);
      if (batch.length < pageSize) break;
    }
    return all;
  }

  /// Profil publik satu pengguna berdasarkan username.
  Future<PublicProfile> fetchPublicProfile(String username) async {
    try {
      final res = await ApiService.instance
          .get('/users/by-username/${Uri.encodeComponent(username)}');
      if (res is! Map) {
        throw const ThreadException('Respons profil dari server tidak valid.');
      }
      return PublicProfile.fromMap(Map<String, dynamic>.from(res));
    } on ApiException catch (e) {
      debugPrint('fetchPublicProfile GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
  }

  /// Mengikuti pengguna ([userId] = id pengguna, bukan username).
  Future<void> followUser(String userId) async {
    try {
      await ApiService.instance.post('/follows/users/$userId');
    } on ApiException catch (e) {
      debugPrint('followUser GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
  }

  /// Berhenti mengikuti pengguna.
  Future<void> unfollowUser(String userId) async {
    try {
      await ApiService.instance.delete('/follows/users/$userId');
    } on ApiException catch (e) {
      debugPrint('unfollowUser GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
  }

  /// Utas publik milik satu pengguna (untuk halaman profil orang lain).
  /// Utas anonim tidak pernah dikirim server. Hasilnya TIDAK dimasukkan ke
  /// cache [threads], supaya Beranda tidak ikut terisi utas orang lain;
  /// panggil [upsertThread] saat salah satu utasnya dibuka.
  Future<List<ThreadPost>> fetchThreadsByAuthor(
    String username, {
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final res = await ApiService.instance.get(
        '/threads',
        queryParams: {
          'page': '$page',
          'limit': '$limit',
          'author': username,
        },
      );
      if (res is! List) {
        throw const ThreadException('Respons daftar utas dari server tidak valid.');
      }
      return res
          .map((item) => _threadFromMap(Map<String, dynamic>.from(item)))
          .toList();
    } on ApiException catch (e) {
      debugPrint('fetchThreadsByAuthor GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
  }

  /// Daftar alamat foto dari server (bisa "/uploads/x.jpg" atau "https://...").
  List<String> _photoUrlsOf(dynamic raw) {
    if (raw is! List) return const [];
    return List.unmodifiable(
      raw.map((e) => e.toString()).where((u) => u.trim().isNotEmpty),
    );
  }

  ThreadPost _threadFromMap(Map<String, dynamic> m) {
    final anonymous = m['is_anonymous'] == 1 || m['is_anonymous'] == true;
    final rawAuthorId = m['author_id']?.toString();
    final authorId = (anonymous || rawAuthorId == null || rawAuthorId.isEmpty)
        ? null
        : rawAuthorId;
    if (authorId != null && m.containsKey('is_followed')) {
      FollowStore.instance.seed(
        authorId,
        m['is_followed'] == 1 || m['is_followed'] == true,
      );
    }
    return ThreadPost(
      id: m['id'].toString(),
      title: m['title'] ?? '',
      content: m['content'] ?? '',
      authorName: m['author_name'] ?? 'Mahasiswa',
      authorUsername: _publicUsername(m, anonymous: anonymous),
      authorId: authorId,
      authorBadge: 'Anggota',
      isAnonymous: anonymous,
      community: m['community_name'] ?? 'Umum',
      photoUrls: _photoUrlsOf(m['photos']),
      upvotes: int.tryParse(m['upvotes']?.toString() ?? '0') ?? 0,
      upvoteCount: int.tryParse(m['upvotes']?.toString() ?? '0') ?? 0,
      downvoteCount: int.tryParse(m['downvotes']?.toString() ?? '0') ?? 0,
      comments: int.tryParse(m['comment_count']?.toString() ?? '0') ?? 0,
      myVote: int.tryParse(m['user_vote']?.toString() ?? '0') ?? 0,
      isEdited: m['is_edited'] == 1 || m['is_edited'] == true,
      isPinned: m['is_pinned'] == 1 || m['is_pinned'] == true,
      createdAt: m['created_at'] != null
          ? DateTime.tryParse(m['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  /// Mengambil satu utas dari server (mis. saat notifikasi diketuk dan
  /// utasnya belum ada di daftar lokal). Mengembalikan null jika tidak ada.
  Future<ThreadPost?> fetchThreadById(String id) async {
    final existing = _threads.indexWhere((t) => t.id == id && !t.isDeleted);
    if (existing >= 0) return _threads[existing];
    try {
      final res = await ApiService.instance.get('/threads/$id');
      if (res is! Map) return null;
      final post = _threadFromMap(Map<String, dynamic>.from(res));
      _threads.add(post);
      return post;
    } on ApiException catch (e) {
      debugPrint('fetchThreadById GAGAL: ${e.message}');
      return null;
    }
  }

  /// Menyimpan atau memperbarui satu utas di cache lokal (mis. setelah
  /// data utas disinkronkan dari server). Jika id sudah ada, diganti;
  /// jika belum, ditambahkan di urutan paling atas.
  void upsertThread(ThreadPost thread) {
    final index = _threads.indexWhere((item) => item.id == thread.id);
    if (index >= 0) {
      _threads[index] = thread;
    } else {
      _threads.insert(0, thread);
    }
  }

  /// Mencari id komunitas di database berdasarkan namanya.
  Future<String> _resolveCommunityId(String name) async {
    try {
      final res = await ApiService.instance
          .get('/communities', queryParams: {'q': name});
      if (res is List) {
        for (final c in res) {
          if (c['name'].toString().toLowerCase() == name.trim().toLowerCase()) {
            return c['id'].toString();
          }
        }
      }
    } on ApiException catch (e) {
      throw ThreadException(e.message);
    }
    throw ThreadException(
      'Komunitas "$name" tidak ditemukan di database. Pilih komunitas yang sudah ada.',
    );
  }

  Future<ThreadPost> createThread({
    required String title,
    required String content,
    required List<String> topics,
    required List<Uint8List> photos,
    String? linkUrl,
    PollDraft? poll,
    DocumentAttachment? document,
    required UserProfile author,
    required bool isAnonymous,
    String community = 'Umum',
  }) async {
    if (simulateError) {
      throw const ThreadException(
        'Gagal mengirim utas. Periksa koneksi internet.',
      );
    }
    // "Umum" / kosong = utas tanpa komunitas (community_id tidak dikirim / NULL).
    final isGeneral =
        community.trim().isEmpty || community.trim().toLowerCase() == 'umum';
    final communityId = isGeneral ? null : await _resolveCommunityId(community);
    final String serverId;
    DateTime createdAt = DateTime.now();
    try {
      final dynamic res;
      if (photos.isEmpty) {
        res = await ApiService.instance.post('/threads', body: {
          'title': title,
          'content': content,
          'community_id': ?communityId,
          'is_anonymous': isAnonymous,
        });
      } else {
        // Vercel membatasi isi satu permintaan sekitar 4,5 MB.
        final totalBytes = photos.fold<int>(0, (sum, p) => sum + p.length);
        if (totalBytes > 4 * 1024 * 1024) {
          throw const ThreadException(
            'Total ukuran foto terlalu besar (maksimal sekitar 4 MB). '
            'Kurangi jumlah foto atau pilih foto yang lebih kecil.',
          );
        }
        res = await ApiService.instance.postMultipart(
          '/threads',
          fields: {
            'title': title,
            'content': content,
            'community_id': ?communityId,
            'is_anonymous': isAnonymous.toString(),
          },
          files: photos,
        );
      }
      final m = Map<String, dynamic>.from(res as Map);
      serverId = m['id'].toString();
      if (m['created_at'] != null) {
        createdAt = DateTime.tryParse(m['created_at'].toString()) ?? createdAt;
      }
    } on ApiException catch (e) {
      debugPrint('createThread GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
    final thread = ThreadPost(
      id: serverId,
      title: title,
      content: content,
      topics: List.unmodifiable(topics),
      authorName: author.name,
      authorBadge: author.badge,
      isAnonymous: isAnonymous,
      community: community,
      photos: List.unmodifiable(photos),
      linkUrl: linkUrl,
      poll: poll,
      document: document,
      createdAt: createdAt,
    );
    _threads.insert(0, thread);
    return thread;
  }

  Future<ThreadPost> updateThread({
    required String threadId,
    required String authorName,
    required String title,
    required String content,
    required List<String> topics,
    required List<Uint8List> photos,
    required bool isAnonymous,
    required String community,
    DocumentAttachment? document,
    bool clearDocument = false,
  }) async {
    final index = _threads.indexWhere((thread) => thread.id == threadId);
    if (index < 0 || _threads[index].isDeleted) {
      throw const ThreadException('Utas tidak ditemukan atau sudah dihapus.');
    }
    final existing = _threads[index];
    if (existing.authorName != authorName) {
      throw const ThreadException('Kamu hanya dapat mengubah utas milikmu.');
    }
    try {
      // Backend menyimpan judul dan isi. Foto/dokumen/topik belum disimpan.
      await ApiService.instance
          .put('/threads/$threadId', body: {'title': title, 'content': content});
    } on ApiException catch (e) {
      debugPrint('updateThread GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
    final updated = existing.copyWith(
      title: title,
      content: content,
      topics: List.unmodifiable(topics),
      photos: List.unmodifiable(photos),
      isAnonymous: isAnonymous,
      community: community,
      document: document,
      clearDocument: clearDocument,
      isEdited: true,
      updatedAt: DateTime.now(),
    );
    _threads[index] = updated;
    return updated;
  }

  Future<void> deleteThread({
    required String threadId,
    required String authorName,
  }) async {
    final index = _threads.indexWhere((thread) => thread.id == threadId);
    if (index < 0 || _threads[index].isDeleted) {
      throw const ThreadException('Utas tidak ditemukan atau sudah dihapus.');
    }
    final thread = _threads[index];
    if (thread.authorName != authorName) {
      throw const ThreadException('Kamu hanya dapat menghapus utas milikmu.');
    }
    try {
      await ApiService.instance.delete('/threads/$threadId');
    } on ApiException catch (e) {
      debugPrint('deleteThread GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
    _threads[index] = thread.copyWith(isDeleted: true);
  }

  Future<int> voteThread({
    required String threadId,
    required String userName,
    required int vote,
  }) async {
    final index = _threads.indexWhere((thread) => thread.id == threadId);
    if (index < 0 || _threads[index].isDeleted) {
      throw const ThreadException('Utas tidak ditemukan.');
    }
    final thread = _threads[index];
    if (thread.authorName == userName) {
      throw const ThreadException(
        'Kamu tidak dapat memberi suara pada utasmu.',
      );
    }
    try {
      await ApiService.instance
          .post('/threads/$threadId/vote', body: {'value': vote});
    } on ApiException catch (e) {
      debugPrint('voteThread GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
    final userVotes = _threadVotes.putIfAbsent(threadId, () => {});
    final previousVote = thread.myVote;
    final nextVote = previousVote == vote ? 0 : vote;
    userVotes[userName] = nextVote;
    final score = thread.score + nextVote - previousVote;
    final upvoteCount =
        thread.upvoteCount +
        (nextVote == 1 ? 1 : 0) -
        (previousVote == 1 ? 1 : 0);
    final downvoteCount =
        thread.downvoteCount +
        (nextVote == -1 ? 1 : 0) -
        (previousVote == -1 ? 1 : 0);
    _threads[index] = thread.copyWith(
      upvotes: score,
      upvoteCount: upvoteCount,
      downvoteCount: downvoteCount,
      myVote: nextVote,
    );
    return score;
  }

  ThreadComment _commentFromMap(
    Map<String, dynamic> m,
    String threadId, {
    int fallbackDepth = 0,
  }) {
    int n(Object? v) => int.tryParse(v?.toString() ?? '0') ?? 0;
    final up = n(m['upvotes']);
    final down = n(m['downvotes']);
    final anonymous = m['is_anonymous'] == 1 || m['is_anonymous'] == true;
    return ThreadComment(
      id: m['id'].toString(),
      threadId: threadId,
      authorName: m['author_name'] ?? 'Mahasiswa',
      authorUsername: _publicUsername(m, anonymous: anonymous),
      authorBadge: 'Anggota',
      content: m['display_content'] ?? m['content'] ?? '',
      parentId: m['parent_id']?.toString(),
      depth: m['depth'] != null ? n(m['depth']) : fallbackDepth,
      score: up - down,
      upvoteCount: up,
      downvoteCount: down,
      myVote: n(m['user_vote']),
      isEdited: m['is_edited'] == 1 || m['is_edited'] == true,
      isDeleted: m['is_deleted'] == 1 || m['is_deleted'] == true,
      createdAt: m['created_at'] != null
          ? DateTime.tryParse(m['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Future<List<ThreadComment>> fetchComments(String threadId) async {
    try {
      final res = await ApiService.instance.get('/comments/thread/$threadId');
      if (res is List) {
        final serverComments = <ThreadComment>[];
        String? acceptedId;

        // Pohon balasan diratakan (urut: komentar, lalu balasannya).
        void walk(Map<String, dynamic> m, int depth) {
          serverComments
              .add(_commentFromMap(m, threadId, fallbackDepth: depth));
          if (m['is_accepted'] == 1 || m['is_accepted'] == true) {
            acceptedId = m['id'].toString();
          }
          final replies = m['replies'];
          if (replies is List) {
            for (final r in replies) {
              walk(Map<String, dynamic>.from(r as Map), depth + 1);
            }
          }
        }

        for (final item in res) {
          walk(Map<String, dynamic>.from(item as Map), 0);
        }
        _comments[threadId] = serverComments;

        final ti = _threads.indexWhere((x) => x.id == threadId);
        if (ti >= 0) {
          _threads[ti] = acceptedId == null
              ? _threads[ti].copyWith(clearAcceptedComment: true)
              : _threads[ti].copyWith(acceptedCommentId: acceptedId);
        }
        return serverComments;
      }
    } on ApiException catch (e) {
      debugPrint('fetchComments GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }

    final comments = _comments[threadId] ?? const <ThreadComment>[];
    return List.unmodifiable(comments);
  }

  Future<ThreadComment> addComment({
    required String threadId,
    required String authorName,
    required String authorBadge,
    required String content,
    List<Uint8List> photos = const [],
    DocumentAttachment? document,
    String? parentId,
  }) async {
    if (content.trim().characters.length > 500) {
      throw const ThreadException('Komentar maksimal 500 karakter.');
    }
    final thread = _threads.firstWhere(
      (item) => item.id == threadId && !item.isDeleted,
      orElse: () => throw const ThreadException('Utas tidak ditemukan.'),
    );
    final comments = _comments.putIfAbsent(threadId, () => []);
    if (parentId != null) {
      final parentIndex = comments.indexWhere(
        (comment) => comment.id == parentId && !comment.isDeleted,
      );
      if (parentIndex < 0) {
        throw const ThreadException('Komentar yang dibalas tidak ditemukan.');
      }
      if (comments[parentIndex].depth >= 4) {
        throw const ThreadException(
          'Balasan hanya dapat dibuat sampai lima tingkat.',
        );
      }
    }
    String? serverCommentId;
    try {
      final res = await ApiService.instance.post('/comments', body: {
        'thread_id': threadId,
        'content': content.trim(),
        'parent_id': ?parentId,
        'is_anonymous': false,
      });
      if (res is Map && res['id'] != null) {
        serverCommentId = res['id'].toString();
      }
    } on ApiException catch (e) {
      debugPrint('addComment GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
    final comment = ThreadComment(
      id: serverCommentId ??
          'C${DateTime.now().microsecondsSinceEpoch}_${_commentIdSequence++}',
      threadId: threadId,
      authorName: authorName,
      authorBadge: authorBadge,
      content: content.trim(),
      parentId: parentId,
      photos: List.unmodifiable(photos),
      document: document,
      depth: parentId == null
          ? 0
          : comments.firstWhere((comment) => comment.id == parentId).depth + 1,
      createdAt: DateTime.now(),
    );
    comments.add(comment);
    final index = _threads.indexWhere((item) => item.id == thread.id);
    _threads[index] = thread.copyWith(comments: _activeCommentCount(threadId));
    return comment;
  }

  Future<ThreadComment> updateComment({
    required String threadId,
    required String commentId,
    required String authorName,
    required String content,
  }) async {
    final comments = _comments[threadId];
    final index = comments?.indexWhere((item) => item.id == commentId) ?? -1;
    if (comments == null || index < 0 || comments[index].isDeleted) {
      throw const ThreadException('Komentar tidak ditemukan.');
    }
    if (comments[index].authorName != authorName) {
      throw const ThreadException(
        'Kamu hanya dapat mengubah komentarmu sendiri.',
      );
    }
    try {
      await ApiService.instance
          .put('/comments/$commentId', body: {'content': content.trim()});
    } on ApiException catch (e) {
      debugPrint('updateComment GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
    final updated = comments[index].copyWith(
      content: content.trim(),
      isEdited: true,
    );
    comments[index] = updated;
    return updated;
  }

  Future<void> deleteComment({
    required String threadId,
    required String commentId,
    required String authorName,
  }) async {
    final comments = _comments[threadId];
    final index = comments?.indexWhere((item) => item.id == commentId) ?? -1;
    if (comments == null || index < 0 || comments[index].isDeleted) {
      throw const ThreadException('Komentar tidak ditemukan.');
    }
    final comment = comments[index];
    if (comment.authorName != authorName) {
      throw const ThreadException(
        'Kamu hanya dapat menghapus komentarmu sendiri.',
      );
    }
    try {
      await ApiService.instance.delete('/comments/$commentId');
    } on ApiException catch (e) {
      debugPrint('deleteComment GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
    comments[index] = comment.copyWith(isDeleted: true);
    final threadIndex = _threads.indexWhere((item) => item.id == threadId);
    if (threadIndex >= 0) {
      final thread = _threads[threadIndex];
      _threads[threadIndex] = thread.copyWith(
        comments: _activeCommentCount(threadId),
        clearAcceptedComment: thread.acceptedCommentId == commentId,
      );
    }
  }

  Future<int> voteComment({
    required String threadId,
    required String commentId,
    required String userName,
    required int vote,
  }) async {
    final comments = _comments[threadId];
    final index = comments?.indexWhere((item) => item.id == commentId) ?? -1;
    if (comments == null || index < 0 || comments[index].isDeleted) {
      throw const ThreadException('Komentar tidak ditemukan.');
    }
    final comment = comments[index];
    if (comment.authorName == userName) {
      throw const ThreadException(
        'Kamu tidak dapat memberi suara pada komentarmu.',
      );
    }
    try {
      await ApiService.instance
          .post('/comments/$commentId/vote', body: {'value': vote});
    } on ApiException catch (e) {
      debugPrint('voteComment GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
    final key = '$threadId:$commentId';
    final userVotes = _commentVotes.putIfAbsent(key, () => {});
    final previousVote = comment.myVote;
    final nextVote = previousVote == vote ? 0 : vote;
    userVotes[userName] = nextVote;
    final score = comment.score + nextVote - previousVote;
    final upvoteCount =
        comment.upvoteCount +
        (nextVote == 1 ? 1 : 0) -
        (previousVote == 1 ? 1 : 0);
    final downvoteCount =
        comment.downvoteCount +
        (nextVote == -1 ? 1 : 0) -
        (previousVote == -1 ? 1 : 0);
    comments[index] = comment.copyWith(
      score: score,
      upvoteCount: upvoteCount,
      downvoteCount: downvoteCount,
      myVote: nextVote,
    );
    return score;
  }

  Future<void> acceptAnswer({
    required String threadId,
    required String commentId,
    required String authorName,
  }) async {
    final threadIndex = _threads.indexWhere(
      (item) => item.id == threadId && !item.isDeleted,
    );
    if (threadIndex < 0) {
      throw const ThreadException('Utas tidak ditemukan.');
    }
    final thread = _threads[threadIndex];
    if (thread.authorName != authorName) {
      throw const ThreadException(
        'Hanya penulis utas yang dapat memilih jawaban terbaik.',
      );
    }
    final comments = _comments[threadId] ?? const <ThreadComment>[];
    if (!comments.any(
      (comment) => comment.id == commentId && !comment.isDeleted,
    )) {
      throw const ThreadException('Komentar tidak ditemukan.');
    }
    try {
      // Server bersifat toggle: memanggil lagi pada komentar yang sama
      // membatalkan tanda jawaban terbaik.
      await ApiService.instance.post('/comments/$commentId/accept');
    } on ApiException catch (e) {
      debugPrint('acceptAnswer GAGAL: ${e.message}');
      throw ThreadException(e.message);
    }
    _threads[threadIndex] = thread.acceptedCommentId == commentId
        ? thread.copyWith(clearAcceptedComment: true)
        : thread.copyWith(acceptedCommentId: commentId);
  }
}