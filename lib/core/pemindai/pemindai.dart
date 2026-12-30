/// Logika murni Pemindai dan Peta panas tab IHSG (N9). Tanpa Flutter.
///
/// Angka harian per saham berasal dari server (K3); app hanya menyaring,
/// mengurutkan, dan menampilkan.
library;

import '../../data/models/kondisi_jenuh_harian.dart';
import '../broker/kategori_broker.dart';
import '../broker/perhatian.dart';
import 'sinyal.dart';

/// Satu baris angka harian saham. Nilai null = tidak ada data (ditulis "-").
class BarisPemindai {
  /// Membuat baris.
  const BarisPemindai({
    required this.kode,
    this.tanggal,
    this.tutup,
    this.ubahPct,
    this.vsMa20Pct,
    this.vsMa50Pct,
    this.stochK,
    this.volumeRasio,
    this.adaB = false,
    this.adaWatchlist = false,
    this.kategori,
    this.sinyal,
    this.alasanServer,
    this.jenuh,
  });

  /// Kode saham.
  final String kode;

  /// Tanggal bursa angka baris ini (null = tidak diketahui, ditulis "-").
  /// Dipakai untuk menilai kesegaran daftar (basi bila tertinggal).
  final DateTime? tanggal;

  /// Harga tutup terakhir.
  final double? tutup;

  /// Ubah harian dalam persen.
  final double? ubahPct;

  /// Tutup terhadap MA20, persen.
  final double? vsMa20Pct;

  /// Tutup terhadap MA50, persen.
  final double? vsMa50Pct;

  /// Stoch RSI %K (0 sampai 100).
  final double? stochK;

  /// Volume hari terakhir dibagi rata-rata 20 hari.
  final double? volumeRasio;

  /// Ber-B (ikut koleksi broker).
  final bool adaB;

  /// WL13. Masuk Watchlist (saham pilihan sendiri).
  final bool adaWatchlist;

  /// Sinyal arah dari server (K3); null = belum ada (ditulis "-").
  final SinyalSaham? sinyal;

  /// Kategori BIG dan RITEL. Hanya bermakna bila [adaB]; saham lain "-".
  final KategoriBroker? kategori;

  /// Kategori yang boleh ditampilkan: hanya saham ber-B, dan hanya bila hari
  /// terisinya cukup ([KategoriBroker.cukup]); satu hari tidak boleh terbaca
  /// sebagai tren.
  KategoriBroker? get kategoriTampil =>
      adaB && (kategori?.cukup ?? false) ? kategori : null;

  /// Alasan Perhatian dari server (K3, kolom `perhatian_alasan`), sudah
  /// diurai. Null = tidak dari server (mode sample dan uji): [alasan] lalu
  /// dihitung dari angka baris. Kosong = server menyatakan tidak ada alasan
  /// atau tidak ada data.
  final List<AlasanPerhatian>? alasanServer;

  /// Alasan Perhatian (N1, ambang K11, PUTUSAN). Mode live memakai
  /// [alasanServer]; hitungan app hanya bila itu null.
  List<AlasanPerhatian> get alasan =>
      alasanServer ??
      alasanPerhatian(
        kategori: kategoriTampil,
        stochK: stochK,
        ubahPct: ubahPct,
      );

  /// Apakah masuk Perhatian.
  bool get perhatian => alasan.isNotEmpty;

  /// LS1. Salinan dengan harga dan Ubah lain. Alasan Perhatian dibekukan dari
  /// angka penutupan, jadi label tidak ikut berubah.
  BarisPemindai denganHarga(double? harga, double? ubah) => BarisPemindai(
    kode: kode,
    tanggal: tanggal,
    tutup: harga,
    ubahPct: ubah,
    vsMa20Pct: vsMa20Pct,
    vsMa50Pct: vsMa50Pct,
    stochK: stochK,
    volumeRasio: volumeRasio,
    adaB: adaB,
    adaWatchlist: adaWatchlist,
    kategori: kategori,
    sinyal: sinyal,
    alasanServer: alasan,
    jenuh: jenuh,
  );

