import 'package:flutter/foundation.dart' show debugPrint;
import 'package:unand_space/models/community.dart';
import 'package:unand_space/models/report.dart';
import 'package:unand_space/models/report_reason.dart';
import 'package:unand_space/models/report_target.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/repositories/community_repository.dart';
import 'package:unand_space/services/api_service.dart';

class HttpCommunityRepository implements CommunityRepository {
  final ApiService _api = ApiService.instance;

  /// Mencatat error lalu melemparnya ke UI. Tidak ada lagi fallback diam-diam
  /// ke data memori: kalau backend gagal, pengguna melihat pesan errornya.
  Never _fail(String op, Object e) {
    debugPrint('[Community] $op GAGAL: $e');
    if (e is RepositoryException) throw e;
    throw RepositoryException(e is ApiException ? e.message : e.toString());
  }

  CommunityCategory _parseCategory(String? cat) {
    switch (cat?.toLowerCase()) {
      case 'hima':
        return CommunityCategory.hima;
      case 'bem':
        return CommunityCategory.bem;
      case 'ukm':
        return CommunityCategory.ukm;
      case 'study_group':
      case 'studygroup':
        return CommunityCategory.studyGroup;
      case 'hobby':
      default:
        return CommunityCategory.hobby;
    }
  }

  String _categoryToApi(CommunityCategory cat) {
    switch (cat) {
      case CommunityCategory.hima:
        return 'hima';
      case CommunityCategory.bem:
        return 'bem';
      case CommunityCategory.ukm:
        return 'ukm';
      case CommunityCategory.studyGroup:
        return 'study_group';
      case CommunityCategory.hobby:
        return 'hobby';
    }
  }

  CommunityRole _parseRole(String? role) {
    switch (role?.toLowerCase()) {
      case 'creator':
        return CommunityRole.creator;
      case 'moderator':
        return CommunityRole.moderator;
      default:
        return CommunityRole.guest;
    }
  }

  ReportReason _parseReason(String? val) {
    final v = val?.toLowerCase() ?? '';
    if (v.contains('spam')) return ReportReason.spam;
    if (v.contains('hoaks')) return ReportReason.hoaks;
    if (v.contains('sara')) return ReportReason.sara;
    if (v.contains('pelecehan')) return ReportReason.pelecehan;
    if (v.contains('hak') || v.contains('cipta')) return ReportReason.hakCipta;
    if (v.contains('etik')) return ReportReason.kodeEtik;
    return ReportReason.lainnya;
  }

  Community _fromMap(
    Map<String, dynamic> m, {
    CommunityRole defaultRole = CommunityRole.guest,
  }) {
    final currentUserId = UserProfile.current.id;
    final creatorId = m['creator_id']?.toString();
    final rawRole = m['user_role']?.toString();

    final CommunityRole resolvedRole;
    if (currentUserId != null &&
        creatorId != null &&
        creatorId == currentUserId) {
      resolvedRole = CommunityRole.creator;
    } else if (rawRole != null && rawRole.isNotEmpty) {
      resolvedRole = _parseRole(rawRole);
    } else {
      resolvedRole = defaultRole;
    }

    final isJoinedInDb =
        resolvedRole != CommunityRole.guest ||
        (rawRole != null && rawRole.isNotEmpty);

    return Community(
      id: m['id'].toString(),
      name: m['name'] ?? '',
      description: m['description'] ?? '',
      category: _parseCategory(m['category']?.toString()),
      isPublic: m['is_public'] == 1 || m['is_public'] == true,
      iconUrl: m['icon_url'],
      coverUrl: m['cover_url'],
      rules: m['rules'],
      creatorName: m['creator_name'],
      memberCount: int.tryParse(m['member_count']?.toString() ?? '1') ?? 1,
      myRole: resolvedRole,
      isJoinedByDefault: isJoinedInDb,
      createdAt: m['created_at'] != null ? DateTime.tryParse(m['created_at'].toString()) : null,
    );
  }

  @override
  Future<List<Community>> list() async {
    try {
      final res = await _api.get('/communities');
      if (res is List) {
        return res.map((item) => _fromMap(Map<String, dynamic>.from(item))).toList();
      }
      throw const RepositoryException('Respons server tidak valid.');
    } catch (e) {
      _fail('list', e);
    }
  }

