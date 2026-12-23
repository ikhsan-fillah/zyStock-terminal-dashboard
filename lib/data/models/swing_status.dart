/// Status sentuhan satu analisa swing.
///
/// Dibaca dari tabel `swing_status` (diisi fungsi evaluasi di repo ML,
/// `sql/012_swing_status_dan_arah.sql`, diterapkan 3 Des 2026). Aplikasi hanya
/// menampilkan; tidak ada perhitungan status dari harga di sini.
library;

import '../../core/berita/hari_bursa.dart';
import '../../core/swing/keputusan_swing.dart';
import '../../core/swing/status_sentuh.dart';
import 'json_helper.dart';

/// Satu baris `swing_status`, satu per `swing_id` (= `swing_analisa.id`).
class SwingStatus {
  /// Membuat status.
  const SwingStatus({
    required this.swingId,
    required this.ticker,
    required this.tanggalAcuan,
    required this.status,
    this.entryTanggal,
    this.tp1Tanggal,
    this.tp2Tanggal,
    this.slTanggal,
    this.batalTanggal,
    this.gapTanggal,
    this.gapKeterangan,
    this.mendekatiLevel,
    this.barTerakhir,
    this.catatan,
    this.dievaluasiPada,
    this.keputusan,
  });

  /// Membaca baris `swing_status`. Kunci [kunciKeputusan] tidak ada di tabel;
  /// ditempelkan repositori live dari `swing_keputusan` dan ikut tersimpan di
  /// cache HP (null atau tidak ada = belum ada keputusan). Wajib: `swing_id`, `ticker`,
  /// `tanggal_acuan`. Teks `status` yang tidak dikenal menjadi
  /// [StatusSentuh.tidakDikenal] (tercatat di log), bukan galat.
  factory SwingStatus.dariJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return SwingStatus(
      swingId: p.teks('swing_id'),
      ticker: p.teks('ticker'),
      tanggalAcuan: p.tanggal('tanggal_acuan'),
      status: StatusSentuh.dariTeks(p.teksOpsional('status')),
      entryTanggal: p.tanggalOpsional('entry_tanggal'),
      tp1Tanggal: p.tanggalOpsional('tp1_tanggal'),
      tp2Tanggal: p.tanggalOpsional('tp2_tanggal'),
      slTanggal: p.tanggalOpsional('sl_tanggal'),
      batalTanggal: p.tanggalOpsional('batal_tanggal'),
      gapTanggal: p.tanggalOpsional('gap_tanggal'),
      gapKeterangan: p.teksOpsional('gap_keterangan'),
      mendekatiLevel: p.boolOpsional('mendekati_level'),
      barTerakhir: p.tanggalOpsional('bar_terakhir'),
      catatan: p.teksOpsional('catatan'),
      dievaluasiPada: p.waktuOpsional('dievaluasi_pada'),
      keputusan: switch (p.petaOpsional(kunciKeputusan)) {
        null => null,
        final k => keputusanDariJson(k),
      },
    );
  }

  /// Membaca baris `swing_keputusan`.
  static KeputusanSwing keputusanDariJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabelKeputusan, json);
    return KeputusanSwing(
      label: LabelKeputusan.dariTeks(p.teksOpsional('keputusan')),
      level: p.teksOpsional('level'),
      tanggal: p.tanggalOpsional('tanggal'),
      closing: p.desimalOpsional('closing'),
      persen: p.desimalOpsional('persen'),
      rasioVolume: p.desimalOpsional('rasio_volume'),
      selesaiTanggal: p.tanggalOpsional('selesai_tanggal'),
    );
  }

  /// Tabel label keputusan (repo ML `sql/024_swing_keputusan.sql`).
  static const String tabelKeputusan = 'swing_keputusan';

  /// Kolom `swing_keputusan` untuk `select(...)`.
  static const String kolomKeputusan =
      'swing_id, keputusan, level, tanggal, closing, persen, rasio_volume, '
      'selesai_tanggal';

  /// Kunci keputusan di JSON gabungan (bukan kolom tabel).
  static const String kunciKeputusan = 'keputusan_swing';

  /// Nama tabel (cocok dengan skema hidup, 3 Des 2026).
  static const String tabel = 'swing_status';

  /// Kolom untuk `select(...)`, satu per satu (tanpa `select *`).
  static const String kolomSelect =
      'swing_id, ticker, tanggal_acuan, status, entry_tanggal, tp1_tanggal, '
      'tp2_tanggal, sl_tanggal, batal_tanggal, gap_tanggal, gap_keterangan, '
      'mendekati_level, bar_terakhir, catatan, dievaluasi_pada';

  /// Nilai `gap_keterangan`: dibuka di bawah SL.
  static const String gapBukaDiBawahSl = 'buka_di_bawah_sl';

  /// Nilai `gap_keterangan`: dibuka di atas TP1.
  static const String gapBukaDiAtasTp1 = 'buka_di_atas_tp1';

  /// Id analisa (`swing_analisa.id`).
  final String swingId;

  /// Kode saham.
  final String ticker;

  /// Tanggal penutupan acuan analisa.
  final DateTime tanggalAcuan;

  /// Status sentuhan.
  final StatusSentuh status;

  /// Tanggal zona entry tersentuh.
  final DateTime? entryTanggal;

  /// Tanggal TP1 tersentuh.
  final DateTime? tp1Tanggal;

  /// Tanggal TP2 tersentuh.
  final DateTime? tp2Tanggal;

  /// Tanggal SL tersentuh.
  final DateTime? slTanggal;

  /// Tanggal penutupan di bawah `level_batal` (bila batal karena itu; bila
  /// karena SL yang terisi [slTanggal]).
  final DateTime? batalTanggal;

  /// Tanggal harga membuka dengan gap melewati level.
  final DateTime? gapTanggal;

  /// `buka_di_bawah_sl` atau `buka_di_atas_tp1`; null bila tidak ada gap.
  final String? gapKeterangan;

  /// Apakah harga mendekati sebuah level; null bila tidak diketahui.
  final bool? mendekatiLevel;

  /// Tanggal bar harga terakhir yang ikut dievaluasi.
  final DateTime? barTerakhir;

  /// Catatan bebas dari fungsi evaluasi.
  final String? catatan;

  /// Waktu evaluasi terakhir (instan).
  final DateTime? dievaluasiPada;

  /// Keputusan sesudah TP2 atau SL; null bila tidak berlaku atau belum
  /// dihitung server.
  final KeputusanSwing? keputusan;

  /// Analisa sudah ditutup server sesudah TP2 atau SL: keluar dari "Perlu
  /// keputusan", tetap ada di riwayat dan jurnal.
  bool get selesai => keputusan?.selesai ?? false;

  /// Hari bursa sebuah analisa boleh tinggal di "Perlu keputusan" tanpa
  /// analisa baru (PUTUSAN Ikhsan 23 Des 2026: 3 hari berturut-turut lalu
  /// keluar, karena harganya sudah terlanjur naik tinggi atau masih turun).
  static const int batasHariKeputusan = 3;

  /// Tanggal bar yang membuat analisa ini perlu keputusan. Sentuhan atau label
  /// baru (mis. TP1 lalu SL) memulai hitungan dari awal. Null = tidak
  /// diketahui, jadi tidak pernah dianggap lewat batas.
  DateTime? get mulaiKeputusan {
    if (!status.menuntutKeputusan) return null;
    final label = keputusan?.tanggal;
    if (label != null) return label;
    // Sesudah TP1 evaluasi terus berjalan, jadi bar_terakhir ikut maju; status
    // lain berhenti di bar yang menentukannya.
    return status == StatusSentuh.tp1Tersentuh ? tp1Tanggal : barTerakhir;
  }

  /// Hari bursa yang sudah lewat sejak [mulaiKeputusan] sampai evaluasi
  /// terakhir di server (bukan jam perangkat); null bila tidak diketahui.
  int? get hariMenungguKeputusan {
    final mulai = mulaiKeputusan;
    final dinilai = dievaluasiPada;
    if (mulai == null || dinilai == null) return null;
    return selisihHariBursa(mulai, tanggalWib(dinilai));
  }

  /// Sudah [batasHariKeputusan] hari bursa tanpa analisa baru. Analisanya
  /// tidak dihapus: hanya keluar dari "Perlu keputusan".
  bool get lewatBatasKeputusan =>
      (hariMenungguKeputusan ?? 0) >= batasHariKeputusan;

  /// Tidak lagi di "Perlu keputusan": ditutup server atau lewat batas hari.
  bool get keluarAntrean => selesai || lewatBatasKeputusan;

  /// Masih menuntut keputusan: statusnya menuntut dan belum [keluarAntrean].
  bool get perluKeputusan => status.menuntutKeputusan && !keluarAntrean;
}
