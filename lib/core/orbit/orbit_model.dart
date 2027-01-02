/// Model data tab Orbit (T2, T3). Murni Dart.
///
/// Satu sumber angka: view `v_orbit_harian` (K3). App tidak menghitung ulang
/// indikator; semua nilai null berarti tidak ada data dan ditulis "-".
library;

import '../broker/kategori_broker.dart';
import '../broker/perhatian.dart';
import '../pemindai/sinyal.dart';

/// Jumlah hari bursa pada jendela Orbit: hari ke-0 (terbaru) sampai ke-10.
const int jumlahHariOrbit = 11;

/// Kode IHSG pada `v_orbit_harian` (sama dengan kode berita, bukan `^JKSE`).
const String kodeIhsgOrbit = 'IHSG';

/// Satu hari bursa untuk satu kode. Semua angka boleh null (tidak ada data).
class OrbitHari {
  /// Membuat satu hari.
  const OrbitHari({
    this.tanggal,
    this.tutup,
    this.ubahPct,
    this.ma20,
    this.ma50,
    this.vsMa20Pct,
    this.vsMa50Pct,
    this.stochK,
    this.stochD,
    this.volRasio,
    this.alasan = const [],
    this.sinyal,
  });

  /// Tanggal bursa.
  final DateTime? tanggal;

  /// Penutupan.
  final double? tutup;

  /// Ubah harian, persen.
  final double? ubahPct;

  /// SMA 20.
  final double? ma20;

  /// SMA 50.
  final double? ma50;

  /// Tutup terhadap MA20, persen. Jarak dari matahari = nilai mutlaknya.
  final double? vsMa20Pct;

  /// Tutup terhadap MA50, persen.
  final double? vsMa50Pct;

  /// Stoch RSI %K (0 sampai 100).
  final double? stochK;

  /// Stoch RSI %D.
  final double? stochD;

  /// Volume terhadap rata-rata 20 bar.
  final double? volRasio;

  /// Alasan Perhatian dari server (sudah diurai); kosong bila tidak ada.
  final List<AlasanPerhatian> alasan;

  /// Sinyal hari itu (null = belum terhitung).
  final SinyalSaham? sinyal;

  /// Apakah ada data untuk digambar sebagai planet: tutup dan jarak dari MA20.
  bool get bisaDigambar => tutup != null && vsMa20Pct != null;

  /// Apakah masuk Perhatian (alasan dari server).
  bool get perhatian => alasan.isNotEmpty;

  /// Volume sedikitnya dua kali rata-rata 20 bar (benang mengalir).
  bool get volumeTinggi => volRasio != null && volRasio! >= 2;

  /// Alasan BIG konsisten akumulasi atau distribusi (hanya hari ke-0).
  ArahKategori? get arahBig => _arah(JenisAlasan.big);

  /// Alasan RITEL konsisten akumulasi atau distribusi (hanya hari ke-0).
  ArahKategori? get arahRitel => _arah(JenisAlasan.ritel);

  ArahKategori? _arah(JenisAlasan j) {
    for (final a in alasan) {
      if (a.jenis == j) return a.arah;
    }
    return null;
  }
}

/// Satu sektor (IDX-IC tanpa subsektor, K4).
class OrbitSektor {
  /// Membuat sektor.
  const OrbitSektor({required this.id, required this.nama, required this.urut});

  /// Huruf sektor, mis. `G`.
  final String id;

  /// Nama, mis. `Keuangan`.
  final String nama;

  /// Urutan tampil (1 sampai 11).
  final int urut;
}

/// Satu kode (saham atau IHSG) dengan jendela 11 hari.
class OrbitSaham {
  /// Membuat saham.
  const OrbitSaham({
    required this.kode,
    required this.hari,
    this.adaB = false,
    this.sektorId,
    this.kategori,
  });

  /// Kode tanpa `.JK` (IHSG: `IHSG`).
  final String kode;

  /// Indeks 0 = hari terbaru, 1 sampai 10 = mundur. Panjang selalu
  /// [jumlahHariOrbit]; hari tanpa baris di server bernilai null.
  final List<OrbitHari?> hari;

  /// Saham watchlist broker (B).
  final bool adaB;

  /// Sektor; null = belum diklasifikasi (masuk "Lainnya").
  final String? sektorId;

  /// Kategori broker (hanya saham ber-B yang punya).
  final KategoriBroker? kategori;

  /// Hari ke-[k] atau null (di luar jendela atau tanpa baris).
  OrbitHari? pada(int k) => k < 0 || k >= hari.length ? null : hari[k];

  /// Salinan dengan penanda diganti.
  OrbitSaham dengan({bool? adaB, String? sektorId, KategoriBroker? kategori}) =>
      OrbitSaham(
        kode: kode,
        hari: hari,
        adaB: adaB ?? this.adaB,
        sektorId: sektorId ?? this.sektorId,
        kategori: kategori ?? this.kategori,
      );
}

/// Semua yang dibaca Orbit pada satu waktu.
class OrbitSnapshot {
  /// Membuat snapshot.
  const OrbitSnapshot({
    required this.matahari,
    required this.saham,
    required this.sektor,
    this.luarData = const [],
  });

  /// Kosong: tanpa matahari, saham, atau sektor.
  static const OrbitSnapshot kosong = OrbitSnapshot(
    matahari: null,
    saham: [],
    sektor: [],
  );

  /// Kode saham di universe (watchlist dan riwayat 5 tahun) yang TIDAK ada di
  /// `v_orbit_harian`: view hanya memuat saham yang punya bar dalam 10 hari
  /// bursa terakhir, jadi ini saham yang datanya basi. Tidak digambar; hanya
  /// dihitung supaya selisih dengan jumlah universe bisa dijelaskan.
  final List<String> luarData;

  /// IHSG (matahari); null bila view tidak memuatnya.
  final OrbitSaham? matahari;

  /// Semua saham selain IHSG, urut kode.
  final List<OrbitSaham> saham;

  /// Sektor urut [OrbitSektor.urut].
  final List<OrbitSektor> sektor;

  /// Tanggal bursa terbaru (hari ke-0) menurut IHSG; bila IHSG tidak ada,
  /// tanggal terbaru yang ditemukan pada saham.
  DateTime? get tanggalAcuan {
    final m = matahari?.pada(0)?.tanggal;
    if (m != null) return m;
    DateTime? t;
    for (final s in saham) {
      final d = s.pada(0)?.tanggal;
      if (d != null && (t == null || d.isAfter(t))) t = d;
    }
    return t;
  }

  /// Tanggal hari ke-[k] menurut IHSG (atau saham bila IHSG tak ada).
  DateTime? tanggalPada(int k) {
    final m = matahari?.pada(k)?.tanggal;
    if (m != null) return m;
    for (final s in saham) {
      final d = s.pada(k)?.tanggal;
      if (d != null) return d;
    }
    return null;
  }

  /// Saham yang punya data untuk digambar pada hari ke-[k].
  List<OrbitSaham> terisiPada(int k) => [
    for (final s in saham)
      if (s.pada(k)?.bisaDigambar ?? false) s,
  ];

  /// Jumlah saham yang belum punya data pada hari ke-[k] (tidak digambar).
  int belumAdaDataPada(int k) => saham.length - terisiPada(k).length;

  /// Sektor menurut [id]; null bila tidak ada.
  OrbitSektor? sektorDari(String? id) {
    if (id == null) return null;
    for (final s in sektor) {
      if (s.id == id) return s;
    }
    return null;
  }
}
