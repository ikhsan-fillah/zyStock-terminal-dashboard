/// Model empat tabel `fundamental_*` (D5). Nama kolom dari Lampiran A panduan
/// Fase 2 dan `docs/kontrak-data.md` bagian 10: USULAN, BELUM DICEK KE
/// DATABASE.
///
/// Semua kolom selain kunci nullable; null = tidak ada data, bukan 0. Persen
/// berupa pecahan 0-1. Angka boleh datang sebagai angka atau teks.
library;

import '../../core/fundamental/fundamental_calc.dart';
import '../../core/fundamental/fundamental_sumber.dart';
import 'freshness_row.dart';
import 'json_helper.dart';
import 'price_bar.dart';

/// Satu baris `fundamental_snapshot` (Keystats). Kolom Yahoo (`per_ttm`, `pbv`,
/// `market_cap`, `dividen_yield`, `harga_source`, `harga_captured_at`) sengaja
/// tidak dibaca.
class FundamentalSnapshot {
  /// Membuat snapshot.
  const FundamentalSnapshot({
    required this.ticker,
    required this.periodeKode,
    this.periodeLabel,
    this.epsTtm,
    this.nilaiBukuPerSaham,
    this.dividenTtm,
    this.sahamBeredar,
    this.roeTtm,
    this.freeFloat,
    this.der,
    this.dividenExDate,
    this.kualitas,
    this.source,
    this.capturedAt,
  });

