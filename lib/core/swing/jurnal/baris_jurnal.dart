/// Satu baris jurnal swing: analisa digabung status sentuhannya, ditambah
/// angka turunan (tanggal status, R, hari bursa). Murni Dart.
///
/// Tidak ada status yang dihitung dari harga di sini: status berasal dari
/// tabel `swing_status` apa adanya (`docs/swing/`).
library;

import '../../berita/hari_bursa.dart';
import '../hitung_rr.dart';
import '../istilah_swing.dart';
import '../status_sentuh.dart';

/// Batas hari bursa menunggu zona entry sebelum `kedaluwarsa`
/// (`p_batas_bar` pada fungsi evaluasi). Hanya berlaku SEBELUM entry.
const int batasHariMenungguEntry = 10;

/// Pengelompokan status untuk jurnal (tabel pemetaan di rangkuman; USULAN
/// D1 dan D2).
extension KelompokStatusJurnal on StatusSentuh {
  /// Masih berjalan: menunggu, entry, atau TP1 (belum final).
  bool get sedangBerjalan =>
      this == StatusSentuh.menungguEntry ||
      this == StatusSentuh.entryTersentuh ||
      this == StatusSentuh.tp1Tersentuh;

  /// Ikut penyebut win rate dan rata-rata R: TP1, TP2, SL.
  bool get masukWinRate =>
      this == StatusSentuh.tp1Tersentuh ||
      this == StatusSentuh.tp2Tersentuh ||
      this == StatusSentuh.slTersentuh;

  /// Dihitung menang. USULAN D2: TP1 menang sementara.
  bool get menang =>
      this == StatusSentuh.tp1Tersentuh || this == StatusSentuh.tp2Tersentuh;

  /// Pernah masuk zona entry (kolom "Entry"): entry, TP1, TP2, SL.
  bool get pernahEntry => this == StatusSentuh.entryTersentuh || masukWinRate;
}

/// Satu baris jurnal.
class BarisJurnal {
  const BarisJurnal._({
    required this.ticker,
    required this.tanggal,
    required this.id,
    required this.arah,
    required this.keyakinan,
    required this.zonaBawah,
    required this.zonaAtas,
    required this.sl,
    required this.tp1,
    required this.tp2,
    required this.levelBatal,
    required this.menggantikanId,
    required this.status,
    required this.entryTanggal,
    required this.tp1Tanggal,
    required this.tp2Tanggal,
    required this.slTanggal,
    required this.batalTanggal,
    required this.tanggalStatus,
    required this.r,
    required this.hari,
    required this.umur,
  });

  /// Menyusun baris dan menghitung angka turunannya terhadap [hariAcuan]
  /// (hari bursa terakhir). [status] null berarti analisa belum punya baris
  /// status ("Belum dievaluasi").
  factory BarisJurnal.susun({
    required String ticker,
    required DateTime tanggal,
    required DateTime hariAcuan,
    String? id,
    ArahSwing? arah,
    int? keyakinan,
    double? zonaBawah,
    double? zonaAtas,
    double? sl,
    double? tp1,
    double? tp2,
    double? levelBatal,
    String? menggantikanId,
    StatusSentuh? status,
    DateTime? entryTanggal,
    DateTime? tp1Tanggal,
    DateTime? tp2Tanggal,
    DateTime? slTanggal,
    DateTime? batalTanggal,
    DateTime? barTerakhir,
  }) {
    final tanggalStatus = switch (status) {
      StatusSentuh.entryTersentuh => entryTanggal,
      StatusSentuh.tp1Tersentuh => tp1Tanggal,
      StatusSentuh.tp2Tersentuh => tp2Tanggal,
      StatusSentuh.slTersentuh => slTanggal,
      StatusSentuh.terlewat => tp1Tanggal ?? tp2Tanggal,
      StatusSentuh.batalSebelumEntry => slTanggal ?? batalTanggal,
      // Fungsi evaluasi berhenti di bar yang membuat status final, jadi
      // `bar_terakhir` adalah tanggal status untuk dua ini.
      StatusSentuh.ambigu || StatusSentuh.kedaluwarsa => barTerakhir,
      StatusSentuh.menungguEntry || StatusSentuh.tidakDikenal || null => null,
    };

    // Kolom "Hari": sampai hari acuan bila masih berjalan, sampai tanggal
    // status bila sudah selesai. Belum dievaluasi atau tidak dikenal: kosong.
    final int? hari;
    if (status == null || status == StatusSentuh.tidakDikenal) {
      hari = null;
    } else if (status.sedangBerjalan) {
      hari = selisihHariBursa(tanggal, hariAcuan);
    } else {
      hari = tanggalStatus == null
          ? null
          : selisihHariBursa(tanggal, tanggalStatus);
    }

    return BarisJurnal._(
      ticker: ticker,
      tanggal: tanggal,
      id: id,
      arah: arah,
      keyakinan: keyakinan,
      zonaBawah: zonaBawah,
      zonaAtas: zonaAtas,
      sl: sl,
      tp1: tp1,
      tp2: tp2,
      levelBatal: levelBatal,
      menggantikanId: menggantikanId,
      status: status,
      entryTanggal: entryTanggal,
      tp1Tanggal: tp1Tanggal,
      tp2Tanggal: tp2Tanggal,
      slTanggal: slTanggal,
      batalTanggal: batalTanggal,
      tanggalStatus: tanggalStatus,
      r: _hitungR(status, zonaBawah, zonaAtas, sl, tp1, tp2),
      hari: hari,
      umur: selisihHariBursa(tanggal, hariAcuan),
    );
  }