  /// Kondisi jenuh bawah dari server, hanya bila tanggalnya sama dengan
  /// [tanggal] dan terhitung (JB17). Null = belum dihitung, ditulis "-";
  /// ada tetapi tanpa kondisi = tidak ada kondisi.
  final KondisiJenuhHarian? jenuh;
}

/// Filter Pemindai (chip).
enum FilterPemindai {
  /// Semua saham.
  semua('Semua'),

  /// WL13. Saham pilihan sendiri, tepat sesudah Semua.
  watchlist('Watchlist'),

  /// Ber-B (daftar Broker).
  b('Broker'),

  /// JB18. Dalam kondisi jenuh bawah (Pantau, Berbalik, atau Batal).
  jenuh('Jenuh bawah'),

  /// Masuk Perhatian.
  perhatian('Perhatian'),

  /// DD43. Sinyal terhitung berlabel NAIK.
  sinyalNaik('Naik'),

  /// DD43. Sinyal terhitung berlabel TURUN.
  sinyalTurun('Turun'),

  /// BIG akumulasi konsisten.
  bigAkum('Big akum.'),

  /// BIG distribusi konsisten.
  bigDist('Big dist.'),

  /// Ritel akumulasi konsisten.
  ritelAkum('Ritel akum.'),

  /// Ritel distribusi konsisten.
  ritelDist('Ritel dist.');

  const FilterPemindai(this.label);

  /// Label chip.
  final String label;

  /// Apakah [b] lolos filter ini.
  bool lolos(BarisPemindai b) {
    bool ada(JenisAlasan j, ArahKategori a) =>
        b.alasan.any((x) => x.jenis == j && x.arah == a);
    return switch (this) {
      FilterPemindai.semua => true,
      FilterPemindai.watchlist => b.adaWatchlist,
      FilterPemindai.b => b.adaB,
      FilterPemindai.jenuh => b.jenuh?.kondisi != null,
      FilterPemindai.perhatian => b.perhatian,
      FilterPemindai.sinyalNaik => _sinyal(b, LabelSinyal.naik),
      FilterPemindai.sinyalTurun => _sinyal(b, LabelSinyal.turun),
      FilterPemindai.bigAkum => ada(JenisAlasan.big, ArahKategori.akumulasi),
      FilterPemindai.bigDist => ada(JenisAlasan.big, ArahKategori.distribusi),
      FilterPemindai.ritelAkum => ada(
        JenisAlasan.ritel,
        ArahKategori.akumulasi,
      ),
      FilterPemindai.ritelDist => ada(
        JenisAlasan.ritel,
        ArahKategori.distribusi,
      ),
    };
  }
}

bool _sinyal(BarisPemindai b, LabelSinyal label) =>
    (b.sinyal?.terhitung ?? false) && b.sinyal!.label == label;

/// Kolom yang bisa diurutkan.
enum KolomPemindai {
  /// Kode.
  kode('Kode'),

  /// Ber-B.
  b('B'),

  /// Tutup.
  tutup('Tutup'),

  /// Ubah harian.
  ubah('Ubah'),

  /// Tutup vs MA20.
  vsMa20('vs MA20'),

  /// Tutup vs MA50.
  vsMa50('vs MA50'),

  /// Stoch RSI %K.
  stoch('Stoch RSI %K'),

  /// Volume terhadap rata-rata 20 hari.
  volume('Volume×'),

  /// Sinyal arah (urut menurut skor dibagi maks).
  sinyal('Sinyal');

  const KolomPemindai(this.label);

  /// Judul kolom.
  final String label;

  /// Arah awal saat kolom pertama kali diklik: Kode menaik, lainnya menurun.
  bool get naikAwal => this == KolomPemindai.kode;
}

/// Pilihan urutan.
class UrutanPemindai {
  /// Membuat urutan.
  const UrutanPemindai(this.kolom, {required this.naik});

