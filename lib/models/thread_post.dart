import 'dart:typed_data';
import 'attachments.dart';

/// Model satu utas/postingan forum.
class ThreadPost {
  final String id;
  final String title;
  final String content;

  // Alias backward-compat untuk community module yang masih menggunakan 'body'
  String get body => content;

  /// Topik (opsional): hanya untuk pengelompokan/pencarian, tidak ditampilkan di kartu.
  final List<String> topics;

  final String authorName;

  /// Username publik penulis (null untuk data lama/seed atau utas anonim).
  final String? authorUsername;

  /// Id penulis (null untuk utas anonim). Dipakai untuk fitur ikuti.
  final String? authorId;
  final String authorBadge;
  final bool isAnonymous;
  final String community;

  /// Foto asli yang dipilih dari galeri (di memori, sebelum/ sesudah dikirim).
  final List<Uint8List> photos;

  /// Alamat foto yang tersimpan di server (hasil GET /threads).
  final List<String> photoUrls;

  /// Jumlah foto placeholder untuk data contoh (seed) yang tidak punya berkas.
  final int placeholderPhotoCount;

  final String? linkUrl;
  final PollDraft? poll; // mockup
  final DocumentAttachment? document;

  final int upvotes;
  final int upvoteCount;
  final int downvoteCount;
  final int comments;
  final int myVote;
  final bool isEdited;
  final bool isDeleted;
  final String? acceptedCommentId;
  final bool isPinned;
  final DateTime? pinnedAt;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // Alias backward-compat
  int get commentCount => comments;

  const ThreadPost({
    required this.id,
    required this.title,
    required this.content,
    this.topics = const [],
    required this.authorName,
    this.authorUsername,
    this.authorId,
    required this.authorBadge,
    required this.isAnonymous,
    this.community = 'Umum',
    this.photos = const [],
    this.photoUrls = const [],
    this.placeholderPhotoCount = 0,
    this.linkUrl,
    this.poll,
    this.document,
    this.upvotes = 0,
    int? upvoteCount,
    int? downvoteCount,
    this.comments = 0,
    this.myVote = 0,
    this.isEdited = false,
    this.isDeleted = false,
    this.acceptedCommentId,
    this.isPinned = false,
    this.pinnedAt,
    required this.createdAt,
    this.updatedAt,
  }) : upvoteCount = upvoteCount ?? (upvotes > 0 ? upvotes : 0),
       downvoteCount = downvoteCount ?? (upvotes < 0 ? -upvotes : 0);

  int get photoCount =>
      photos.length + photoUrls.length + placeholderPhotoCount;
  int get score => upvotes;

  /// Mode anonim: nama asli tidak ditampilkan.
  String get displayAuthor => isAnonymous ? 'Mahasiswa Anonim' : authorName;

  /// Waktu relatif: "Baru saja", "15 mnt lalu", "3 jam lalu", "2 hari lalu".
  String get timeLabel {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  ThreadPost copyWith({
    String? title,
    String? content,
    List<String>? topics,
    String? community,
    List<Uint8List>? photos,
    List<String>? photoUrls,
    int? upvotes,
    int? upvoteCount,
    int? downvoteCount,
    int? comments,
    int? myVote,
    bool? isAnonymous,
    bool? isEdited,
    bool? isDeleted,
    String? acceptedCommentId,
    bool clearAcceptedComment = false,
    DocumentAttachment? document,
    bool clearDocument = false,
    bool? isPinned,
    DateTime? pinnedAt,
    bool clearPinnedAt = false,
    DateTime? updatedAt,
  }) {
    return ThreadPost(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
      topics: topics ?? this.topics,
      authorName: authorName,
      authorUsername: authorUsername,
      authorId: authorId,
      authorBadge: authorBadge,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      community: community ?? this.community,
      photos: photos ?? this.photos,
      photoUrls: photoUrls ?? this.photoUrls,
      placeholderPhotoCount: placeholderPhotoCount,
      linkUrl: linkUrl,
      poll: poll,
      document: clearDocument ? null : (document ?? this.document),
      upvotes: upvotes ?? this.upvotes,
      upvoteCount: upvoteCount ?? this.upvoteCount,
      downvoteCount: downvoteCount ?? this.downvoteCount,
      comments: comments ?? this.comments,
      myVote: myVote ?? this.myVote,
      isEdited: isEdited ?? this.isEdited,
      isDeleted: isDeleted ?? this.isDeleted,
      acceptedCommentId: clearAcceptedComment
          ? null
          : (acceptedCommentId ?? this.acceptedCommentId),
      isPinned: isPinned ?? this.isPinned,
      pinnedAt: clearPinnedAt ? null : (pinnedAt ?? this.pinnedAt),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Backward-compat: toggle pin (digunakan oleh community module).
  ThreadPost withPinned(bool pinned) => copyWith(
        isPinned: pinned,
        pinnedAt: pinned ? DateTime.now() : null,
        clearPinnedAt: !pinned,
      );
}