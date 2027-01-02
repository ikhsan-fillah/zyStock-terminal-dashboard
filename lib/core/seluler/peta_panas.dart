/// Model Peta panas (UX2): satu kotak per saham, dihitung dari snapshot Orbit
/// (`v_orbit_harian`, K3: angka harian dihitung server, app hanya membaca).
/// Murni Dart.
library;

import '../format/perubahan.dart';
import '../orbit/orbit_model.dart';

/// Banyak kotak di tiap widget "Naik terbesar" dan "Turun terbesar" (USULAN:
/// 8, rangkuman 11 Des).
const int jumlahKotakTerbesar = 8;

/// Satu kotak.
class KotakPeta {
  /// Membuat kotak. [persen] null = tidak ada data hari terbaru ("-").
  const KotakPeta({
    required this.kode,
    required this.persen,
    this.watchlistSaya = false,
    this.adaB = false,
    this.belumTerambil = false,
    this.janggal = false,
  });

  /// Kode saham.
  final String kode;

  /// Ubah harian, persen (dari server). Null = tidak ada data.
  final double? persen;

  /// Termasuk Watchlist saya (bingkai lavender).
  final bool watchlistSaya;

  /// Saham B (daftar Broker).
  final bool adaB;

  /// MP4. Harganya dari putaran sebelumnya.
  final bool belumTerambil;

  /// MU6. Harga janggal: [persen] null dan tidak ikut dihitung.
  final bool janggal;

  /// Persen dibulatkan seperti yang ditulis di kotak; null bila tidak ada.
  double? get persenTampil => bulatkanUntukTampil(persen, 2);

  /// Naik menurut angka yang tampil.
  bool get naik => (persenTampil ?? 0) > 0;

  /// Turun menurut angka yang tampil.
  bool get turun => (persenTampil ?? 0) < 0;

  /// Datar: ada data dan nol.
  bool get datar => persenTampil != null && persenTampil == 0;
}

/// Jumlah per arah. [tanpaData] tidak dihitung naik, datar, maupun turun.
typedef RingkasanPeta = ({int naik, int datar, int turun, int tanpaData});

/// Menyusun kotak dari [data]. [watchlistSaya] adalah kode Watchlist saya.
/// Urutan mengikuti [OrbitSnapshot.saham] (urut kode).
List<KotakPeta> susunKotak(OrbitSnapshot data, Set<String> watchlistSaya) => [
  for (final s in data.saham)
    KotakPeta(
      kode: s.kode,
      persen: s.pada(0)?.ubahPct,
      watchlistSaya: watchlistSaya.contains(s.kode),
      adaB: s.adaB,
    ),
];

/// Menghitung naik, datar, turun, dan yang tanpa data.
RingkasanPeta ringkasPeta(List<KotakPeta> kotak) {
  var naik = 0, datar = 0, turun = 0, tanpa = 0;
  for (final k in kotak) {
    if (k.persen == null) {
      tanpa++;
    } else if (k.naik) {
      naik++;
    } else if (k.turun) {
      turun++;
    } else {
      datar++;
    }
  }
  return (naik: naik, datar: datar, turun: turun, tanpaData: tanpa);
}

int _banding(KotakPeta a, KotakPeta b, {required bool menurun}) {
  final pa = a.persen, pb = b.persen;
  // Tanpa data selalu di ujung, apa pun arah urutnya.
  if (pa == null || pb == null) {
    return pa == pb ? a.kode.compareTo(b.kode) : (pa == null ? 1 : -1);
  }
  final c = menurun ? pb.compareTo(pa) : pa.compareTo(pb);
  return c != 0 ? c : a.kode.compareTo(b.kode);
}

/// [n] kotak yang naik paling besar (hanya yang benar-benar naik).
List<KotakPeta> naikTerbesar(
  List<KotakPeta> kotak, [
  int n = jumlahKotakTerbesar,
]) => ([
  for (final k in kotak)
    if (k.naik) k,
]..sort((a, b) => _banding(a, b, menurun: true))).take(n).toList();

/// [n] kotak yang turun paling besar (hanya yang benar-benar turun).
List<KotakPeta> turunTerbesar(
  List<KotakPeta> kotak, [
  int n = jumlahKotakTerbesar,
]) => ([
  for (final k in kotak)
    if (k.turun) k,
]..sort((a, b) => _banding(a, b, menurun: false))).take(n).toList();

/// Chip filter layar lengkap.
enum FilterPeta {
  /// Semua saham di snapshot.
  semua('Semua', true),

  /// Watchlist saya (saham berbintang, WL15).
  watchlist('Watchlist saya', true),

  /// Saham B.
  sahamB('Saham B', true),

  /// Per sektor: nonaktif sampai tabel sektor terisi.
  sektor('Sektor', false);

  const FilterPeta(this.label, this.aktif);

  /// Tulisan chip.
  final String label;

  /// Apakah bisa dipilih.
  final bool aktif;
}

/// Urutan layar lengkap.
enum UrutPeta {
  /// Naik terbesar dulu.
  naikKeTurun('Naik ke turun'),

  /// Turun terbesar dulu.
  turunKeNaik('Turun ke naik'),

  /// Abjad kode.
  kode('Kode');

  const UrutPeta(this.label);

  /// Tulisan pilihan.
  final String label;
}

/// Menerapkan [filter], pencarian kode [cari] (awalan, tanpa beda huruf), lalu
/// [urut]. Filter sektor belum punya data: tidak menyaring apa pun.
List<KotakPeta> saringPeta(
  List<KotakPeta> kotak, {
  FilterPeta filter = FilterPeta.semua,
  String cari = '',
  UrutPeta urut = UrutPeta.naikKeTurun,
}) {
  final kunci = cari.trim().toUpperCase();
  final hasil = [
    for (final k in kotak)
      if (switch (filter) {
            FilterPeta.semua || FilterPeta.sektor => true,
            FilterPeta.watchlist => k.watchlistSaya,
            FilterPeta.sahamB => k.adaB,
          } &&
          k.kode.startsWith(kunci))
        k,
  ];
  switch (urut) {
    case UrutPeta.naikKeTurun:
      hasil.sort((a, b) => _banding(a, b, menurun: true));
    case UrutPeta.turunKeNaik:
      hasil.sort((a, b) => _banding(a, b, menurun: false));
    case UrutPeta.kode:
      hasil.sort((a, b) => a.kode.compareTo(b.kode));
  }
  return hasil;
}
