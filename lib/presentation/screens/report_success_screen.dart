// Paket Dart untuk sin/cos (posisi konfeti)
import 'dart:math' as math;

// Paket Flutter Material (widget UI)
import 'package:flutter/material.dart';
// Untuk fitur salin ke clipboard (ID laporan)
import 'package:flutter/services.dart';
// Provider untuk mengakses daftar konten yang disembunyikan
import 'package:provider/provider.dart';

// Model laporan (data yang ditampilkan di layar sukses)
import 'package:unand_space/models/report.dart';
// Target laporan (utas / komentar) yang akan disembunyikan
import 'package:unand_space/models/report_target.dart';
// Tema aplikasi
import 'package:unand_space/core/theme/app_theme.dart';
import 'package:unand_space/core/utils/breakpoints.dart';
// Daftar utas & komentar yang disembunyikan pengguna
import 'package:unand_space/presentation/viewmodels/hidden_content_view_model.dart';
// Timeline status dan chip status laporan
import 'package:unand_space/presentation/widgets/report_timeline.dart';
// Layar "Laporan Saya" (tombol "Lihat Riwayat Laporan")
import 'my_reports_screen.dart';

// =============================================================================
// FEEDBACK + NAVIGATION / RESULT (FR-04): Layar konfirmasi setelah laporan
// berhasil dikirim.
//
// FEEDBACK:
//   - Menampilkan konfirmasi visual (animasi ceklis + konfeti + halo).
//   - Menampilkan ID laporan, status "Menunggu", dan tahapan selanjutnya.
//
// NAVIGATION / RESULT:
//   - Tombol "Kembali ke utas" mengembalikan [report] ke layar sebelumnya.
//   - Tombol "Lihat status laporan" membuka layar "Laporan saya".
// =============================================================================

/// Layar "Status Laporan". Data masuk: [report]. Result keluar: report (pop).
class ReportSuccessScreen extends StatefulWidget {
  const ReportSuccessScreen({super.key, required this.report, this.target});

  // Laporan yang berhasil dikirim (diterima dari form laporan)
  final Report report;

  // Konten yang dilaporkan. Dipakai agar toggle "Sembunyikan postingan ini"
  // benar-benar menyembunyikan utas/komentar tersebut.
  final ReportTarget? target;

  @override
  State<ReportSuccessScreen> createState() => _ReportSuccessScreenState();
}

