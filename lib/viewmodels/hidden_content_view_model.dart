import 'package:flutter/foundation.dart';

/// Menyimpan utas dan komentar yang disembunyikan oleh pengguna.
///
/// Penyembunyian hanya memengaruhi tampilan pengguna ini: data utas dan
/// komentar tidak dihapus, dan bisa ditampilkan lagi lewat [unhideThread] atau
/// [unhideComment]. Data disimpan di memori selama aplikasi berjalan.
class HiddenContentViewModel extends ChangeNotifier {
  final Set<String> _threadIds = <String>{};
  final Set<String> _commentKeys = <String>{};

  // Id komentar bisa sama di utas yang berbeda, jadi kuncinya digabung
  // dengan id utas.
  static String _commentKey(String threadId, String commentId) =>
      '$threadId/$commentId';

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
}