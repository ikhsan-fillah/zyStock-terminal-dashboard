/// Gap harga harian yang BELUM tertutup. Murni Dart.
///
/// Semua masukan berurutan dengan indeks 0 = bar TERLAMA, panjangnya sama.
/// Definisi sama dengan pengukuran 17 Des 2026 (`docs/2026-12-16/ukur-gap-5-tahun.md`):
/// - gap naik: `low` bar ini lebih tinggi dari `high` bar sebelumnya; zonanya
///   (high kemarin, low hari ini). Gap turun: kebalikannya, zonanya
///   (high hari ini, low kemarin).
/// - ukuran = lebar zona dibagi harga di sisi bawah gap (high kemarin untuk
///   gap naik, low kemarin untuk gap turun), sebagai pecahan.
/// - bar sesudahnya yang masuk zona mempersempit zona (sisa); bar yang
///   melewati sisi jauh zona menutupnya penuh, dan gap itu TIDAK dikembalikan.
///
/// Gap bukan kepastian: pengukuran menunjukkan gap hanya petunjuk arah harga
/// akan mampir, terutama gap 10 sampai 35% di bawah harga. Bukan saran investasi.
library;

/// PUTUSAN (Ikhsan 17 Des 2026): ukuran gap minimal 3%.
const double gapMinimalBawaan = 0.03;

/// PUTUSAN (Ikhsan 17 Des 2026): batas bawah kelas "sedang" (5%).
const double gapBatasSedang = 0.05;

/// PUTUSAN (Ikhsan 17 Des 2026): batas bawah kelas "besar" (10%).
const double gapBatasBesar = 0.10;

/// USULAN (belum dijawab Ikhsan): gap hanya dicari dari bar sebanyak ini
/// (sekitar 2 tahun), karena penyesuaian split dan bonus di data lama belum
/// terverifikasi (Q12).
const int riwayatGapBawaan = 500;

/// USULAN: pergerakan buka atau tutup lebih dari ini terhadap tutup kemarin
/// dianggap bukan gap pasar (mungkin split, bonus, atau data rusak) dan
/// dilewati. Sama dengan pengukuran.
const double gapGerakanHarianMaks = 0.35;

/// USULAN: selisih tanggal antar-bar lebih dari ini (hari kalender) dianggap
/// ada jeda perdagangan (suspensi atau data hilang) dan bukan gap. Sama dengan
/// pengukuran.
const int gapSelisihHariMaks = 6;

/// Kelas ukuran gap (PUTUSAN Ikhsan 17 Des 2026: 3 sampai 5% kecil, 5 sampai
/// 10% sedang, 10% ke atas besar).
enum KelasGap {
  /// 3% sampai kurang dari 5%.
  kecil('kecil'),

  /// 5% sampai kurang dari 10%.
  sedang('sedang'),

  /// 10% ke atas.
  besar('besar');

  const KelasGap(this.label);

  /// Teks untuk tampilan dan prompt.
  final String label;
}

/// Satu gap yang belum tertutup penuh.
class GapHarga {
  /// Membuat gap.
  const GapHarga({
    required this.indeks,
    required this.tanggal,
    required this.naik,
    required this.bawahAsli,
    required this.atasAsli,
    required this.bawah,
    required this.atas,
  });

  /// Indeks bar yang membuka gap (0 = terlama).
  final int indeks;

  /// Tanggal bar yang membuka gap.
  final DateTime tanggal;

  /// True gap naik (zona di bawah harga saat terbentuk), false gap turun.
  final bool naik;

  /// Sisi bawah zona waktu gap terbentuk.
  final double bawahAsli;

  /// Sisi atas zona waktu gap terbentuk.
  final double atasAsli;

  /// Sisi bawah sisa zona (sesudah tersentuh sebagian).
  final double bawah;

  /// Sisi atas sisa zona.
  final double atas;

  /// Ukuran gap waktu terbentuk (pecahan, 0,03 = 3%).
  double get ukuran => (atasAsli - bawahAsli) / (naik ? bawahAsli : atasAsli);

  /// Kelas ukuran.
  KelasGap get kelas => ukuran >= gapBatasBesar
      ? KelasGap.besar
      : ukuran >= gapBatasSedang
      ? KelasGap.sedang
      : KelasGap.kecil;

  /// Apakah zona sudah pernah tersentuh sebagian.
  bool get sebagian => bawah != bawahAsli || atas != atasAsli;

  /// Jarak dari [harga] ke sisa zona, sebagai pecahan dari [harga]: positif
  /// bila zona di atas harga, negatif bila di bawah, 0 bila harga di dalam zona.
  double jarakDari(double harga) {
    if (harga < bawah) return (bawah - harga) / harga;
    if (harga > atas) return (atas - harga) / harga;
    return 0;
  }
}

