/// Aturan isi dan urutan watchlist Detail (N4, revisi 4c). Murni Dart.
library;

import 'riwayat.dart';

/// Jumlah bar minimum agar saham masuk daftar Detail.
///
/// PUTUSAN Ikhsan 23 Nov 2026 (revisi K5): 120 bar. Semula 1.000 bar (kriteria
/// "riwayat 5 tahun"), tetapi chart hanya menampilkan sampai 120 bar (zoom
/// maksimum 140), jadi riwayat 5 tahun tidak perlu untuk melihat saham.
/// Catatan: indikator di awal jendela 120 bar yang butuh pemanasan (MA50,
/// MACD, Stoch RSI) bisa kosong ("-") pada saham yang riwayatnya pas 120 bar.
/// Universe di server (`v_orbit_harian`, model ML) tidak berubah oleh ini.
const int minimumBarUniverse = 120;

/// Kode saham yang disembunyikan dari daftar Detail walau riwayatnya cukup.
///
/// PUTUSAN Ikhsan 23 Nov 2026: PTPP disembunyikan sampai datanya diperbarui
/// (Yahoo belum punya bar baru sejak 2 Okt 2026). Hanya mengubah tampilan;
/// data di Supabase tidak diubah. Hapus kode dari daftar ini untuk
/// menampilkannya lagi.
const Set<String> kodeDisembunyikanDetail = {'PTPP'};

/// Satu baris watchlist Detail.
class BarisUniverse {
  /// Membuat baris.
  const BarisUniverse({
    required this.kode,
    this.nBars,
    this.diWatchlist = false,
    this.brokerCollect,
    this.pilihan,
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

  /// WL1, WL2. `watchlist.pilihan`; null = tidak ada baris atau kolomnya belum
  /// ada di database.
  final bool? pilihan;

  /// WL1. Apakah masuk Watchlist (saham pilihan sendiri).
  bool get adaWatchlist => pilihan == true;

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
/// [watchlist] (kode aktif beserta kedua penandanya).
///
/// Saham di watchlist selalu tampil, termasuk yang masih backfill, supaya bisa
/// dibatalkan. WL10. Urutan abjad (USULAN; sebelumnya ber-B di atas).
List<BarisUniverse> susunUniverse({
  required Iterable<({String kode, int? nBars})> universe,
  required Iterable<({String kode, bool? brokerCollect, bool? pilihan})>
  watchlist,
}) {
  final peta = <String, BarisUniverse>{};
  for (final u in universe) {
    if (!dalamUniverse(u.nBars)) continue;
    if (kodeDisembunyikanDetail.contains(u.kode)) continue;
    peta[u.kode] = BarisUniverse(kode: u.kode, nBars: u.nBars);
  }
  final jumlahBar = {for (final u in universe) u.kode: u.nBars};
  for (final w in watchlist) {
    peta[w.kode] = BarisUniverse(
      kode: w.kode,
      nBars: jumlahBar[w.kode] ?? peta[w.kode]?.nBars,
      diWatchlist: true,
      brokerCollect: w.brokerCollect,
      pilihan: w.pilihan,
    );
  }
  return peta.values.toList()..sort((a, b) => a.kode.compareTo(b.kode));
}

/// Apakah [nBars] cukup untuk universe (riwayat sekitar 5 tahun).
bool dalamUniverse(int? nBars) => nBars != null && nBars >= minimumBarUniverse;

/// WL1, WL5. Filter chip daftar, dalam urutan chip.
enum FilterUniverse {
  /// Semua baris (Semua saham).
  semua,

  /// Hanya yang dipilih (Watchlist).
  watchlist,

  /// Hanya yang ber-B (Broker).
  b,
}

/// Menerapkan [filter] pada [daftar].
List<BarisUniverse> saringUniverse(
  List<BarisUniverse> daftar,
  FilterUniverse filter,
) => switch (filter) {
  FilterUniverse.semua => daftar,
  FilterUniverse.watchlist => [
    for (final e in daftar)
      if (e.adaWatchlist) e,
  ],
  FilterUniverse.b => [
    for (final e in daftar)
      if (e.adaB) e,
  ],
};

/// Jumlah saham ber-B.
int jumlahB(List<BarisUniverse> daftar) => daftar.where((e) => e.adaB).length;

/// Jumlah saham di Watchlist.
int jumlahWatchlist(List<BarisUniverse> daftar) =>
    daftar.where((e) => e.adaWatchlist).length;

/// WL2. False hanya bila ada baris watchlist tetapi tidak satu pun membawa nilai
/// `pilihan`: kolomnya belum ada di database.
bool kolomPilihanAda(List<BarisUniverse> daftar) =>
    !daftar.any((e) => e.diWatchlist) ||
    daftar.any((e) => e.diWatchlist && e.pilihan != null);

/// Apakah satu saham lagi boleh diberi B (batas [maksBrokerWatchlist]).
bool bolehTambahB(List<BarisUniverse> daftar) =>
    jumlahB(daftar) < maksBrokerWatchlist;

/// WL5. Label chip, mis. `Semua 154`, `Watchlist 39`, dan `Broker 7/10`.
/// WL2: `Watchlist -` bila kolom `pilihan` belum ada.
String labelChip(FilterUniverse filter, List<BarisUniverse> daftar) =>
    switch (filter) {
      FilterUniverse.semua => 'Semua ${daftar.length}',
      FilterUniverse.watchlist =>
        'Watchlist ${kolomPilihanAda(daftar) ? jumlahWatchlist(daftar) : '-'}',
      FilterUniverse.b => 'Broker ${jumlahB(daftar)}/$maksBrokerWatchlist',
    };
