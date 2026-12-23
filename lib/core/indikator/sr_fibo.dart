/// Support/Resist pivot dan Fibonacci retracement otomatis (N2). Murni Dart.
///
/// Semua masukan berurutan dengan indeks 0 = bar TERLAMA. Fungsi menghitung
/// dari deret yang DIBERIKAN; rentangnya keputusan pemanggil. Chart Utama
/// memberi jendela yang terlihat, jadi S/R dan Fibo mengikuti zoom (USULAN,
/// 23 Nov 2026); panel Detail memberi semua bar yang dimuat; Orbit memberi bar
/// sampai tanggal terpilih. `riwayat` membatasi berapa bar terakhir yang
/// dicari pivotnya.
///
/// PUTUSAN (K10, disetujui Ikhsan 23 Nov 2026): jendela pivot ±3 bar, pivot 150 bar terakhir,
/// gabung dalam 1%, gerakan Fibo minimal 4% dengan konvensi 0% di ujung
/// gerakan. Parameter dibuka supaya mudah diubah bila Ikhsan menetapkan lain.
library;

import 'dart:math' as math;

/// PUTUSAN (K10): setengah lebar jendela pivot.
const int jendelaPivotBawaan = 3;

/// PUTUSAN (K10): banyak bar terakhir yang dicari pivotnya.
const int riwayatSrBawaan = 150;

/// PUTUSAN (K10): pivot dalam jarak ini (pecahan) digabung jadi satu level.
const double jarakGabungBawaan = 0.01;

/// Banyak level S/R per sisi di chart Detail (PUTUSAN Ikhsan, 23 Nov 2026).
/// Tiga terdekat selalu ada; dua lagi ikut bila jendela zoom out memuatnya.
/// Detail dan Orbit tetap memakai bawaan 3. Dipakai juga oleh data chat (CH8),
/// supaya level yang dikirim sama dengan yang tampil.
const int maksLevelSrChart = 5;

/// PUTUSAN (K10): gerakan Fibo minimal (pecahan dari harga terendah pasangan pivot).
const double gerakanMinimalFiboBawaan = 0.04;

/// Level persen Fibonacci (0% di ujung gerakan, 100% di awal gerakan).
const List<double> levelFibo = [0, 23.6, 38.2, 50, 61.8, 78.6, 100];

/// Satu pivot: bar ke-[indeks] dengan harga [harga].
class Pivot {
  /// Membuat pivot.
  const Pivot(this.indeks, this.harga, {required this.tinggi});

  /// Indeks bar (0 = terlama).
  final int indeks;

  /// High (bila [tinggi]) atau low.
  final double harga;

  /// Pivot tinggi (high) atau rendah (low).
  final bool tinggi;
}

/// Satu level S/R hasil penggabungan pivot.
class LevelSr {
  /// Membuat level.
  const LevelSr(this.harga, this.sentuhan);

  /// Rata-rata harga pivot yang digabung.
  final double harga;

  /// Banyak pivot yang digabung ("2 sentuhan").
  final int sentuhan;
}

/// Hasil S/R: [support] di bawah harga (terdekat dulu), [resist] di atas
/// harga (terdekat dulu). Masing-masing paling banyak [maksLevel].
class HasilSr {
  /// Membuat hasil.
  const HasilSr({required this.support, required this.resist});

  /// Support, urut dari yang terdekat ke harga.
  final List<LevelSr> support;

  /// Resist, urut dari yang terdekat ke harga.
  final List<LevelSr> resist;
}

/// Mencari pivot terkonfirmasi. Bar [i] adalah pivot tinggi bila high-nya
/// lebih besar dari [jendela] bar di kirinya dan sama atau lebih besar dari
/// [jendela] bar di kanannya (dataran tinggi dihitung sekali, di bar
/// pertamanya). Pivot rendah simetris. Butuh [jendela] bar di kedua sisi,
/// jadi bar terakhir belum bisa jadi pivot (tidak memakai masa depan).
/// Hanya bar dengan indeks >= [mulai] yang dilaporkan, tetapi jendela boleh
/// menjangkau bar sebelumnya.
List<Pivot> cariPivot(
  List<double> high,
  List<double> low, {
  int jendela = jendelaPivotBawaan,
  int mulai = 0,
}) {
  assert(high.length == low.length);
  final hasil = <Pivot>[];
  for (var i = jendela; i < high.length - jendela; i++) {
    if (i < mulai) continue;
    var pTinggi = true;
    var pRendah = true;
    for (var j = 1; j <= jendela; j++) {
      if (high[i] <= high[i - j] || high[i] < high[i + j]) pTinggi = false;
      if (low[i] >= low[i - j] || low[i] > low[i + j]) pRendah = false;
    }
    if (pTinggi) hasil.add(Pivot(i, high[i], tinggi: true));
    if (pRendah) hasil.add(Pivot(i, low[i], tinggi: false));
  }
  return hasil;
}