/// Mencari gap yang belum tertutup. Hanya bar dengan indeks >=
/// `panjang - riwayat` yang boleh membuka gap, tetapi bar sesudahnya dipakai
/// penuh untuk menyempitkan atau menutup zona. Hasil urut dari yang terlama.
///
/// Gap dengan ukuran di bawah [minimal] atau yang dilewati aturan
/// [gerakanMaks] dan [selisihHariMaks] tidak dikembalikan.
List<GapHarga> cariGapHarga({
  required List<DateTime> tanggal,
  required List<double> buka,
  required List<double> tinggi,
  required List<double> rendah,
  required List<double> tutup,
  double minimal = gapMinimalBawaan,
  int riwayat = riwayatGapBawaan,
  double gerakanMaks = gapGerakanHarianMaks,
  int selisihHariMaks = gapSelisihHariMaks,
}) {
  final n = tanggal.length;
  assert(
    buka.length == n &&
        tinggi.length == n &&
        rendah.length == n &&
        tutup.length == n,
  );
  final hasil = <GapHarga>[];
  final mulai = n - riwayat < 1 ? 1 : n - riwayat;
  for (var i = mulai; i < n; i++) {
    final tutupKemarin = tutup[i - 1];
    if (tutupKemarin <= 0) continue;
    if (tanggal[i].difference(tanggal[i - 1]).inDays > selisihHariMaks) {
      continue;
    }
    if ((tutup[i] / tutupKemarin - 1).abs() > gerakanMaks ||
        (buka[i] / tutupKemarin - 1).abs() > gerakanMaks) {
      continue;
    }
    final naik = rendah[i] > tinggi[i - 1];
    final turun = tinggi[i] < rendah[i - 1];
    if (!naik && !turun) continue;
    final bawah0 = naik ? tinggi[i - 1] : tinggi[i];
    final atas0 = naik ? rendah[i] : rendah[i - 1];
    if (bawah0 <= 0 || (atas0 - bawah0) / (naik ? bawah0 : atas0) < minimal) {
      continue;
    }
    var bawah = bawah0;
    var atas = atas0;
    var tertutup = false;
    for (var j = i + 1; j < n && !tertutup; j++) {
      if (naik) {
        // Harga turun masuk zona dari atas: sisa zona mengecil dari atas.
        if (rendah[j] <= bawah) {
          tertutup = true;
        } else if (rendah[j] < atas) {
          atas = rendah[j];
        }
      } else {
        // Harga naik masuk zona dari bawah: sisa zona mengecil dari bawah.
        if (tinggi[j] >= atas) {
          tertutup = true;
        } else if (tinggi[j] > bawah) {
          bawah = tinggi[j];
        }
      }
    }
    if (tertutup) continue;
    hasil.add(
      GapHarga(
        indeks: i,
        tanggal: tanggal[i],
        naik: naik,
        bawahAsli: bawah0,
        atasAsli: atas0,
        bawah: bawah,
        atas: atas,
      ),
    );
  }
  return hasil;
}

/// Gap di bawah dan di atas harga acuan.
class GapSekitarHarga {
  /// Membuat hasil.
  const GapSekitarHarga({required this.dibawah, required this.diatas});

  /// Gap yang sisa zonanya paling banyak di bawah harga, terdekat dulu.
  final List<GapHarga> dibawah;

  /// Gap yang sisa zonanya di atas harga, terdekat dulu.
  final List<GapHarga> diatas;
}

/// Memilih gap terdekat dari [hargaAcuan]: paling banyak [maksDibawah] di
/// bawah dan [maksDiatas] di atas (USULAN: 3 dan 2, supaya prompt pendek).
/// Gap yang zonanya melingkupi harga masuk ke sisi tempat titik tengah zona
/// berada.
GapSekitarHarga pilihGapTerdekat(
  List<GapHarga> semua,
  double hargaAcuan, {
  int maksDibawah = 3,
  int maksDiatas = 2,
}) {
  final bawah = <GapHarga>[];
  final atas = <GapHarga>[];
  for (final g in semua) {
    final tengah = (g.bawah + g.atas) / 2;
    (tengah < hargaAcuan ? bawah : atas).add(g);
  }
  int urut(GapHarga a, GapHarga b) =>
      a.jarakDari(hargaAcuan).abs().compareTo(b.jarakDari(hargaAcuan).abs());
  bawah.sort(urut);
  atas.sort(urut);
  return GapSekitarHarga(
    dibawah: bawah.take(maksDibawah).toList(),
    diatas: atas.take(maksDiatas).toList(),
  );
}
