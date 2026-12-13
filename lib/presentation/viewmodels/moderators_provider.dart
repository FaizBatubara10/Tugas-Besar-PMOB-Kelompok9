import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:unand_space/models/community.dart';
import 'package:unand_space/repositories/community_repository.dart';

class ModeratorsProvider extends ChangeNotifier {
  ModeratorsProvider({required this.repository, required this.communityId}) {
    load();
  }

  static const minQueryLength = 2;
  static const _debounce = Duration(milliseconds: 300);

  final CommunityRepository repository;
  final String communityId;

  List<Moderator> moderators = const [];
  bool isLoading = true;
  bool isBusy = false;
  String? loadError;
  String? identifierError;
  String? actionError;

  // Pencarian pengguna
  List<UserSuggestion> suggestions = const [];
  UserSuggestion? selected;
  bool isSearching = false;
  String? searchError;
  String _query = '';
  String? _completedQuery;
  Timer? _timer;
  int _searchToken = 0;
  bool _disposed = false;

  /// Pencarian sudah selesai untuk kata kunci saat ini, tetapi tidak ada hasil.
  bool get showNoResult =>
      selected == null &&
      !isSearching &&
      searchError == null &&
      _completedQuery != null &&
      _completedQuery == _query.trim() &&
      suggestions.isEmpty;

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    notifyListeners();
    try {
      moderators = await repository.listModerators(communityId);
    } catch (_) {
      loadError = 'Gagal memuat daftar moderator.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Dipanggil setiap teks pencarian berubah.
  void onQueryChanged(String text) {
    _query = text;
    identifierError = null;
    selected = null; // mengetik ulang membatalkan pilihan sebelumnya
    searchError = null;
    _timer?.cancel();
    _searchToken++; // hasil pencarian lama diabaikan

    final q = text.trim();
    if (q.length < minQueryLength) {
      suggestions = const [];
      isSearching = false;
      _completedQuery = null;
      notifyListeners();
      return;
    }
    isSearching = true;
    notifyListeners();
    _timer = Timer(_debounce, () => _search(q));
  }

  Future<void> _search(String q) async {
    final token = ++_searchToken;
    try {
      final result = await repository.searchUsers(q);
      if (token != _searchToken) return;
      suggestions = result;
      searchError = null;
      _completedQuery = q;
    } catch (e, st) {
      if (token != _searchToken) return;
      debugPrint('SEARCH ERROR: $e\n$st');
      suggestions = const [];
      searchError = 'Gagal mencari pengguna.';
    } finally {
      if (token == _searchToken) {
        isSearching = false;
        notifyListeners();
      }
    }
  }

  void select(UserSuggestion user) {
    _timer?.cancel();
    _searchToken++;
    selected = user;
    _query = user.fullName;
    suggestions = const [];
    isSearching = false;
    identifierError = null;
    notifyListeners();
  }

  Future<bool> appoint() async {
    identifierError = null;
    actionError = null;
    final user = selected;
    if (user == null) {
      identifierError = 'Pilih pengguna dari daftar saran';
      notifyListeners();
      return false;
    }
    isBusy = true;
    notifyListeners();
    try {
      final m = await repository.appointModerator(communityId, user.id);
      moderators = [...moderators, m];
      selected = null;
      _query = '';
      suggestions = const [];
      _completedQuery = null;
      return true;
    } on RepositoryException catch (e) {
      identifierError = e.message;
      return false;
    } catch (_) {
      actionError = 'Gagal menunjuk moderator. Coba lagi.';
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> revoke(Moderator m) async {
    actionError = null;
    if (m.isCreator) {
      actionError = 'Pembuat komunitas tidak dapat dicabut';
      notifyListeners();
      return false;
    }
    isBusy = true;
    notifyListeners();
    try {
      await repository.revokeModerator(communityId, m.id);
      moderators = moderators.where((x) => x.id != m.id).toList();
      return true;
    } on RepositoryException catch (e) {
      actionError = e.message;
      return false;
    } catch (_) {
      actionError = 'Gagal mencabut moderator. Coba lagi.';
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }
}
