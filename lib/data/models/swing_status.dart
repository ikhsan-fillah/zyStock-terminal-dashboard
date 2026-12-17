/// Status sentuhan satu analisa swing.
///
/// Dibaca dari tabel `swing_status` (diisi fungsi evaluasi di repo ML,
/// `sql/012_swing_status_dan_arah.sql`, diterapkan 3 Des 2026). Aplikasi hanya
/// menampilkan; tidak ada perhitungan status dari harga di sini.
library;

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
  });

  /// Membaca baris `swing_status`. Wajib: `swing_id`, `ticker`,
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
    );
  }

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
}
