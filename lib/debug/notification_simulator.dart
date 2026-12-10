// lib/debug/notification_simulator.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:unand_space/data/repositories/thread_repository.dart';
import 'package:unand_space/models/report.dart';
import 'package:unand_space/models/thread_comment.dart';
import 'package:unand_space/models/thread_post.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/repositories/report_repository.dart';

/// Tombol simulasi di halaman Notifikasi hanya tampil saat mode debug.
/// Ubah ke `true` kalau ingin menampilkannya juga di build profile/release
/// (misalnya saat presentasi memakai APK).
const bool kEnableNotificationSimulator = kDebugMode;

/// Jenis aktivitas yang bisa disimulasikan.
enum NotificationSimulation {
  commentOnMyThread('Komentar baru di utas saya', Icons.chat_bubble_outline),
  replyToMyComment('Balasan atas komentar saya', Icons.reply),
  mention('Disebut (@) di komentar', Icons.alternate_email),
  upvoteMyThread('Upvote pada utas saya', Icons.arrow_upward),
  reportStatus('Status laporan saya berubah', Icons.shield_outlined);

  const NotificationSimulation(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _Person {
  const _Person(this.name, this.badge);
  final String name;
  final String badge;
}

/// Menyisipkan aktivitas "pengguna lain" ke data utas dan laporan, supaya
/// notifikasi FR-07 bisa didemokan tanpa backend. Memakai method repository
/// yang sama dengan aplikasi, jadi hasilnya persis seperti aktivitas asli.
class NotificationSimulator {
  NotificationSimulator._();

  static const List<_Person> _people = [
    _Person('Aisyah Putri', "FK '21"),
    _Person('Fajar Pratama', "FTI '22"),
    _Person('Dinda Maharani', "FEB '23"),
    _Person('Rizky Aditya', "FMIPA '21"),
  ];

  static const List<String> _comments = [
    'Setuju, info ini sangat membantu. Terima kasih sudah berbagi!',
    'Boleh tahu sumbernya dari mana kak? Mau saya cek juga.',
    'Saya pernah mengalami hal yang sama, solusinya tanya langsung ke bagian akademik.',
    'Terima kasih banyak kak, sangat membantu alur pengurusannya.',
  ];

  static int _counter = 0;

  static _Person _nextPerson() => _people[_counter++ % _people.length];

  static String _nextComment() => _comments[_counter % _comments.length];

  /// Jalankan simulasi. Mengembalikan pesan ringkas untuk snackbar.
  static Future<String> run(
    NotificationSimulation kind,
    ReportRepository reports,
  ) async {
    try {
      switch (kind) {
        case NotificationSimulation.commentOnMyThread:
          final thread = await _myThread();
          final person = _nextPerson();
          await _comment(thread.id, person, _nextComment());
          return '${person.name} mengomentari utasmu.';

        case NotificationSimulation.replyToMyComment:
          final mine = await _myComment();
          final person = _nextPerson();
          await _comment(
            mine.threadId,
            person,
            _nextComment(),
            parentId: mine.id,
          );
          return '${person.name} membalas komentarmu.';

        case NotificationSimulation.mention:
          final threads = ThreadRepository.instance.threads;
          final thread = threads.isNotEmpty ? threads.first : await _myThread();
          final person = _nextPerson();
          final handle = UserProfile.demo.name.trim().split(RegExp(r'\s+')).first;
          await _comment(
            thread.id,
            person,
            '@$handle coba cek info ini, sepertinya relevan dengan pertanyaanmu.',
          );
          return '${person.name} menyebutmu di sebuah komentar.';

        case NotificationSimulation.upvoteMyThread:
          final thread = await _myThread();
          await ThreadRepository.instance.voteThread(
            threadId: thread.id,
            userName: 'Penonton ${++_counter}',
            vote: 1,
          );
          return 'Utasmu mendapat 1 upvote baru.';

        case NotificationSimulation.reportStatus:
          return await _changeReportStatus(reports);
      }
    } on ThreadException catch (error) {
      return error.message;
    } catch (error) {
      return 'Simulasi gagal: $error';
    }
  }

  // ───────────────────────────────────────────────────────────────────────

  static Future<ThreadComment> _comment(
    String threadId,
    _Person person,
    String content, {
    String? parentId,
  }) {
    return ThreadRepository.instance.addComment(
      threadId: threadId,
      authorName: person.name,
      authorBadge: person.badge,
      content: content,
      parentId: parentId,
    );
  }

  /// Utas milik pengguna demo; dibuat otomatis kalau belum ada.
  static Future<ThreadPost> _myThread() async {
    final repo = ThreadRepository.instance;
    final me = UserProfile.demo.name;
    for (final t in repo.threads) {
      if (t.authorName == me) return t;
    }
    return repo.createThread(
      title: 'Tips lolos seleksi asisten laboratorium semester ini',
      content:
          'Halo semua, ada yang punya pengalaman seleksi asisten laboratorium? '
          'Boleh bagi tips persiapannya.',
      topics: const [],
      photos: const [],
      author: UserProfile.demo,
      isAnonymous: false,
    );
  }

  /// Komentar milik pengguna demo; dibuat otomatis kalau belum ada.
  static Future<ThreadComment> _myComment() async {
    final repo = ThreadRepository.instance;
    final me = UserProfile.demo.name;
    for (final t in repo.threads) {
      final comments = await repo.fetchComments(t.id);
      for (final c in comments) {
        if (c.authorName == me && !c.isDeleted && c.depth < 4) return c;
      }
    }
    final threads = repo.threads;
    final thread = threads.isNotEmpty ? threads.first : await _myThread();
    return repo.addComment(
      threadId: thread.id,
      authorName: me,
      authorBadge: UserProfile.demo.badge,
      content: 'Menurut saya sebaiknya mulai dari dasar-dasarnya dulu.',
    );
  }

  static Future<String> _changeReportStatus(ReportRepository reports) async {
    final all = await reports.getMyReports();
    Report? target;
    for (final r in all) {
      if (r.status == ReportStatus.menunggu) {
        target = r;
        break;
      }
    }
    if (target == null) {
      return 'Belum ada laporan berstatus Menunggu. '
          'Laporkan sebuah konten dulu lewat menu Laporkan.';
    }
    if (reports is! InMemoryReportRepository) {
      return 'Simulasi status hanya tersedia untuk repository in-memory.';
    }
    // Bergantian: Dihapus (diproses) dan Ditolak.
    final next =
        (_counter++).isEven ? ReportStatus.diproses : ReportStatus.ditolak;
    reports.debugSetStatus(target.id, next);
    return 'Laporan ${target.id} berubah menjadi "${next.moderatorLabel}".';
  }
}