class _ReportSuccessScreenState extends State<ReportSuccessScreen>
    with SingleTickerProviderStateMixin {
  // State untuk toggle "Sembunyikan postingan ini" (default: disembunyikan)
  bool _hide = true;

  // ---------------------------------------------------------------------------
  // ANIMASI CEKLIS (gabungan konfeti + halo)
  // Satu controller, durasi total 2550 ms, dibagi menjadi beberapa tahap:
  //   1) Lingkaran muncul dengan efek membal   (0    - 400 ms)
  //   2) Tanda centang tergambar               (300  - 650 ms)
  //   3) Konfeti menyebar & memudar            (350  - 1100 ms)
  //   4) Halo: 3 gelombang bergantian          (650  - 2550 ms)
  // ---------------------------------------------------------------------------
  static const int _totalMs = 2550;
  static const List<int> _ringStartMs = <int>[650, 1200, 1750];
  static const int _ringLenMs = 800;

  late final AnimationController _anim;
  late final Animation<double> _circleScale;
  late final Animation<double> _checkDraw;
  late final Animation<double> _confetti;
  late final List<Animation<double>> _rings;

  // Membuat animasi untuk satu tahap: aktif di rentang [startMs, endMs]
  Animation<double> _seg(int startMs, int endMs, Curve curve) {
    return CurvedAnimation(
      parent: _anim,
      curve: Interval(startMs / _totalMs, endMs / _totalMs, curve: curve),
    );
  }

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    );

    _circleScale = _seg(0, 400, Curves.easeOutBack);
    _checkDraw = _seg(300, 650, Curves.easeOut);
    _confetti = _seg(350, 1100, Curves.easeOut);
    _rings = _ringStartMs
        .map((int s) => _seg(s, s + _ringLenMs, Curves.easeOut))
        .toList();

    // Mulai animasi sekali saat layar pertama kali tampil
    _anim.forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // HIDE: menyembunyikan konten yang dilaporkan bila toggle aktif.
  // Penyembunyian hanya memengaruhi tampilan pengguna ini (data tidak dihapus)
  // dan bisa dibatalkan lewat layar "Utas & komentar disembunyikan".
  // ---------------------------------------------------------------------------
  void _applyHide() {
    final ReportTarget? target = widget.target;
    if (!_hide || target == null) return;

    final HiddenContentViewModel hidden =
        context.read<HiddenContentViewModel>();
    if (target.type == ReportTargetType.thread) {
      hidden.hideThread(target.id);
    } else if (target.threadId != null) {
      hidden.hideComment(target.threadId!, target.id);
    }
  }

  // NAVIGATION / RESULT: terapkan pilihan sembunyikan, lalu kembali membawa
  // [report] ke layar sebelumnya.
  void _finish() {
    _applyHide();
    Navigator.of(context).pop(widget.report);
  }

  // Widget animasi ceklis (konfeti + halo di belakang, lingkaran + centang di depan)
  Widget _buildAnimatedCheck() {
    return AnimatedBuilder(
      animation: _anim,
      builder: (BuildContext context, Widget? child) {
        return SizedBox(
          width: 160,
          height: 160,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              // Lapisan belakang: halo + konfeti
              CustomPaint(
                size: const Size(160, 160),
                painter: _BurstPainter(
                  confetti: _confetti.value,
                  rings: <double>[for (final Animation<double> r in _rings) r.value],
                  primary: context.adaptivePrimary,
                ),
              ),
              // Lingkaran utama: muncul dengan efek membal
              Transform.scale(
                scale: _circleScale.value,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: context.adaptivePrimaryContainer, shape: BoxShape.circle),
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: context.adaptivePrimary,
                    // Tanda centang yang digambar bertahap
                    child: CustomPaint(
                      size: const Size(38, 38),
                      painter: _CheckPainter(
                        progress: _checkDraw.value,
                        color: context.adaptiveOnPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) =>
      FaizThemed(child: Builder(builder: _buildThemed));

  Widget _buildThemed(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Report report = widget.report;
    final bool canHide = widget.target != null;

    return PopScope(
      // Tombol back sistem dinonaktifkan agar [report] selalu diteruskan
      // lewat tombol "Kembali ke utas".
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Laporan terkirim'),
        ),
        body: SafeArea(
          child: ResponsiveCenter(
            child: Column(
            children: <Widget>[
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  children: <Widget>[
                    // Ceklis beranimasi, diperkecil agar semua konten muat
                    // tanpa scroll.
                    Center(
                      child: SizedBox(
                        height: 96,
                        child: FittedBox(child: _buildAnimatedCheck()),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Laporan terkirim',
                        textAlign: TextAlign.center,
                        style: text.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(
                      'Moderator akan meninjau laporan Anda maksimal '
                      '1\u00d724 jam kerja.',
                      textAlign: TextAlign.center,
                      style: text.bodyMedium
                          ?.copyWith(color: context.adaptiveTextSecondary),
                    ),
                    const SizedBox(height: 12),
                    Center(child: StatusChip(status: report.status)),
                    const SizedBox(height: 20),

                    // ID laporan + salin
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: context.adaptiveSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.adaptiveBorder),
                      ),
                      child: Row(
                        children: <Widget>[
                          Text('ID laporan',
                              style: TextStyle(
                                  color: context.adaptiveTextSecondary)),
                          const Spacer(),
                          Flexible(
                            child: Text(report.id,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: context.adaptivePrimary,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w700)),
                          ),
                          IconButton(
                            tooltip: 'Salin ID laporan',
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: report.id));
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('ID laporan disalin')));
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Timeline tahapan
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.adaptiveSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.adaptiveBorder),
                      ),
                      child: ReportTimeline(report: report),
                    ),

                    // Hasil penyembunyian dengan opsi urungkan
                    if (canHide) ...<Widget>[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: context.adaptivePrimaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                                _hide
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 18,
                                color: context.adaptivePrimary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _hide
                                    ? 'Postingan disembunyikan dari linimasa Anda'
                                    : 'Postingan tetap tampil di linimasa Anda',
                                style: text.bodyMedium?.copyWith(
                                    color: context.adaptivePrimary),
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _hide = !_hide),
                              child: Text(_hide ? 'Urungkan' : 'Sembunyikan'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(Icons.lock_outline,
                            size: 14, color: context.adaptiveTextSecondary),
                        const SizedBox(width: 6),
                        Text('Identitas Anda dirahasiakan',
                            style: text.bodySmall?.copyWith(
                                color: context.adaptiveTextSecondary)),
                      ],
                    ),
                  ],
                ),
              ),
              // Aksi menempel di bawah
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(
                  children: <Widget>[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _finish,
                        child: const Text('Kembali ke utas'),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const MyReportsScreen()),
                      ),
                      child: const Text('Lihat status laporan'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Painter halo + konfeti: digambar di belakang lingkaran utama.
//   - [confetti]: progress konfeti (0.0 - 1.0)
//   - [rings]   : progress tiap gelombang halo (0.0 - 1.0)
// Nilai 0.0 (belum mulai) dan 1.0 (sudah selesai) tidak digambar, jadi tidak
// ada cincin/konfeti yang "nyangkut" di awal atau akhir animasi.
// =============================================================================
class _BurstPainter extends CustomPainter {
  const _BurstPainter({
    required this.confetti,
    required this.rings,
    required this.primary,
  });

  final double confetti;
  final List<double> rings;

  // Warna utama sesuai tema aktif (terang/gelap)
  final Color primary;

  // Warna konfeti (berulang tiap 4 titik)
  List<Color> get _colors => <Color>[
    primary,
    const Color(0xFFEF9F27),
    const Color(0xFFD85A30),
    const Color(0xFF7F77DD),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);

    // Halo: cincin membesar sambil memudar
    for (final double p in rings) {
      if (p <= 0 || p >= 1) continue;
      final Paint ring = Paint()
        ..color = primary.withValues(alpha: 1 - p)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(center, 34 * (1 + p * 0.9), ring);
    }

    // Konfeti: 12 titik menyebar radial dari pusat
    if (confetti > 0 && confetti < 1) {
      for (int i = 0; i < 12; i++) {
        final bool odd = i.isOdd;
        final double angle = i * math.pi / 6 + 0.2;
        final double dist = 44 + (odd ? 30 : 22) * confetti;
        final double radius = (odd ? 3.0 : 4.2) * (1 - confetti * 0.5);
        final Paint dot = Paint()
          ..color = _colors[i % 4].withValues(alpha: 1 - confetti);
        canvas.drawCircle(
          center + Offset(math.cos(angle) * dist, math.sin(angle) * dist),
          radius,
          dot,
        );
      }
    }
  }

  // Selalu repaint: painter ini dipanggil tiap frame animasi
  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) => true;
}

// =============================================================================
// Painter tanda centang: menggambar garis centang secara bertahap sesuai
// [progress] (0.0 = kosong, 1.0 = centang penuh).
// =============================================================================
class _CheckPainter extends CustomPainter {
  const _CheckPainter({required this.progress, required this.color});

  final double progress;

  // Warna garis centang (kontras terhadap lingkaran primer)
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Titik-titik centang: kiri -> bawah -> kanan atas
    final Path path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.54)
      ..lineTo(size.width * 0.42, size.height * 0.76)
      ..lineTo(size.width * 0.82, size.height * 0.28);

    // Ambil sebagian path sesuai progress animasi
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CheckPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
