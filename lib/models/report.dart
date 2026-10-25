import 'report_reason.dart';
import 'report_target.dart';

/// Status laporan (PRD Flow 5). Laporan baru selalu "Menunggu".
/// Untuk moderator (FR-11): diproses = konten sudah dihapus.
enum ReportStatus {
  menunggu('Menunggu'),
  diproses('Diproses'),
  ditolak('Ditolak');

  const ReportStatus(this.label);

  final String label;

  String get apiValue => name;

  /// Label di antrean moderator. Di sisi moderator, "diproses" berarti
  /// konten yang dilaporkan sudah dihapus.
  String get moderatorLabel => switch (this) {
        ReportStatus.menunggu => 'Menunggu',
        ReportStatus.diproses => 'Dihapus',
        ReportStatus.ditolak => 'Ditolak',
      };
}

/// Model laporan tunggal untuk FR-04 (pelapor) dan FR-11 (moderator).
class Report {
  const Report({
    required this.id,
    required this.reporterId,
    required this.targetType,
    required this.targetId,
    required this.targetExcerpt,
    required this.targetAuthorName,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.description,
    this.targetCommunityName,
    this.code,
    this.targetPostedAt,
    this.upvotes = 0,
    this.commentCount = 0,
  });

  final String id;
  final String reporterId;
  final ReportTargetType targetType;
  final String targetId;
  final String targetExcerpt;
  final String targetAuthorName;
  final ReportReason reason;
  final String? description;
  final String? targetCommunityName;
  final ReportStatus status;
  final DateTime createdAt;

  // --- Opsional, dipakai antrean moderator (FR-11) ---
  final String? code; // contoh: #REP-104
  final DateTime? targetPostedAt;
  final int upvotes;
  final int commentCount;

  String get displayCode => code ?? '#$id';

  Report copyWith({ReportStatus? status}) => Report(
        id: id,
        reporterId: reporterId,
        targetType: targetType,
        targetId: targetId,
        targetExcerpt: targetExcerpt,
        targetAuthorName: targetAuthorName,
        reason: reason,
        description: description,
        targetCommunityName: targetCommunityName,
        status: status ?? this.status,
        createdAt: createdAt,
        code: code,
        targetPostedAt: targetPostedAt,
        upvotes: upvotes,
        commentCount: commentCount,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'report_id': id,
        'reporter_id': reporterId,
        'target_type': targetType.apiValue,
        'target_id': targetId,
        'reason': reason.apiValue,
        'description': description,
        'status': status.apiValue,
        'created_at': createdAt.toIso8601String(),
      };
}
