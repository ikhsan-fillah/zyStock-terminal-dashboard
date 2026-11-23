/// Kategori broker per rentang (revisi 4l, N1). Murni Dart.
///
/// BIG dan RITEL dihitung terpisah; RITEL tidak diturunkan dari BIG.
/// Aplikasi tidak menghitung net broker dari data mentah di sini: fungsi ini
/// menerima net kelompok yang sudah ada (atau string tiga karakter dari
/// server, mis. `ADD`).
///
/// Kata penilaian ("bagus", "waspada") sengaja tidak ada di berkas ini. Arti
/// penilaian hanya untuk pengembang dan tidak boleh sampai ke UI.
library;

/// Arah satu rentang: net beli = akumulasi, net jual = distribusi.
enum ArahKategori {
  /// Net beli, berapa pun kecilnya (tanpa ambang).
  akumulasi('A', '▲', 'AKUM'),

  /// Net jual, berapa pun kecilnya (tanpa ambang).
  distribusi('D', '▼', 'DIST'),

  /// Belum ada hari terisi pada rentang itu. Ditulis "-", bukan 0.
  kosong(' ', '-', '-');

  const ArahKategori(this.kode, this.panah, this.singkatan);

  /// Satu huruf pada string tiga karakter: `A`, `D`, atau spasi.
  final String kode;

  /// Penanda bentuk (aturan f): ▲ akumulasi, ▼ distribusi, "-" kosong.
  final String panah;

  /// Teks singkat: `AKUM` atau `DIST`.
  final String singkatan;

  /// Arah dari net sebuah kelompok pada satu rentang. [net] null (belum ada
  /// hari terisi) memberi [kosong].
  ///
  /// USULAN: net tepat 0 juga memberi [kosong] (bukan A dan bukan D), karena
  /// revisi 4l hanya mengenal A, D, dan spasi. Belum diputuskan Ikhsan.
  static ArahKategori dariNet(num? net) {
    if (net == null || net == 0) return ArahKategori.kosong;
    return net > 0 ? ArahKategori.akumulasi : ArahKategori.distribusi;
  }

  /// Arah dari satu karakter server (`A`, `D`, selain itu kosong).
  static ArahKategori dariKode(String kode) => switch (kode) {
    'A' => ArahKategori.akumulasi,
    'D' => ArahKategori.distribusi,
    _ => ArahKategori.kosong,
  };
}

/// Tiga rentang kategori.
enum RentangKategori {
  /// 7 hari.
  d7('7D'),

  /// 1 bulan.
  m1('1M'),

  /// 3 bulan.
  m3('3M');

  const RentangKategori(this.label);

  /// Label tampilan: `7D`, `1M`, `3M`.
  final String label;
}

/// Kategori satu kelompok (BIG atau RITEL) pada 7D, 1M, 3M.
class KategoriKelompok {
  /// Membuat kategori dari arah tiga rentang.
  const KategoriKelompok({
    required this.d7,
    required this.m1,
    required this.m3,
  });

  /// Semua rentang kosong.
  static const kosong = KategoriKelompok(
    d7: ArahKategori.kosong,
    m1: ArahKategori.kosong,
    m3: ArahKategori.kosong,
  );

  /// Dari string tiga karakter server, mis. `ADD`. Panjang selain tiga
  /// memberi [kosong]: tidak menebak.
  factory KategoriKelompok.dariString(String s) {
    if (s.length != 3) return kosong;
    return KategoriKelompok(
      d7: ArahKategori.dariKode(s[0]),
      m1: ArahKategori.dariKode(s[1]),
      m3: ArahKategori.dariKode(s[2]),
    );
  }

  /// Dari net kelompok per rentang (null = belum ada hari terisi).
  factory KategoriKelompok.dariNet({num? net7d, num? net1m, num? net3m}) =>
      KategoriKelompok(
        d7: ArahKategori.dariNet(net7d),
        m1: ArahKategori.dariNet(net1m),
        m3: ArahKategori.dariNet(net3m),
      );

  /// Arah 7D.
  final ArahKategori d7;

  /// Arah 1M.
  final ArahKategori m1;

  /// Arah 3M.
  final ArahKategori m3;

  /// Arah pada [rentang].
  ArahKategori arah(RentangKategori rentang) => switch (rentang) {
    RentangKategori.d7 => d7,
    RentangKategori.m1 => m1,
    RentangKategori.m3 => m3,
  };

  /// Apakah ada sedikitnya satu rentang yang terisi.
  bool get adaIsi =>
      d7 != ArahKategori.kosong ||
      m1 != ArahKategori.kosong ||
      m3 != ArahKategori.kosong;

  /// Arah konsisten bila 7D dan 1M sama dan terisi; selain itu null (netral).
  /// Dasar aturan Perhatian (4l).
  ArahKategori? get konsisten {
    if (d7 == ArahKategori.kosong || d7 != m1) return null;
    return d7;
  }

  /// Apakah 3M ikut sama dengan arah [konsisten] (lebih kuat, opsional).
  bool get tigaBulanIkut => konsisten != null && m3 == konsisten;

  /// String tiga karakter, mis. `ADD` (spasi untuk kosong).
  String get kode => '${d7.kode}${m1.kode}${m3.kode}';

