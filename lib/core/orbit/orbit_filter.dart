/// Filter, pencarian, dan agregat tab Orbit (T2, T7, T9). Murni Dart.
///
/// Semua dihitung dari data server (K3); alasan BIG/RITEL dan Perhatian
/// diambil dari `perhatian_alasan` (satu sumber). Kata penilaian ("bagus",
/// "waspada") tidak ada di sini.
library;

import '../broker/kategori_broker.dart';
import '../pemindai/sinyal.dart';
import 'orbit_model.dart';

/// Id sektor sementara untuk saham tanpa baris di `emiten_sektor`.
const String idSektorLainnya = '?';

/// Sektor sementara "Lainnya" (hanya ditampilkan bila ada saham tanpa sektor).
const OrbitSektor sektorLainnya = OrbitSektor(
  id: idSektorLainnya,
  nama: 'Lainnya',
  urut: 99,
);

/// Filter chip (PUTUSAN 22 Nov): hanya satu aktif.
enum FilterOrbit {
  /// Semua.
  semua('Semua'),

  /// Saham watchlist broker.
  b('B'),

  /// BIG konsisten akumulasi.
  akum('▲ Akum.'),

  /// BIG konsisten distribusi.
  dist('▼ Dist.'),

  /// Masuk Perhatian (netral arah).
  perhatian('Perhatian'),

  /// Sinyal naik.
  sinyalNaik('↗ Sinyal naik'),

  /// Sinyal turun.
  sinyalTurun('↘ Sinyal turun');

  const FilterOrbit(this.label);

  /// Teks chip tanpa jumlah.
  final String label;

  /// Apakah [s] lolos filter pada hari ke-[k]. Saham tanpa data hari itu
  /// tidak lolos filter apa pun selain [semua] (dan tidak digambar).
  bool lolos(OrbitSaham s, int k) {
    final h = s.pada(k);
    return switch (this) {
      FilterOrbit.semua => true,
      FilterOrbit.b => s.adaB,
      FilterOrbit.akum => h?.arahBig == ArahKategori.akumulasi,
      FilterOrbit.dist => h?.arahBig == ArahKategori.distribusi,
      FilterOrbit.perhatian => h?.perhatian ?? false,
      FilterOrbit.sinyalNaik => h?.sinyal?.label == LabelSinyal.naik,
      FilterOrbit.sinyalTurun => h?.sinyal?.label == LabelSinyal.turun,
    };
  }
}

/// Sektor untuk tata letak: sektor server urut, ditambah [sektorLainnya] bila
/// ada saham tanpa sektor (tidak dihilangkan).
List<OrbitSektor> sektorTata(OrbitSnapshot d) {
  final ada = {for (final s in d.sektor) s.id};
  final adaTanpa = d.saham.any(
    (s) => s.sektorId == null || !ada.contains(s.sektorId),
  );
  final urut = [...d.sektor]..sort((a, b) => a.urut.compareTo(b.urut));
  return [...urut, if (adaTanpa) sektorLainnya];
}

/// Id sektor efektif [s] terhadap [d] (id tak dikenal menjadi "Lainnya").
String idSektorEfektif(OrbitSnapshot d, OrbitSaham s) =>
    d.sektorDari(s.sektorId) == null ? idSektorLainnya : s.sektorId!;

/// Normalisasi teks cari: huruf kapital, hanya huruf, maksimal 6.
String normalKodeCari(String teks) {
  final b = teks.toUpperCase().replaceAll(RegExp('[^A-Z]'), '');
  return b.length > 6 ? b.substring(0, 6) : b;
}

/// Apakah [kode] cocok dengan teks cari [q] (sebagian). Kosong cocok semua.
bool cocokCari(String kode, String q) => q.isEmpty || kode.contains(q);

/// Kode persis [q] di antara saham (kecuali q kosong); null bila tidak ada.
OrbitSaham? sahamPersis(OrbitSnapshot d, String q) {
  if (q.isEmpty) return null;
  for (final s in d.saham) {
    if (s.kode == q) return s;
  }
  return null;
}

/// Saham yang tampil terang pada hari ke-[k]: ada data, lolos [filter], sektor
/// terpilih ([sektorId] null = semua), dan cocok dengan pencarian [q].
List<OrbitSaham> sahamAktif(
  OrbitSnapshot d, {
  required int k,
  required FilterOrbit filter,
  String? sektorId,
  String q = '',
}) => [
  for (final s in d.saham)
    if ((s.pada(k)?.bisaDigambar ?? false) &&
        filter.lolos(s, k) &&
        (sektorId == null || idSektorEfektif(d, s) == sektorId) &&
        cocokCari(s.kode, q))
      s,
];

