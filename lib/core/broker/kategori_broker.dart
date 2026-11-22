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

/// Kategori BIG dan RITEL sebuah saham. Null di tempat pemakaian berarti
/// saham tidak punya data broker (tampil "-").
class KategoriBroker {
  /// Membuat pasangan kategori.
  const KategoriBroker({required this.big, required this.ritel});

  /// Kelompok BIG.
  final KategoriKelompok big;

  /// Kelompok RITEL (dihitung dari broker berkelompok RITEL, bukan turunan BIG).
  final KategoriKelompok ritel;

  @override
  bool operator ==(Object other) =>
      other is KategoriBroker && other.big == big && other.ritel == ritel;

  @override
  int get hashCode => Object.hash(big, ritel);
}
