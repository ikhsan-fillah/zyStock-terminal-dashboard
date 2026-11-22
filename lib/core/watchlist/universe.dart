/// Aturan isi dan urutan watchlist Detail (N4, revisi 4c). Murni Dart.
library;

import 'riwayat.dart';

/// Jumlah bar minimum agar saham masuk universe "riwayat 5 tahun".
///
/// USULAN (K5 menetapkan kriteria "5 tahun", angka persisnya belum dikunci):
/// 5 tahun bursa kira-kira 1.240 bar; 1.000 memberi ruang untuk saham yang
/// baru tercatat dan hari yang bolong.
const int minimumBarUniverse = 1000;

/// Satu baris watchlist Detail.
class BarisUniverse {
  /// Membuat baris.
  const BarisUniverse({
    required this.kode,
    this.nBars,
    this.diWatchlist = false,
    this.brokerCollect,
  });

  /// Kode saham, mis. `BBCA`.
  final String kode;

  /// Jumlah bar harga (`v_price_freshness.n_bars`); null = tidak diketahui.
  final int? nBars;

  /// Apakah ada baris aktif di tabel `watchlist`.
  final bool diWatchlist;

  /// Penanda B (`watchlist.broker_collect`); null = tidak ada baris atau kolom
  /// tidak terbaca. Hanya `true` yang dihitung sebagai B.
  final bool? brokerCollect;

  /// Apakah ber-B.
  bool get adaB => brokerCollect == true;

  /// Status riwayat dari [nBars] (null bila belum diketahui).
  StatusRiwayat? get status => statusRiwayat(nBars: nBars);

  /// Apakah masih backfill (riwayat kurang dari [minimumBarRiwayat]).
  bool get backfill => status == StatusRiwayat.backfill;

  /// Tombol hapus (×) hanya untuk saham yang masih backfill DAN punya baris
  /// watchlist untuk dinonaktifkan. Saham yang sudah punya data tidak bisa
  /// dihapus (PUTUSAN 22 Nov, revisi 4c).
  bool get bolehDihapus => diWatchlist && backfill;
}

/// Menyusun daftar: gabungan [universe] (kode dan jumlah bar, sudah disaring
/// ke saham dengan riwayat cukup oleh pemanggil lewat [dalamUniverse]) dan
/// [watchlist] (kode aktif dan penanda B).
///
/// Saham di watchlist selalu tampil, termasuk yang masih backfill, supaya bisa
/// dibatalkan. Urutan: ber-B dulu, lalu abjad.
List<BarisUniverse> susunUniverse({
  required Iterable<({String kode, int? nBars})> universe,
  required Iterable<({String kode, bool? brokerCollect})> watchlist,
}) {
  final peta = <String, BarisUniverse>{};
  for (final u in universe) {
    if (!dalamUniverse(u.nBars)) continue;
    peta[u.kode] = BarisUniverse(kode: u.kode, nBars: u.nBars);
  }
  final jumlahBar = {for (final u in universe) u.kode: u.nBars};
  for (final w in watchlist) {
    peta[w.kode] = BarisUniverse(
      kode: w.kode,
      nBars: jumlahBar[w.kode] ?? peta[w.kode]?.nBars,
      diWatchlist: true,
      brokerCollect: w.brokerCollect,
    );
  }
  final hasil = peta.values.toList()
    ..sort((a, b) {
      if (a.adaB != b.adaB) return a.adaB ? -1 : 1;
      return a.kode.compareTo(b.kode);
    });
  return hasil;
}

/// Apakah [nBars] cukup untuk universe (riwayat sekitar 5 tahun).
bool dalamUniverse(int? nBars) => nBars != null && nBars >= minimumBarUniverse;

/// Filter chip daftar.
enum FilterUniverse {
  /// Semua baris.
  semua,

  /// Hanya yang ber-B.
  b,
}

/// Menerapkan [filter] pada [daftar].
List<BarisUniverse> saringUniverse(
  List<BarisUniverse> daftar,
  FilterUniverse filter,
) => switch (filter) {
  FilterUniverse.semua => daftar,
  FilterUniverse.b => [
    for (final e in daftar)
      if (e.adaB) e,
  ],
};

/// Jumlah saham ber-B.
int jumlahB(List<BarisUniverse> daftar) => daftar.where((e) => e.adaB).length;

/// Apakah satu saham lagi boleh diberi B (batas [maksBrokerWatchlist]).
bool bolehTambahB(List<BarisUniverse> daftar) =>
    jumlahB(daftar) < maksBrokerWatchlist;

/// Label chip, mis. `Semua 12` dan `B 3`.
String labelChip(FilterUniverse filter, List<BarisUniverse> daftar) =>
    switch (filter) {
      FilterUniverse.semua => 'Semua ${daftar.length}',
      FilterUniverse.b => 'B ${jumlahB(daftar)}',
    };