  @override
  Future<bool> isNameTaken(String name, {String? excludeId}) async {
    try {
      final res = await _api.get('/communities', queryParams: {'q': name});
      if (res is List) {
        return res.any((c) =>
            c['id'].toString() != excludeId &&
            c['name'].toString().toLowerCase() == name.trim().toLowerCase());
      }
      throw const RepositoryException('Respons server tidak valid.');
    } catch (e) {
      _fail('isNameTaken', e);
    }
  }

  @override
  Future<Community> create(CommunityDraft draft) async {
    try {
      final res = await _api.post('/communities', body: {
        'name': draft.name,
        'description': draft.description,
        'category': _categoryToApi(draft.category),
        'is_public': draft.isPublic,
        'rules': draft.rules,
        'icon_url': draft.iconPath,
        'cover_url': draft.coverPath,
      });
      return _fromMap(
        Map<String, dynamic>.from(res),
        defaultRole: CommunityRole.creator,
      );
    } catch (e) {
      _fail('create', e);
    }
  }

  @override
  Future<Community> update(String id, CommunityDraft draft) async {
    try {
      final res = await _api.put('/communities/$id', body: {
        'name': draft.name,
        'description': draft.description,
        'category': _categoryToApi(draft.category),
        'is_public': draft.isPublic,
        'rules': draft.rules,
        'icon_url': draft.iconPath,
        'cover_url': draft.coverPath,
      });
      return _fromMap(
        Map<String, dynamic>.from(res),
        defaultRole: CommunityRole.creator,
      );
    } catch (e) {
      _fail('update', e);
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _api.delete('/communities/$id');
    } catch (e) {
      _fail('delete', e);
    }
  }

  @override
  Future<Community> updateRules(String id, String rules) async {
    try {
      await _api.put('/communities/$id/rules', body: {'rules': rules});
      final res = await _api.get('/communities/$id');
      return _fromMap(
        Map<String, dynamic>.from(res),
        defaultRole: CommunityRole.creator,
      );
    } catch (e) {
      _fail('updateRules', e);
    }
  }

  @override
  Future<List<Moderator>> listModerators(String communityId) async {
    try {
      final res = await _api.get('/communities/$communityId/moderators');
      if (res is List) {
        return res.map((m) {
          final map = Map<String, dynamic>.from(m);
          return Moderator(
            id: map['id'].toString(),
            name: map['full_name']?.toString() ?? map['username']?.toString() ?? '',
            isCreator: map['role'] == 'creator',
          );
        }).toList();
      }
      throw const RepositoryException('Respons server tidak valid.');
    } catch (e) {
      _fail('listModerators', e);
    }
  }

  /// Memetakan input nama/username/email ke user_id database jika server backend
  /// belum di-restart dan masih mengharapkan user_id langsung.
  String _resolveKnownUserId(String raw) {
    final q = raw.trim().toLowerCase();
    const knownUsers = <String, List<String>>{
      'u-faiz-001': ['faiz', 'faizbatubara', 'faiz@student.unand.ac.id', 'ahmad faiz batubara'],
      'u-dea-002': ['dea', 'deaarlia', 'dea@student.unand.ac.id', 'dea arlia'],
      'u-syifa-003': ['syifa', 'syifakhalishah', 'syifa@student.unand.ac.id', 'syifa khalishah nugroho'],
      'u-delvara-004': ['delvara', 'delvararenjana', 'delvara@student.unand.ac.id', 'delvara renjana'],
      'u-rafly-005': ['rafly', 'raflypratama', 'rafly@student.unand.ac.id', 'rafly pratama'],
      'u-annisa-006': ['annisa', 'annisaputri', 'annisa@student.unand.ac.id', 'annisa putri'],
      'u-rafi-007': ['rafi', 'rafikurniawan', 'rafi@student.unand.ac.id', 'rafi kurniawan'],
      'u-aisyah-008': ['aisyah', 'aisyahputri', 'aisyah@student.unand.ac.id', 'aisyah putri'],
    };
    for (final entry in knownUsers.entries) {
      if (entry.key == q || entry.value.any((alias) => alias == q || alias.contains(q))) {
        return entry.key;
      }
    }
    return raw.trim();
  }