/// Jumlah saham tiap filter pada hari ke-[k] (untuk angka di chip), dihitung
/// dari saham yang punya data hari itu.
Map<FilterOrbit, int> hitungFilter(OrbitSnapshot d, int k) => {
  for (final f in FilterOrbit.values)
    f: d.terisiPada(k).where((s) => f.lolos(s, k)).length,
};

/// Urut daftar Saham: |ubah| menurun, lalu kode.
List<OrbitSaham> urutUbah(List<OrbitSaham> daftar, int k) {
  final hasil = [...daftar];
  hasil.sort((a, b) {
    final ua = a.pada(k)?.ubahPct?.abs();
    final ub = b.pada(k)?.ubahPct?.abs();
    if (ua == null && ub == null) return a.kode.compareTo(b.kode);
    if (ua == null) return 1;
    if (ub == null) return -1;
    final c = ub.compareTo(ua);
    return c != 0 ? c : a.kode.compareTo(b.kode);
  });
  return hasil;
}

/// Ringkasan satu sektor pada satu hari.
class RataSektor {
  /// Membuat ringkasan.
  const RataSektor({
    required this.sektor,
    required this.jumlah,
    required this.rataUbahPct,
  });

  /// Sektor.
  final OrbitSektor sektor;

  /// Jumlah saham yang punya data hari itu.
  final int jumlah;

  /// Rata-rata ubah; null bila tidak ada saham dengan ubah (ditulis "-").
  final double? rataUbahPct;
}

/// Ringkasan semua sektor tata pada hari ke-[k].
List<RataSektor> ringkasSektor(OrbitSnapshot d, int k) {
  final hasil = <RataSektor>[];
  for (final sk in sektorTata(d)) {
    var jumlah = 0;
    var n = 0;
    var total = 0.0;
    for (final s in d.saham) {
      if (idSektorEfektif(d, s) != sk.id) continue;
      final h = s.pada(k);
      if (h == null || !h.bisaDigambar) continue;
      jumlah++;
      final u = h.ubahPct;
      if (u != null && u.isFinite) {
        n++;
        total += u;
      }
    }
    hasil.add(
      RataSektor(
        sektor: sk,
        jumlah: jumlah,
        rataUbahPct: n == 0 ? null : total / n,
      ),
    );
  }
  return hasil;
}

/// Kondisi pasar dari semua saham yang punya data pada satu hari (4.12).
class KondisiOrbit {
  /// Membuat kondisi.
  const KondisiOrbit({
    required this.total,
    required this.naik,
    required this.tetap,
    required this.turun,
    required this.diAtasMa20,
    required this.diAtasMa50,
    required this.volumeTinggi,
    required this.perhatian,
  });

  /// Kondisi tanpa saham.
  static const KondisiOrbit kosong = KondisiOrbit(
    total: 0,
    naik: 0,
    tetap: 0,
    turun: 0,
    diAtasMa20: 0,
    diAtasMa50: 0,
    volumeTinggi: 0,
    perhatian: 0,
  );

  /// Saham yang punya data (penyebut "dari M").
  final int total;

  /// Ubah di atas nol.
  final int naik;

  /// Ubah tepat nol (nol sungguhan).
  final int tetap;

  /// Ubah di bawah nol.
  final int turun;

  /// Tutup di atas MA20.
  final int diAtasMa20;

  /// Tutup di atas MA50.
  final int diAtasMa50;

  /// Volume sedikitnya 2x rata-rata 20 bar.
  final int volumeTinggi;

  /// Masuk Perhatian.
  final int perhatian;

  /// Saham yang ubahnya diketahui (naik, tetap, turun).
  int get adaUbah => naik + tetap + turun;
}

/// Kondisi pasar dari saham yang punya data pada hari ke-[k]. Saham tanpa
/// ubah tidak masuk naik/tetap/turun (bukan dihitung tetap).
KondisiOrbit kondisiOrbit(OrbitSnapshot d, int k) {
  var total = 0, naik = 0, tetap = 0, turun = 0;
  var a20 = 0, a50 = 0, vol = 0, perh = 0;
  for (final s in d.saham) {
    final h = s.pada(k);
    if (h == null || !h.bisaDigambar) continue;
    total++;
    final u = h.ubahPct;
    if (u != null) {
      if (u > 0) {
        naik++;
      } else if (u < 0) {
        turun++;
      } else {
        tetap++;
      }
    }
    if ((h.vsMa20Pct ?? 0) > 0) a20++;
    if ((h.vsMa50Pct ?? 0) > 0) a50++;
    if (h.volumeTinggi) vol++;
    if (h.perhatian) perh++;
  }
  return KondisiOrbit(
    total: total,
    naik: naik,
    tetap: tetap,
    turun: turun,
    diAtasMa20: a20,
    diAtasMa50: a50,
    volumeTinggi: vol,
    perhatian: perh,
  );
}