/// Support dan resist dari pivot [riwayat] bar terakhir.
///
/// Pivot (tinggi maupun rendah) yang harganya berselisih paling banyak
/// [jarakGabung] dari rata-rata kelompoknya digabung; sentuhan = jumlah
/// pivot. Support = level di bawah [hargaAcuan], resist = di atasnya; level
/// tepat di harga acuan tidak dihitung. [hargaAcuan] null: kedua daftar kosong.
///
/// [sertakanRentang] (USULAN, 23 Nov 2026, untuk chart Utama): high tertinggi
/// dan low terendah dalam [high]/[low] ikut sebagai kandidat level bila
/// belum berupa pivot, supaya level jauh di ujung jendela ikut terbaca saat
/// chart di-zoom out. Bawaan false: perilaku Detail dan Orbit tidak berubah.
HasilSr hitungSupportResist(
  List<double> high,
  List<double> low,
  double? hargaAcuan, {
  int jendela = jendelaPivotBawaan,
  int riwayat = riwayatSrBawaan,
  double jarakGabung = jarakGabungBawaan,
  int maksLevel = 3,
  bool sertakanRentang = false,
}) {
  if (hargaAcuan == null) return const HasilSr(support: [], resist: []);
  final mulai = high.length - riwayat;
  final pivot = cariPivot(high, low, jendela: jendela, mulai: mulai);
  final harga = pivot.map((p) => p.harga).toList();
  if (sertakanRentang && high.isNotEmpty) {
    final dari = mulai < 0 ? 0 : mulai;
    var iTinggi = dari;
    var iRendah = dari;
    for (var i = dari; i < high.length; i++) {
      if (high[i] > high[iTinggi]) iTinggi = i;
      if (low[i] < low[iRendah]) iRendah = i;
    }
    // Yang sudah berupa pivot (bar yang sama, atau harga yang sama persis di
    // sisi yang sama) jangan dihitung dua kali: sentuhan tetap jujur.
    if (!pivot.any((p) => p.tinggi && p.harga == high[iTinggi])) {
      harga.add(high[iTinggi]);
    }
    if (!pivot.any((p) => !p.tinggi && p.harga == low[iRendah])) {
      harga.add(low[iRendah]);
    }
  }
  final level = _gabung(harga, jarakGabung);
  final support = level.where((l) => l.harga < hargaAcuan).toList()
    ..sort((a, b) => b.harga.compareTo(a.harga));
  final resist = level.where((l) => l.harga > hargaAcuan).toList()
    ..sort((a, b) => a.harga.compareTo(b.harga));
  return HasilSr(
    support: support.take(maksLevel).toList(),
    resist: resist.take(maksLevel).toList(),
  );
}

List<LevelSr> _gabung(List<double> harga, double jarak) {
  final urut = [...harga]..sort();
  final kelompok = <List<double>>[];
  for (final h in urut) {
    if (kelompok.isNotEmpty) {
      final rata = _rata(kelompok.last);
      if ((h - rata).abs() <= jarak * rata.abs()) {
        kelompok.last.add(h);
        continue;
      }
    }
    kelompok.add([h]);
  }
  return [for (final k in kelompok) LevelSr(_rata(k), k.length)];
}

double _rata(List<double> d) => d.reduce((a, b) => a + b) / d.length;

/// Satu level Fibonacci.
class LevelFibo {
  /// Membuat level.
  const LevelFibo(this.persen, this.harga);

  /// 0, 23,6, 38,2, 50, 61,8, 78,6, atau 100.
  final double persen;

  /// Harga level.
  final double harga;
}

/// Hasil Fibonacci: gerakan yang dipakai dan level-levelnya.
class HasilFibo {
  /// Membuat hasil.
  const HasilFibo({
    required this.indeksAwal,
    required this.indeksAkhir,
    required this.hargaAwal,
    required this.hargaAkhir,
    required this.dariPivot,
    required this.level,
  });

  /// Indeks bar awal gerakan.
  final int indeksAwal;

  /// Indeks bar ujung gerakan (0% ada di sini).
  final int indeksAkhir;

