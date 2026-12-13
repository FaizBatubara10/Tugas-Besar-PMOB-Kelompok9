import 'package:unand_space/models/report.dart';
import 'package:unand_space/models/report_reason.dart';
import 'package:unand_space/models/report_target.dart';
import 'package:unand_space/repositories/report_repository.dart';
import 'package:unand_space/services/api_service.dart';

class HttpReportRepository implements ReportRepository {
  final ApiService _api = ApiService.instance;
  final InMemoryReportRepository _fallback = InMemoryReportRepository();

  String _reasonToApi(ReportReason reason) {
    final label = reason.label.toLowerCase();
    if (label.contains('spam')) return 'spam';
    if (label.contains('hoaks')) return 'hoaks';
    if (label.contains('sara')) return 'sara';
    if (label.contains('pelecehan')) return 'pelecehan';
    if (label.contains('mendesak')) return 'mendesak';
    return 'lainnya';
  }

  ReportStatus _parseStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'diproses':
        return ReportStatus.diproses;
      case 'ditolak':
        return ReportStatus.ditolak;
      case 'menunggu':
      default:
        return ReportStatus.menunggu;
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

  @override
  Future<Report> submitReport({
    required ReportTarget target,
    required ReportReason reason,
    String? description,
  }) async {
    try {
      final res = await _api.post(
        '/reports',
        body: {
          'target_type': target.type == ReportTargetType.comment
              ? 'comment'
              : 'thread',
          'target_id': target.id,
          'reason': _reasonToApi(reason),
          'description': description,
        },
      );

      return Report(
        id: res is Map && res['report_id'] != null
            ? res['report_id'].toString()
            : DateTime.now().millisecondsSinceEpoch.toString(),
        reporterId: 'saya',
        targetType: target.type,
        targetId: target.id,
        targetExcerpt: target.excerpt,
        targetAuthorName: target.authorName,
        targetCommunityName: target.communityName,
        reason: reason,
        description: description,
        status: ReportStatus.menunggu,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      if (e is ApiException && e.message.contains('sudah pernah melaporkan')) {
        throw const DuplicateReportException();
      }
      return _fallback.submitReport(
        target: target,
        reason: reason,
        description: description,
      );
    }
  }

  @override
  Future<List<Report>> getMyReports() async {
    try {
      final res = await _api.get('/reports/mine');
      if (res is List) {
        return res.map((item) {
          final m = Map<String, dynamic>.from(item);
          return Report(
            id: m['id'].toString(),
            reporterId: 'saya',
            targetType: m['target_type'] == 'comment'
                ? ReportTargetType.comment
                : ReportTargetType.thread,
            targetId: m['target_id'].toString(),
            targetExcerpt: m['target_excerpt'] ?? '',
            targetAuthorName: 'Penulis Konten',
            targetCommunityName: m['community_name'],
            reason: _parseReason(m['reason']?.toString()),
            description: m['description'],
            status: _parseStatus(m['status']?.toString()),
            createdAt: m['created_at'] != null
                ? DateTime.tryParse(m['created_at'].toString()) ??
                      DateTime.now()
                : DateTime.now(),
          );
        }).toList();
      }
      return await _fallback.getMyReports();
    } catch (_) {
      return _fallback.getMyReports();
    }
  }
}