  /// Bawaan: Ubah menurun.
  static const bawaan = UrutanPemindai(KolomPemindai.ubah, naik: false);

  /// Kolom.
  final KolomPemindai kolom;

  /// Menaik bila true.
  final bool naik;

  /// Urutan setelah judul [k] diklik: kolom sama membalik arah; kolom lain
  /// memakai arah awalnya.
  UrutanPemindai klik(KolomPemindai k) => k == kolom
      ? UrutanPemindai(k, naik: !naik)
      : UrutanPemindai(k, naik: k.naikAwal);
}

double? _nilai(BarisPemindai b, KolomPemindai k) => switch (k) {
  KolomPemindai.kode => null,
  KolomPemindai.b => b.adaB ? 1 : 0,
  KolomPemindai.tutup => b.tutup,
  KolomPemindai.ubah => b.ubahPct,
  KolomPemindai.vsMa20 => b.vsMa20Pct,
  KolomPemindai.vsMa50 => b.vsMa50Pct,
  KolomPemindai.stoch => b.stochK,
  KolomPemindai.volume => b.volumeRasio,
  KolomPemindai.sinyal => b.sinyal?.rasio,
};

/// Menyaring dengan [filter] dan [cari] (potongan kode, tanpa huruf besar
/// kecil), lalu mengurutkan menurut [urutan]. Nilai null SELALU di akhir, apa
/// pun arahnya. Urutan stabil: nilai sama diurutkan menurut kode menaik.
List<BarisPemindai> saringDanUrut(
  Iterable<BarisPemindai> semua, {
  FilterPemindai filter = FilterPemindai.semua,
  String cari = '',
  UrutanPemindai urutan = UrutanPemindai.bawaan,
}) {
  final q = cari.trim().toUpperCase();
  final hasil = [
    for (final b in semua)
      if (filter.lolos(b) && (q.isEmpty || b.kode.contains(q))) b,
  ];
  hasil.sort((a, b) {
    if (urutan.kolom == KolomPemindai.kode) {
      final c = a.kode.compareTo(b.kode);
      return urutan.naik ? c : -c;
    }
    final x = _nilai(a, urutan.kolom);
    final y = _nilai(b, urutan.kolom);
    if (x == null && y == null) return a.kode.compareTo(b.kode);
    if (x == null) return 1;
    if (y == null) return -1;
    final c = x.compareTo(y);
    if (c != 0) return urutan.naik ? c : -c;
    return a.kode.compareTo(b.kode);
  });
  return hasil;
}

/// Filter Peta panas (chip).
enum FilterPeta {
  /// Semua.
  semua('Semua'),

  /// Ber-B.
  b('B'),

  /// Ubah di atas nol (tampil 2 digit).
  naik('Naik'),

  /// Ubah di bawah nol.
  turun('Turun');

  const FilterPeta(this.label);

  /// Label chip.
  final String label;

  /// Apakah [b] lolos.
  bool lolos(BarisPemindai b) {
    final u = b.ubahPct == null
        ? null
        : double.parse(b.ubahPct!.toStringAsFixed(2));
    return switch (this) {
      FilterPeta.semua => true,
      FilterPeta.b => b.adaB,
      FilterPeta.naik => u != null && u > 0,
      FilterPeta.turun => u != null && u < 0,
    };
  }
}

/// Ubin Peta panas: disaring [filter] dan [cari], urut ubah harian menurun
/// (tanpa data di akhir, lalu menurut kode).
List<BarisPemindai> ubinPeta(
  Iterable<BarisPemindai> semua, {
  FilterPeta filter = FilterPeta.semua,
  String cari = '',
}) {
  final q = cari.trim().toUpperCase();
  return saringDanUrut([
    for (final b in semua)
      if (filter.lolos(b) && (q.isEmpty || b.kode.contains(q))) b,
  ], urutan: UrutanPemindai.bawaan);
}

/// Teks "n dari N".
String teksNdariN(int n, int total) => '$n dari $total';
