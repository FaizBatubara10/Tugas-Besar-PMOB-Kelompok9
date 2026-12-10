// =============================================================================
// INPUT / EVENT (FR-04): Daftar alasan pelaporan yang dapat dipilih pengguna.
// Urutan mengikuti desain Figma; "Lainnya" ditaruh terakhir.
//
// VALIDATION: Jika alasan yang dipilih adalah "Lainnya", maka field
// keterangan menjadi WAJIB diisi (lihat ReportFormViewModel.isDescriptionRequired).
// =============================================================================
enum ReportReason {
  // Konten tidak pantas / asusila
  kodeEtik(
    'Pelanggaran Kode Etik Kampus / Asusila',
    'Kode Etik',
    'Konten tidak pantas, pornografi, atau melanggar norma tata susila kampus.',
  ),
  // Ujaran kebencian berdasarkan ras, agama, atau golongan
  sara(
    'Ujaran Kebencian & SARA',
    'SARA',
    'Diskriminasi, fitnah rasial, penistaan agama, antargolongan, atau gender.',
  ),
  // Spam atau penipuan berkedok promosi
  spam(
    'Pesan Spam / Penipuan',
    'Spam',
    'Promosi komersial ilegal, phishing akun kampus, tautan mencurigakan, '
        'atau spam berulang.',
  ),
  // Pelecehan atau perundungan secara siber
  pelecehan(
    'Pelecehan / Perundungan (Cyberbullying)',
    'Pelecehan',
    'Ancaman, intimidasi, serangan verbal personal, doxing, atau '
        'perundungan siber.',
  ),
  // Informasi palsu/hoaks seputar kegiatan akademik
  hoaks(
    'Informasi Palsu / Hoaks Seputar Akademik',
    'Hoaks',
    'Penyebaran informasi keliru terkait jadwal KRS, UKT, pengumuman '
        'rektorat, atau beasiswa.',
  ),
  // Pelanggaran hak cipta atau plagiasi karya ilmiah
  hakCipta(
    'Pelanggaran Hak Cipta / Plagiasi',
    'Hak Cipta',
    'Penggunaan karya ilmiah, berkas tugas, atau materi berhak cipta '
        'tanpa izin sah.',
  ),
  // Alasan di luar kategori di atas — VALIDATION: keterangan wajib diisi
  lainnya(
    'Lainnya',
    'Lainnya',
    'Alasan lain di luar kategori di atas. Keterangan wajib diisi.',
  );

  // Konstruktor enum menerima label tampilan dan deskripsi penjelasan
  const ReportReason(this.label, this.shortLabel, this.description);

  // Label singkat yang tampil di setiap kartu pilihan alasan
  final String label;

  // Label pendek untuk chip (antrean laporan moderator FR-11)
  final String shortLabel;

  // Deskripsi detail yang tampil di bawah label pada kartu pilihan
  final String description;

  // Nama enum (catatan: BUKAN nilai yang diterima backend; untuk kirim ke
  // backend pakai _reasonToApi di HttpReportRepository)
  String get apiValue => name;

  /// Mengubah teks dari backend/UI menjadi enum.
  /// Menerima nilai backend ("spam", "hoaks", "lainnya", ...), nama enum,
  /// label, maupun label pendek. Tidak dikenali -> [ReportReason.lainnya].
  ///
  /// Dipakai sebagai: ReportReason.fromLabel(m['reason']?.toString() ?? 'Lainnya')
  /// (static method, jadi tidak memicu error "Enums can't be instantiated").
  static ReportReason fromLabel(String value) {
    final v = value.trim().toLowerCase();

    for (final r in ReportReason.values) {
      if (r.name.toLowerCase() == v ||
          r.label.toLowerCase() == v ||
          r.shortLabel.toLowerCase() == v) {
        return r;
      }
    }

    if (v.contains('spam')) return ReportReason.spam;
    if (v.contains('hoaks')) return ReportReason.hoaks;
    if (v.contains('sara')) return ReportReason.sara;
    if (v.contains('pelecehan')) return ReportReason.pelecehan;
    if (v.contains('hak') || v.contains('cipta')) return ReportReason.hakCipta;
    if (v.contains('etik') || v.contains('asusila')) {
      return ReportReason.kodeEtik;
    }
    return ReportReason.lainnya;
  }
}