  /// USULAN D3: entry di tengah zona; SL = −1R; TP = jarak ke target dibagi
  /// jarak ke SL (`hitungRR`). Bila satu level saja kosong, atau SL tidak di
  /// bawah entry, R tidak diketahui (sama dengan aturan halaman Analisa:
  /// level tidak dilengkapi aplikasi).
  static double? _hitungR(
    StatusSentuh? status,
    double? zonaBawah,
    double? zonaAtas,
    double? sl,
    double? tp1,
    double? tp2,
  ) {
    if (status == null || !status.masukWinRate) return null;
    if (zonaBawah == null ||
        zonaAtas == null ||
        sl == null ||
        tp1 == null ||
        tp2 == null) {
      return null;
    }
    final rr = hitungRR(
      zonaBawah: zonaBawah,
      zonaAtas: zonaAtas,
      sl: sl,
      tp1: tp1,
      tp2: tp2,
    );
    if (rr is! RRValid) return null;
    return switch (status) {
      StatusSentuh.slTersentuh => -1,
      StatusSentuh.tp1Tersentuh => rr.rr1,
      _ => rr.rr2,
    };
  }

  /// Kode saham.
  final String ticker;

  /// Tanggal analisa.
  final DateTime tanggal;

  /// Id baris `swing_analisa`.
  final String? id;

  /// Arah; null = tidak tercatat.
  final ArahSwing? arah;

  /// Keyakinan 1 sampai 5; null = tidak tercatat.
  final int? keyakinan;

  /// Batas bawah zona entry.
  final double? zonaBawah;

  /// Batas atas zona entry.
  final double? zonaAtas;

  /// Stop loss.
  final double? sl;

  /// Target 1.
  final double? tp1;

  /// Target 2.
  final double? tp2;

  /// Level batal sebelum entry.
  final double? levelBatal;

  /// Id analisa lama yang digantikan baris ini. Hanya keterangan: analisa
  /// yang sudah diganti tetap dihitung dengan status finalnya.
  final String? menggantikanId;

  /// Status sentuhan; null = belum dievaluasi.
  final StatusSentuh? status;

  /// Tanggal zona entry tersentuh.
  final DateTime? entryTanggal;

  /// Tanggal TP1 tersentuh (tetap ada walau status akhirnya SL).
  final DateTime? tp1Tanggal;

  /// Tanggal TP2 tersentuh.
  final DateTime? tp2Tanggal;

  /// Tanggal SL tersentuh.
  final DateTime? slTanggal;

  /// Tanggal batal karena `level_batal`.
  final DateTime? batalTanggal;

  /// Tanggal status menurut tabel pemetaan; null bila tidak ada.
  final DateTime? tanggalStatus;

  /// R-multiple; null bila status tidak ikut atau level tidak lengkap.
  final double? r;

  /// Kolom "Hari"; null bila tidak diketahui.
  final int? hari;

  /// Hari bursa dari tanggal analisa sampai hari acuan (filter "Umur").
  final int umur;
}
