import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/community.dart';
import 'package:unand_space/models/report.dart';
import 'package:unand_space/models/report_target.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/repositories/community_repository.dart';

/// Implementasi repository komunitas secara lokal (in-memory) tanpa backend.
class InMemoryCommunityRepository implements CommunityRepository {
  final List<Community> _items = [];
  final Map<String, List<Moderator>> _moderators = {};
  final Map<String, List<ThreadPost>> _threads = {};
  final Map<String, List<Report>> _reports = {};
  int _seq = 0;
  int _modSeq = 0;

  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 180));

  @override
  Future<List<Community>> list() async {
    await _delay();
    return List.unmodifiable(_items.reversed);
  }

  @override
  Future<bool> isNameTaken(String name, {String? excludeId}) async {
    await _delay();
    return _items.any(
      (c) => c.id != excludeId && c.name.toLowerCase() == name.toLowerCase(),
    );
  }

  @override
  Future<Community> create(CommunityDraft draft) async {
    await _delay();
    final creator = UserProfile.current.name.trim().isEmpty
        ? 'Mahasiswa'
        : UserProfile.current.name;
    final c = Community(
      id: 'c${++_seq}',
      name: draft.name,
      description: draft.description,
      category: draft.category,
      isPublic: draft.isPublic,
      iconUrl: draft.iconPath,
      coverUrl: draft.coverPath,
      rules: draft.rules,
      createdAt: DateTime.now(),
      creatorName: creator,
      memberCount: 1,
      myRole: CommunityRole.creator,
      isJoinedByDefault: true,
    );
    _items.add(c);
    _moderators[c.id] = [
      Moderator(id: 'm${++_modSeq}', name: creator, isCreator: true),
    ];
    return c;
  }

  @override
  Future<Community> update(String id, CommunityDraft draft) async {
    await _delay();
    final i = _items.indexWhere((c) => c.id == id);
    final old = _items[i];
    final c = Community(
      id: id,
      name: draft.name,
      description: draft.description,
      category: draft.category,
      isPublic: draft.isPublic,
      iconUrl: draft.iconPath ?? old.iconUrl,
      coverUrl: draft.coverPath ?? old.coverUrl,
      rules: old.rules,
      createdAt: old.createdAt,
      creatorName: old.creatorName,
      memberCount: old.memberCount,
      myRole: old.myRole,
      isJoinedByDefault: old.isJoinedByDefault,
    );
    _items[i] = c;
    return c;
  }

  @override
  Future<void> delete(String id) async {
    await _delay();
    _items.removeWhere((c) => c.id == id);
    _moderators.remove(id);
    _threads.remove(id);
    _reports.remove(id);
  }

  @override
  Future<Community> updateRules(String id, String rules) async {
    await _delay();
    final i = _items.indexWhere((c) => c.id == id);
    final old = _items[i];
    final c = Community(
      id: old.id,
      name: old.name,
      description: old.description,
      category: old.category,
      isPublic: old.isPublic,
      iconUrl: old.iconUrl,
      coverUrl: old.coverUrl,
      rules: rules,
      createdAt: old.createdAt,
      creatorName: old.creatorName,
      memberCount: old.memberCount,
      myRole: old.myRole,
      isJoinedByDefault: old.isJoinedByDefault,
    );
    _items[i] = c;
    return c;
  }

  @override
  Future<List<Moderator>> listModerators(String communityId) async {
    await _delay();
    return List.unmodifiable(_moderators[communityId] ?? const []);
  }

  final List<UserSuggestion> _users = const [
    UserSuggestion(id: 'u1', fullName: 'Dea Putri'),
    UserSuggestion(id: 'u2', fullName: 'Deni Saputra'),
    UserSuggestion(id: 'u3', fullName: 'Dimas Aditya'),
    UserSuggestion(id: 'u4', fullName: 'Fathur Rahman'),
    UserSuggestion(id: 'u5', fullName: 'Annisa Putri'),
  ];

  @override
  Future<List<UserSuggestion>> searchUsers(String query) async {
    await _delay();
    final q = query.trim().toLowerCase();
    final result = _users
        .where((u) => u.fullName.toLowerCase().contains(q))
        .toList();
    // Nama yang diawali kata kunci tampil lebih dulu.
    result.sort((a, b) {
      final ap = a.fullName.toLowerCase().startsWith(q) ? 0 : 1;
      final bp = b.fullName.toLowerCase().startsWith(q) ? 0 : 1;
      return ap != bp ? ap - bp : a.fullName.compareTo(b.fullName);
    });
    return result.take(10).toList();
  }

  @override
  Future<Moderator> appointModerator(String communityId, String userId) async {
    await _delay();
    final matches = _users.where((u) => u.id == userId);
    if (matches.isEmpty)
      throw const RepositoryException('Pengguna tidak ditemukan');
    final user = matches.first;
    final list = _moderators.putIfAbsent(communityId, () => []);
    if (list.any((m) => m.name.toLowerCase() == user.fullName.toLowerCase())) {
      throw const RepositoryException('Pengguna ini sudah menjadi moderator');
    }
    final m = Moderator(id: 'm${++_modSeq}', name: user.fullName);
    list.add(m);
    return m;
  }

  @override
  Future<void> revokeModerator(String communityId, String moderatorId) async {
    await _delay();
    final list = _moderators[communityId] ?? [];
    final target = list.where((m) => m.id == moderatorId);
    if (target.isEmpty) {
      throw const RepositoryException('Moderator tidak ditemukan');
    }
    if (target.first.isCreator) {
      throw const RepositoryException('Pembuat komunitas tidak dapat dicabut');
    }
    list.removeWhere((m) => m.id == moderatorId);
  }

  @override
  Future<List<ThreadPost>> listThreads(String communityId) async {
    await _delay();
    final community = _items.where((c) => c.id == communityId).firstOrNull;
    final fromGlobal = community == null
        ? const <ThreadPost>[]
        : ThreadRepository.instance.threads
              .where(
                (t) =>
                    t.community.trim().toLowerCase() ==
                    community.name.trim().toLowerCase(),
              )
              .toList();
    final local = _threads[communityId] ?? const <ThreadPost>[];
    final byId = <String, ThreadPost>{
      for (final t in local) t.id: t,
      for (final t in fromGlobal) t.id: t,
    };
    final list = byId.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> pinThread(String communityId, String threadId) async {
    await _delay();
    final community = _items.where((c) => c.id == communityId).firstOrNull;
    final globalThreads = ThreadRepository.instance.threads;
    var found = false;
    if (community != null) {
      for (final t in globalThreads) {
        if (t.community.trim().toLowerCase() ==
            community.name.trim().toLowerCase()) {
          if (t.id == threadId) {
            ThreadRepository.instance.upsertThread(t.withPinned(true));
            found = true;
          } else if (t.isPinned) {
            ThreadRepository.instance.upsertThread(t.withPinned(false));
          }
        }
      }
    }
    final list = _threads[communityId] ?? [];
    final i = list.indexWhere((t) => t.id == threadId);
    if (i >= 0) {
      for (var j = 0; j < list.length; j++) {
        if (list[j].isPinned) list[j] = list[j].withPinned(false);
      }
      list[i] = list[i].withPinned(true);
      found = true;
    }
    if (!found) throw const RepositoryException('Utas tidak ditemukan');
  }

  @override
  Future<void> unpinThread(String communityId, String threadId) async {
    await _delay();
    var found = false;
    final existing = await ThreadRepository.instance.fetchThreadById(threadId);
    if (existing != null) {
      ThreadRepository.instance.upsertThread(existing.withPinned(false));
      found = true;
    }
    final list = _threads[communityId] ?? [];
    final i = list.indexWhere((t) => t.id == threadId);
    if (i >= 0) {
      list[i] = list[i].withPinned(false);
      found = true;
    }
    if (!found) throw const RepositoryException('Utas tidak ditemukan');
  }

  @override
  Future<List<Report>> listReports(String communityId) async {
    await _delay();
    final list = [...(_reports[communityId] ?? <Report>[])];
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> rejectReport(String communityId, String reportId) async {
    await _delay();
    final list = _reports[communityId] ?? [];
    final i = list.indexWhere((r) => r.id == reportId);
    if (i < 0) throw const RepositoryException('Laporan tidak ditemukan');
    if (list[i].status != ReportStatus.menunggu) {
      throw const RepositoryException('Laporan ini sudah diproses');
    }
    list[i] = list[i].copyWith(status: ReportStatus.ditolak);
  }

  @override
  Future<void> deleteReportedContent(
    String communityId,
    String reportId,
  ) async {
    await _delay();
    final list = _reports[communityId] ?? [];
    final i = list.indexWhere((r) => r.id == reportId);
    if (i < 0) throw const RepositoryException('Laporan tidak ditemukan');
    final r = list[i];
    if (r.status != ReportStatus.menunggu) {
      throw const RepositoryException('Laporan ini sudah diproses');
    }
    if (r.targetType == ReportTargetType.thread) {
      _threads[communityId]?.removeWhere((t) => t.id == r.targetId);
    }
    list[i] = r.copyWith(status: ReportStatus.diproses);
  }
}