  /// Teks ringkas dengan rentang yang sama digabung, mis.
  /// `▲ AKUM 7D·1M·3M` atau `▲ AKUM 7D | ▼ DIST 1M·3M`.
  ///
  /// Rentang kosong tidak ditulis. Kelompok diurut menurut rentang pertama
  /// yang memuatnya. Tidak ada isi sama sekali: "-" (aturan d).
  String get teks {
    final urutan = <ArahKategori>[];
    final rentangPerArah = <ArahKategori, List<String>>{};
    for (final r in RentangKategori.values) {
      final a = arah(r);
      if (a == ArahKategori.kosong) continue;
      if (!rentangPerArah.containsKey(a)) urutan.add(a);
      rentangPerArah.putIfAbsent(a, () => []).add(r.label);
    }
    if (urutan.isEmpty) return '-';
    return urutan
        .map((a) => '${a.panah} ${a.singkatan} ${rentangPerArah[a]!.join('·')}')
        .join(' | ');
  }

  @override
  bool operator ==(Object other) =>
      other is KategoriKelompok &&
      other.d7 == d7 &&
      other.m1 == m1 &&
      other.m3 == m3;

  @override
  int get hashCode => Object.hash(d7, m1, m3);

  @override
  String toString() => 'KategoriKelompok($kode)';
}

/// Berapa hari bursa yang terisi pada tiap rentang (view
/// `v_broker_kategori`). Dasar menilai apakah huruf kategori sudah boleh
/// dibaca sebagai tren: hari bolong tidak diisi 0.
class KetersediaanKategori {
  /// Membuat ketersediaan.
  const KetersediaanKategori({
    required this.terisi7d,
    required this.bursa7d,
    required this.terisi1m,
    required this.bursa1m,
    required this.terisi3m,
    required this.bursa3m,
    required this.lengkap7d1m,
  });

  /// Hari terisi pada 7D (null = tidak diketahui).
  final int? terisi7d;

  /// Hari bursa pada 7D.
  final int? bursa7d;

  /// Hari terisi pada 1M.
  final int? terisi1m;

  /// Hari bursa pada 1M.
  final int? bursa1m;

  /// Hari terisi pada 3M.
  final int? terisi3m;

  /// Hari bursa pada 3M.
  final int? bursa3m;

  /// Semua hari bursa pada 7D dan 1M terisi. Hanya itu yang membuat huruf
  /// kategori boleh ditampilkan (aturan server untuk sinyal dan Perhatian).
  /// Null = tidak diketahui, dianggap belum cukup.
  final bool? lengkap7d1m;

  /// Apakah huruf kategori sudah boleh dibaca.
  bool get cukup => lengkap7d1m == true;

  static String _bagian(String rentang, int? n, int? total) =>
      n == null || total == null
      ? '$rentang -'
      : '$rentang $n dari $total hari terisi';

  /// Teks per rentang, mis. `7D 1 dari 5 hari terisi`.
  List<String> get teksRentang => [
    _bagian('7D', terisi7d, bursa7d),
    _bagian('1M', terisi1m, bursa1m),
    _bagian('3M', terisi3m, bursa3m),
  ];

  /// Satu baris: `7D 1 dari 5 hari terisi · 1M 1 dari 24 hari terisi · …`.
  String get teks => teksRentang.join(' · ');

  @override
  bool operator ==(Object other) =>
      other is KetersediaanKategori &&
      other.terisi7d == terisi7d &&
      other.bursa7d == bursa7d &&
      other.terisi1m == terisi1m &&
      other.bursa1m == bursa1m &&
      other.terisi3m == terisi3m &&
      other.bursa3m == bursa3m &&
      other.lengkap7d1m == lengkap7d1m;

  @override
  int get hashCode => Object.hash(
    terisi7d,
    bursa7d,
    terisi1m,
    bursa1m,
    terisi3m,
    bursa3m,
    lengkap7d1m,
  );
}

/// Kategori BIG dan RITEL sebuah saham. Null di tempat pemakaian berarti
/// saham tidak punya data broker (tampil "-").
class KategoriBroker {
  /// Membuat pasangan kategori. [ketersediaan] null (sample, uji) = dianggap
  /// cukup; dari server selalu terisi.
  const KategoriBroker({
    required this.big,
    required this.ritel,
    this.ketersediaan,
  });

  /// Hari terisi per rentang; null bila sumbernya tidak membawa.
  final KetersediaanKategori? ketersediaan;

  /// Apakah huruf boleh ditampilkan. Dari server: hanya bila 7D dan 1M
  /// lengkap, supaya satu hari tidak terbaca sebagai tren.
  bool get cukup => ketersediaan?.cukup ?? true;

  /// Kelompok BIG.
  final KategoriKelompok big;

  /// Kelompok RITEL (dihitung dari broker berkelompok RITEL, bukan turunan BIG).
  final KategoriKelompok ritel;

  @override
  bool operator ==(Object other) =>
      other is KategoriBroker &&
      other.big == big &&
      other.ritel == ritel &&
      other.ketersediaan == ketersediaan;

  @override
  int get hashCode => Object.hash(big, ritel, ketersediaan);
}