  @override
  Future<Moderator> appointModerator(String communityId, String identifier) async {
    try {
      final resolvedId = _resolveKnownUserId(identifier);
      final res = await _api.post(
        '/communities/$communityId/moderators',
        body: {'user_id': resolvedId},
      );
      if (res is Map && (res['full_name'] != null || res['username'] != null)) {
        final map = Map<String, dynamic>.from(res);
        return Moderator(
          id: (map['id'] ?? resolvedId).toString(),
          name: (map['full_name'] ?? map['username'] ?? identifier).toString(),
          isCreator: map['role'] == 'creator',
        );
      }
      final updatedList = await listModerators(communityId);
      final found = updatedList.where((m) => m.id == resolvedId).toList();
      if (found.isNotEmpty) return found.first;
      return Moderator(id: resolvedId, name: identifier.trim());
    } catch (e) {
      if (e.toString().contains('foreign key constraint fails')) {
        throw const RepositoryException('Pengguna tidak ditemukan di database.');
      }
      _fail('appointModerator', e);
    }
  }

  @override
  Future<void> revokeModerator(String communityId, String moderatorId) async {
    try {
      await _api.delete('/communities/$communityId/moderators/$moderatorId');
    } catch (e) {
      _fail('revokeModerator', e);
    }
  }

  @override
  Future<List<ThreadPost>> listThreads(String communityId) async {
    try {
      final res = await _api.get('/threads', queryParams: {'community_id': communityId});
      if (res is List) {
        return res.map((t) {
          final m = Map<String, dynamic>.from(t);
          return ThreadPost(
            id: m['id'].toString(),
            title: m['title'] ?? '',
            content: m['content'] ?? '',
            authorName: m['author_name'] ?? 'Mahasiswa',
            authorBadge: 'Anggota',
            isAnonymous: m['is_anonymous'] == 1 || m['is_anonymous'] == true,
            community: m['community_name'] ?? 'Komunitas',
            upvotes: int.tryParse(m['upvotes']?.toString() ?? '0') ?? 0,
            upvoteCount: int.tryParse(m['upvotes']?.toString() ?? '0') ?? 0,
            downvoteCount: int.tryParse(m['downvotes']?.toString() ?? '0') ?? 0,
            comments: int.tryParse(m['comment_count']?.toString() ?? '0') ?? 0,
            isPinned: m['is_pinned'] == 1 || m['is_pinned'] == true,
            createdAt: m['created_at'] != null ? DateTime.tryParse(m['created_at'].toString()) ?? DateTime.now() : DateTime.now(),
          );
        }).toList();
      }
      throw const RepositoryException('Respons server tidak valid.');
    } catch (e) {
      _fail('listThreads', e);
    }
  }

  @override
  Future<void> pinThread(String communityId, String threadId) async {
    try {
      await _api.post('/threads/$threadId/pin');
    } catch (e) {
      _fail('pinThread', e);
    }
  }

  @override
  Future<void> unpinThread(String communityId, String threadId) async {
    try {
      await _api.delete('/threads/$threadId/pin');
    } catch (e) {
      _fail('unpinThread', e);
    }
  }

  @override
  Future<List<Report>> listReports(String communityId) async {
    try {
      final res = await _api.get('/reports/community/$communityId');
      if (res is List) {
        return res.map((r) {
          final m = Map<String, dynamic>.from(r);
          return Report(
            id: m['id'].toString(),
            reporterId: m['reporter_name'] ?? 'Pelapor',
            targetType: m['target_type'] == 'comment' ? ReportTargetType.comment : ReportTargetType.thread,
            targetId: m['target_id'].toString(),
            targetExcerpt: m['target_excerpt'] ?? '',
            targetAuthorName: 'Penulis Konten',
            reason: _parseReason(m['reason']?.toString()),
            status: m['status'] == 'diproses'
                ? ReportStatus.diproses
                : m['status'] == 'ditolak'
                    ? ReportStatus.ditolak
                    : ReportStatus.menunggu,
            description: m['description'],
            createdAt: m['created_at'] != null ? DateTime.tryParse(m['created_at'].toString()) ?? DateTime.now() : DateTime.now(),
          );
        }).toList();
      }
      throw const RepositoryException('Respons server tidak valid.');
    } catch (e) {
      _fail('listReports', e);
    }
  }

  @override
  Future<void> rejectReport(String communityId, String reportId) async {
    try {
      await _api.put('/reports/$reportId/reject');
    } catch (e) {
      _fail('rejectReport', e);
    }
  }

  @override
  Future<void> deleteReportedContent(String communityId, String reportId) async {
    try {
      await _api.put('/reports/$reportId/process');
    } catch (e) {
      _fail('deleteReportedContent', e);
    }
  }
}