  /// Harga awal gerakan (100%).
  final double hargaAwal;

  /// Harga ujung gerakan (0%).
  final double hargaAkhir;

  /// True bila gerakan berasal dari pivot zigzag; false bila jatuh kembali ke
  /// high dan low rentang.
  final bool dariPivot;

  /// Level 0 sampai 100%.
  final List<LevelFibo> level;

  /// Gerakan naik (ujung lebih tinggi dari awal).
  bool get naik => hargaAkhir > hargaAwal;
}

/// Fibonacci retracement otomatis atas [riwayat] bar terakhir.
///
/// Pivot (jendela [jendela]) disusun bergantian tinggi-rendah (pivot sejenis
/// berurutan: yang lebih ekstrem dipakai). Gerakan antar dua pivot berurutan
/// yang besarnya sedikitnya [gerakanMinimal] (dari harga terendah pasangan) dihitung; dari
/// 3 gerakan terakhir diambil yang selisih harganya terbesar. Tanpa gerakan
/// seperti itu, dipakai high dan low rentang. Level: harga = ujung -
/// persen/100 x (ujung - awal), jadi 0% di ujung gerakan dan 100% di awalnya.
///
/// Null bila data kurang dari 2 bar atau high dan low rentang sama.
HasilFibo? hitungFibo(
  List<double> high,
  List<double> low, {
  int jendela = jendelaPivotBawaan,
  int riwayat = riwayatSrBawaan,
  double gerakanMinimal = gerakanMinimalFiboBawaan,
}) {
  assert(high.length == low.length);
  if (high.length < 2) return null;
  final mulai = high.length > riwayat ? high.length - riwayat : 0;

  final pivot = cariPivot(high, low, jendela: jendela, mulai: mulai)
    ..sort(
      (a, b) => a.indeks != b.indeks
          ? a.indeks.compareTo(b.indeks)
          : (a.tinggi ? 0 : 1).compareTo(b.tinggi ? 0 : 1),
    );
  final urut = <Pivot>[];
  for (final p in pivot) {
    if (urut.isNotEmpty && urut.last.tinggi == p.tinggi) {
      final l = urut.last;
      final lebihEkstrem = p.tinggi ? p.harga > l.harga : p.harga < l.harga;
      if (lebihEkstrem) urut[urut.length - 1] = p;
    } else {
      urut.add(p);
    }
  }

  // Selaras kanvas Detail (22 Nov): ambil 3 gerakan terakhir DULU, baru
  // saring yang sedikitnya [gerakanMinimal] (basis harga yang lebih rendah),
  // lalu pilih selisih harga mutlak terbesar (sama besar: yang lebih awal).
  final gerakan = <(Pivot, Pivot)>[];
  for (var i = math.max(1, urut.length - 3); i < urut.length; i++) {
    final a = urut[i - 1];
    final b = urut[i];
    final dasar = math.min(a.harga, b.harga);
    if ((b.harga - a.harga).abs() / dasar >= gerakanMinimal) {
      gerakan.add((a, b));
    }
  }

  if (gerakan.isNotEmpty) {
    var terbaik = gerakan.first;
    double besar((Pivot, Pivot) g) => (g.$2.harga - g.$1.harga).abs();
    for (final g in gerakan) {
      if (besar(g) > besar(terbaik)) terbaik = g;
    }
    return _susun(
      terbaik.$1.indeks,
      terbaik.$2.indeks,
      terbaik.$1.harga,
      terbaik.$2.harga,
      true,
    );
  }

  var iTinggi = mulai;
  var iRendah = mulai;
  for (var i = mulai; i < high.length; i++) {
    if (high[i] > high[iTinggi]) iTinggi = i;
    if (low[i] < low[iRendah]) iRendah = i;
  }
  if (high[iTinggi] == low[iRendah]) return null;
  return iRendah < iTinggi
      ? _susun(iRendah, iTinggi, low[iRendah], high[iTinggi], false)
      : _susun(iTinggi, iRendah, high[iTinggi], low[iRendah], false);
}

HasilFibo _susun(
  int iAwal,
  int iAkhir,
  double awal,
  double akhir,
  bool dariPivot,
) {
  return HasilFibo(
    indeksAwal: iAwal,
    indeksAkhir: iAkhir,
    hargaAwal: awal,
    hargaAkhir: akhir,
    dariPivot: dariPivot,
    level: [
      for (final p in levelFibo) LevelFibo(p, akhir - p / 100 * (akhir - awal)),
    ],
  );
}
