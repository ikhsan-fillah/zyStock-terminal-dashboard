/// Logika murni Peta panas di tab IHSG HP (permintaan Ikhsan, REV12). Tanpa
/// Flutter. Angka harian per saham dari server (K3); di sini hanya menyaring,
/// menghitung ringkasan, dan mengurutkan.
///
/// Ubin diurut menurut ubah harian. Nilai null (tidak ada data, aturan d)
/// selalu di akhir, apa pun urutannya.
library;

/// Ubah dibulatkan dua desimal seperti yang ditampilkan.
double? bulatUbahPeta(double? ubah) =>
    ubah == null ? null : double.parse(ubah.toStringAsFixed(2));

/// Satu ubin peta.
class BarisPetaSeluler {
  /// Membuat ubin.
  const BarisPetaSeluler({
    required this.kode,
    this.tanggal,
    this.tutup,
    this.ubahPct,
    this.adaB = false,
    this.diWatchlist = false,
  });

  /// Kode saham.
  final String kode;

  /// Tanggal bursa angka ini (null = tidak diketahui).
  final DateTime? tanggal;

  /// Harga tutup terakhir (null = tidak ada data, ditulis "-").
  final double? tutup;

  /// Ubah harian dalam persen (null = tidak ada data).
  final double? ubahPct;

  /// Ber-B: aktif di watchlist dan `broker_collect == true`.
  final bool adaB;

  /// Ada di watchlist aktif (dibingkai di peta).
  final bool diWatchlist;

  /// Ubah yang dibulatkan seperti ditampilkan.
  double? get ubahTampil => bulatUbahPeta(ubahPct);
}

/// Filter chip peta.
enum FilterPetaSeluler {
  /// Semua saham.
  semua('Semua'),

  /// Saham di watchlist aktif.
  watchlist('Watchlist saya'),

  /// Saham ber-B.
  sahamB('Saham B');

  const FilterPetaSeluler(this.label);

  /// Label chip.
  final String label;

  /// Apakah [b] lolos filter ini.
  bool lolos(BarisPetaSeluler b) => switch (this) {
    FilterPetaSeluler.semua => true,
    FilterPetaSeluler.watchlist => b.diWatchlist,
    FilterPetaSeluler.sahamB => b.adaB,
  };
}

/// Pilihan urutan peta.
enum UrutPetaSeluler {
  /// Ubah tertinggi di depan (bawaan).
  ubahTertinggi('Naik ke turun'),

  /// Ubah terendah di depan.
  ubahTerendah('Turun ke naik'),

  /// Kode A sampai Z.
  kode('Kode');

  const UrutPetaSeluler(this.label);

  /// Label chip.
  final String label;
}

/// Menyaring dengan [filter] dan [cari] (potongan kode, tanpa huruf besar
/// kecil), lalu mengurutkan menurut [urut]. Urutan stabil: nilai sama
/// diurutkan menurut kode menaik.
List<BarisPetaSeluler> ubinPetaSeluler(
  Iterable<BarisPetaSeluler> semua, {
  FilterPetaSeluler filter = FilterPetaSeluler.semua,
  String cari = '',
  UrutPetaSeluler urut = UrutPetaSeluler.ubahTertinggi,
}) {
  final q = cari.trim().toUpperCase();
  final hasil = [
    for (final b in semua)
      if (filter.lolos(b) && (q.isEmpty || b.kode.contains(q))) b,
  ];
  hasil.sort((a, b) {
    if (urut == UrutPetaSeluler.kode) return a.kode.compareTo(b.kode);
    final x = a.ubahTampil;
    final y = b.ubahTampil;
    if (x == null && y == null) return a.kode.compareTo(b.kode);
    if (x == null) return 1;
    if (y == null) return -1;
    final c = urut == UrutPetaSeluler.ubahTertinggi
        ? y.compareTo(x)
        : x.compareTo(y);
    return c != 0 ? c : a.kode.compareTo(b.kode);
  });
  return hasil;
}

/// Hitungan naik, datar, dan turun untuk bilah ringkasan. Ubah yang tidak
/// ada dihitung terpisah ([tanpaData]), bukan sebagai datar (aturan d).
class RingkasanPeta {
  /// Membuat ringkasan.
  const RingkasanPeta({
    required this.naik,
    required this.datar,
    required this.turun,
    required this.tanpaData,
  });

  /// Jumlah ubah di atas nol.
  final int naik;

  /// Jumlah ubah tepat nol.
  final int datar;

  /// Jumlah ubah di bawah nol.
  final int turun;

  /// Jumlah saham tanpa angka ubah.
  final int tanpaData;

  /// Semua saham.
  int get total => naik + datar + turun + tanpaData;
}

/// Ringkasan naik, datar, turun, dan tanpa data dari [semua].
RingkasanPeta ringkasanPeta(Iterable<BarisPetaSeluler> semua) {
  var naik = 0;
  var datar = 0;
  var turun = 0;
  var tanpa = 0;
  for (final b in semua) {
    final u = b.ubahTampil;
    if (u == null) {
      tanpa++;
    } else if (u > 0) {
      naik++;
    } else if (u < 0) {
      turun++;
    } else {
      datar++;
    }
  }
  return RingkasanPeta(
    naik: naik,
    datar: datar,
    turun: turun,
    tanpaData: tanpa,
  );
}

/// [n] saham dengan ubah tertinggi yang di atas nol, dari besar ke kecil.
List<BarisPetaSeluler> teratasNaik(
  Iterable<BarisPetaSeluler> semua, {
  int n = 8,
}) {
  final daftar = [
    for (final b in semua)
      if ((b.ubahTampil ?? 0) > 0) b,
  ]..sort((a, b) => _bandingUbah(b, a));
  return daftar.take(n).toList();
}

/// [n] saham dengan ubah terendah yang di bawah nol, dari kecil ke besar.
List<BarisPetaSeluler> teratasTurun(
  Iterable<BarisPetaSeluler> semua, {
  int n = 8,
}) {
  final daftar = [
    for (final b in semua)
      if ((b.ubahTampil ?? 0) < 0) b,
  ]..sort((a, b) => _bandingUbah(a, b));
  return daftar.take(n).toList();
}

int _bandingUbah(BarisPetaSeluler a, BarisPetaSeluler b) {
  final c = a.ubahTampil!.compareTo(b.ubahTampil!);
  return c != 0 ? c : a.kode.compareTo(b.kode);
}

/// Tanggal terbaru di antara [semua], atau null bila tidak ada yang tercatat.
DateTime? tanggalTerbaruPeta(Iterable<BarisPetaSeluler> semua) {
  DateTime? hasil;
  for (final b in semua) {
    final t = b.tanggal;
    if (t != null && (hasil == null || t.isAfter(hasil))) hasil = t;
  }
  return hasil;
}