  /// Membaca baris database.
  factory FundamentalSnapshot.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return FundamentalSnapshot(
      ticker: p.teks('ticker'),
      periodeKode: p.teks('periode_kode'),
      periodeLabel: p.teksOpsional('periode_label'),
      epsTtm: p.desimalOpsional('eps_ttm'),
      nilaiBukuPerSaham: p.desimalOpsional('nilai_buku_per_saham'),
      dividenTtm: p.desimalOpsional('dividen_ttm'),
      sahamBeredar: p.desimalOpsional('saham_beredar'),
      roeTtm: p.desimalOpsional('roe_ttm'),
      freeFloat: p.desimalOpsional('free_float'),
      der: p.desimalOpsional('der'),
      dividenExDate: p.tanggalOpsional('dividen_ex_date'),
      kualitas: p.teksOpsional('kualitas'),
      source: p.teksOpsional('source'),
      capturedAt: p.waktuOpsional('captured_at'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'fundamental_snapshot';

  /// Kolom untuk `select(...)`.
  static const String kolomSelect =
      'ticker, periode_kode, periode_label, eps_ttm, nilai_buku_per_saham, '
      'dividen_ttm, saham_beredar, roe_ttm, free_float, der, dividen_ex_date, '
      'kualitas, source, captured_at';

  /// Kode saham.
  final String ticker;

  /// Periode, mis. `2026-Q3`.
  final String periodeKode;

  /// Label periode dari sumber.
  final String? periodeLabel;

  /// EPS 12 bulan.
  final double? epsTtm;

  /// Nilai buku per saham.
  final double? nilaiBukuPerSaham;

  /// Dividen 12 bulan per saham.
  final double? dividenTtm;

  /// Saham beredar (lembar).
  final double? sahamBeredar;

  /// ROE 12 bulan (pecahan).
  final double? roeTtm;

  /// Free float (pecahan).
  final double? freeFloat;

  /// Debt to equity.
  final double? der;

  /// Tanggal ex dividen.
  final DateTime? dividenExDate;

  /// `lengkap` atau `sebagian`.
  final String? kualitas;

  /// Asal data; null = baris tanpa sumber, diabaikan.
  final String? source;

  /// Waktu pengambilan.
  final DateTime? capturedAt;

  /// Angka berasal dari Yahoo (perkiraan).
  bool get perkiraan => sumberPerkiraan(source);
}

/// Satu baris `fundamental_kuartal`. Angka terminal sudah dibulatkan.
class KuartalLaba {
  /// Membuat kuartal.
  const KuartalLaba({
    required this.periodeKode,
    this.labaBersih,
    this.pendapatan,
    this.kualitas,
    this.capturedAt,
    this.source,
  });

  /// Membaca baris database.
  factory KuartalLaba.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return KuartalLaba(
      periodeKode: p.teks('periode_kode'),
      labaBersih: p.desimalOpsional('laba_bersih'),
      pendapatan: p.desimalOpsional('pendapatan'),
      kualitas: p.teksOpsional('kualitas'),
      capturedAt: p.waktuOpsional('captured_at'),
      source: p.teksOpsional('source'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'fundamental_kuartal';

  /// Kolom untuk `select(...)`.
  static const String kolomSelect =
      'ticker, periode_kode, laba_bersih, pendapatan, kualitas, source, '
      'captured_at';

  /// Periode, mis. `2026-Q3`.
  final String periodeKode;

  /// Asal data.
  final String? source;

  /// Laba bersih (rupiah).
  final double? labaBersih;

  /// Pendapatan (rupiah).
  final double? pendapatan;

  /// Waktu pengambilan.
  final DateTime? capturedAt;

  /// `lengkap` atau `sebagian`.
  final String? kualitas;

  /// Angka berasal dari Yahoo (perkiraan).
  bool get perkiraan => sumberPerkiraan(source);

  /// Margin laba bersih (pecahan), hasil hitungan app.
  double? get margin => hitungMargin(labaBersih, pendapatan);
}

/// Satu baris `fundamental_kepemilikan` (Profile).
class Kepemilikan {
  /// Membuat kepemilikan.
  const Kepemilikan({
    required this.ticker,
    required this.periodeBulan,
    this.persenPublik,
    this.jumlahPemegang,
    this.jumlahPemegangPerubahan,
    this.tanggalUpdate,
    this.kualitas,
    this.source,
    this.capturedAt,
  });

  /// Membaca baris database.
  factory Kepemilikan.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return Kepemilikan(
      ticker: p.teks('ticker'),
      periodeBulan: p.tanggal('periode_bulan'),
      persenPublik: p.desimalOpsional('persen_publik'),
      jumlahPemegang: p.bulatOpsional('jumlah_pemegang'),
      jumlahPemegangPerubahan: p.bulatOpsional('jumlah_pemegang_perubahan'),
      tanggalUpdate: p.tanggalOpsional('tanggal_update'),
      kualitas: p.teksOpsional('kualitas'),
      source: p.teksOpsional('source'),
      capturedAt: p.waktuOpsional('captured_at'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'fundamental_kepemilikan';

  /// Kolom untuk `select(...)`.
  static const String kolomSelect =
      'ticker, periode_bulan, persen_publik, jumlah_pemegang, '
      'jumlah_pemegang_perubahan, tanggal_update, kualitas, source, '
      'captured_at';

  /// Kode saham.
  final String ticker;

  /// Bulan data (tanggal 1).
  final DateTime periodeBulan;

  /// Persentase publik (pecahan).
  final double? persenPublik;

  /// Jumlah pemegang saham.
  final int? jumlahPemegang;

  /// Perubahan jumlah pemegang (orang).
  final int? jumlahPemegangPerubahan;

  /// Tanggal pembaruan di sumber.
  final DateTime? tanggalUpdate;

  /// `lengkap` atau `sebagian`.
  final String? kualitas;

  /// Asal data.
  final String? source;

  /// Waktu pengambilan.
  final DateTime? capturedAt;
}

/// Satu baris `fundamental_pemegang`.
class Pemegang {
  /// Membuat pemegang.
  const Pemegang({
    required this.nama,
    this.persen,
    this.jumlahSaham,
    this.perubahanMom,
    this.kualitas,
  });

  /// Membaca baris database.
  factory Pemegang.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return Pemegang(
      nama: p.teks('nama_pemegang'),
      persen: p.desimalOpsional('persen'),
      jumlahSaham: p.bulatOpsional('jumlah_saham'),
      perubahanMom: p.desimalOpsional('perubahan_mom'),
      kualitas: p.teksOpsional('kualitas'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'fundamental_pemegang';

  /// Kolom untuk `select(...)`.
  static const String kolomSelect =
      'ticker, periode_bulan, nama_pemegang, persen, jumlah_saham, '
      'perubahan_mom, kualitas, source, captured_at';

  /// Nama pemegang apa adanya dari sumber.
  final String nama;

  /// Kepemilikan (pecahan).
  final double? persen;

  /// Jumlah saham (lembar).
  final int? jumlahSaham;

  /// Perubahan bulanan. Satuan BELUM DIPASTIKAN (P3).
  final double? perubahanMom;

  /// `lengkap` atau `sebagian`.
  final String? kualitas;
}

/// Semua data fundamental satu saham.
class DataFundamental {
  /// Membuat data.
  const DataFundamental({
    this.snapshot,
    this.kuartal = const [],
    this.kepemilikan,
    this.pemegang = const [],
  });

  /// Tidak ada baris apa pun.
  static const DataFundamental kosong = DataFundamental();

  /// Keystats terbaru, null bila tidak ada.
  final FundamentalSnapshot? snapshot;

  /// Paling banyak 8 kuartal terbaru, urut NAIK. Kuartal tanpa baris tidak
  /// diisi.
  final List<KuartalLaba> kuartal;

  /// Profile bulan terbaru, null bila tidak ada.
  final Kepemilikan? kepemilikan;

  /// Pemegang pada bulan itu, urut persen menurun.
  final List<Pemegang> pemegang;
}

/// Harga acuan untuk rasio: penutupan terbaru `price_history`.
class HargaAcuan {
  /// Membuat harga acuan.
  const HargaAcuan({
    required this.close,
    required this.tanggal,
    this.basi = false,
    this.waktuSiang,
    this.penutupan,
    this.catatan,
  });

  /// Dari bar harga (terlama dulu) dan baris kesegaran. Null bila tidak ada bar
  /// atau penutupan terbaru kosong. [basi] bila `status = 'basi'`: nilai turunan
  /// diberi tag "harga basi", tidak disembunyikan.
  static HargaAcuan? dari(List<PriceBar> bar, FreshnessRow? kesegaran) {
    if (bar.isEmpty) return null;
    final close = bar.last.close;
    if (close == null) return null;
    return HargaAcuan(
      close: close,
      tanggal: bar.last.tradeDate,
      basi: kesegaran?.status == 'basi',
    );
  }

  /// FS1. Harga yang dipakai rasio: penutupan, atau harga siang bila
  /// [waktuSiang] terisi.
  final double close;

  /// Waktu harga siang; null = [close] adalah penutupan.
  final DateTime? waktuSiang;

  /// FS3. Penutupan [tanggal], hanya diisi bersama [waktuSiang].
  final double? penutupan;

  /// FS4. Mengapa harga siang tidak dipakai.
  final String? catatan;

  /// Tanggal bursa.
  final DateTime tanggal;

  /// Harga sudah basi menurut `v_price_freshness`.
  final bool basi;
}
