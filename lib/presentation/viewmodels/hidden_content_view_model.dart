import 'package:flutter/foundation.dart';

/// Rujukan ke satu komentar yang disembunyikan.
class HiddenCommentRef {
  const HiddenCommentRef(this.threadId, this.commentId);

  final String threadId;
  final String commentId;
}

/// Menyimpan utas dan komentar yang disembunyikan oleh pengguna.
///
/// Penyembunyian hanya memengaruhi tampilan pengguna ini: data utas dan
/// komentar tidak dihapus, dan bisa ditampilkan lagi lewat [unhideThread] atau
/// [unhideComment]. Data disimpan di memori selama aplikasi berjalan.
class HiddenContentViewModel extends ChangeNotifier {
  final Set<String> _threadIds = <String>{};
  final Set<String> _commentKeys = <String>{};

  static const String _separator = '/';

  // Id komentar bisa sama di utas yang berbeda, jadi kuncinya digabung
  // dengan id utas.
  static String _commentKey(String threadId, String commentId) =>
      '$threadId$_separator$commentId';

  static HiddenCommentRef _parseKey(String key) {
    final index = key.indexOf(_separator);
    return HiddenCommentRef(key.substring(0, index), key.substring(index + 1));
  }

  /// Id utas yang disembunyikan, yang paling baru disembunyikan di depan.
  List<String> get hiddenThreadIds => _threadIds.toList().reversed.toList();

  /// Komentar yang disembunyikan, yang paling baru disembunyikan di depan.
  List<HiddenCommentRef> get hiddenComments =>
      _commentKeys.toList().reversed.map(_parseKey).toList();

  bool isThreadHidden(String threadId) => _threadIds.contains(threadId);

  bool isCommentHidden(String threadId, String commentId) =>
      _commentKeys.contains(_commentKey(threadId, commentId));

  void hideThread(String threadId) {
    if (_threadIds.add(threadId)) notifyListeners();
  }

  void unhideThread(String threadId) {
    if (_threadIds.remove(threadId)) notifyListeners();
  }

  void hideComment(String threadId, String commentId) {
    if (_commentKeys.add(_commentKey(threadId, commentId))) notifyListeners();
  }

  void unhideComment(String threadId, String commentId) {
    if (_commentKeys.remove(_commentKey(threadId, commentId))) {
      notifyListeners();
    }
  }

  void unhideAllThreads() {
    if (_threadIds.isEmpty) return;
    _threadIds.clear();
    notifyListeners();
  }

  void unhideAllComments() {
    if (_commentKeys.isEmpty) return;
    _commentKeys.clear();
    notifyListeners();
  }
}