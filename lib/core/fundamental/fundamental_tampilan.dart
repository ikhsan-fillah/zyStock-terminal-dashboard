/// Hitungan tampilan halaman Fundamental (D6). Murni Dart.
library;

import 'dart:math' as math;

import '../format/format_angka.dart';

/// USULAN, disetujui Ikhsan 25 Nov 2026: rentang TAMPILAN skala penanda, bukan
/// penilaian. ROE berupa pecahan.
const ({
  ({double min, double maks}) per,
  ({double min, double maks}) pbv,
  ({double min, double maks}) roe,
  ({double min, double maks}) der,
})
rentangSkala = (
  per: (min: 0, maks: 40),
  pbv: (min: 0, maks: 8),
  roe: (min: 0, maks: 0.30),
  der: (min: 0, maks: 3),
);

/// Posisi [nilai] pada rentang (0-1, dijepit ke ujung) dan apakah di luar
/// rentang: -1 di bawah, 1 di atas, 0 di dalam. Null bila tidak ada nilai
/// (penanda tidak digambar).
({double posisi, int luar})? posisiSkala(
  double? nilai,
  ({double min, double maks}) rentang,
) {
  if (!adaNilai(nilai)) return null;
  final v = nilai!;
  final luar = v < rentang.min ? -1 : (v > rentang.maks ? 1 : 0);
  final posisi = (v - rentang.min) / (rentang.maks - rentang.min);
  return (posisi: posisi.clamp(0.0, 1.0), luar: luar);
}

/// Batas pemegang yang ditampilkan: di atas 1%.
const double batasPemegang = 0.01;

/// Toleransi jumlah persentase di atas 100% sebelum data dianggap janggal.
const double _toleransiJumlah = 1.0001;

/// Irisan donat kepemilikan (PUTUSAN 25 Nov 2026): tiap pemegang di atas 1%
/// ditambah satu "Publik lainnya" (sisa dari 100%).
class IrisanKepemilikan {
  /// Membuat irisan.
  const IrisanKepemilikan({required this.pemegang, required this.sisa});

  /// Pecahan tiap pemegang di atas 1%, urut menurun.
  final List<double> pemegang;

  /// Sisa "Publik lainnya", tidak negatif.
  final double sisa;

  /// Jumlah pemegang di atas 1%.
  double get total => pemegang.fold(0, (a, b) => a + b);
}

/// Menyusun irisan dari [persen] semua baris pemegang. Null (donat tidak
/// digambar, ditulis "-") bila tidak ada baris, ada persentase yang tidak
/// diketahui (sisanya jadi tidak bisa dihitung; USULAN), atau jumlahnya
/// melebihi 100% (data janggal).
IrisanKepemilikan? irisanKepemilikan(Iterable<double?> persen) {
  final semua = persen.toList();
  if (semua.isEmpty || semua.any((p) => !adaNilai(p))) return null;
  final atas = [
    for (final p in semua)
      if (p! > batasPemegang) p,
  ]..sort((a, b) => b.compareTo(a));
  final total = atas.fold<double>(0, (a, b) => a + b);
  if (total > _toleransiJumlah) return null;
  return IrisanKepemilikan(pemegang: atas, sisa: math.max(0, 1 - total));
}

/// Perubahan jumlah pemegang sebagai pecahan dari jumlah sebelumnya
/// ([jumlah] dikurangi [perubahan]). Null bila tidak bisa dihitung.
double? persenPerubahanPemegang(int? jumlah, int? perubahan) {
  if (jumlah == null || perubahan == null) return null;
  final sebelum = jumlah - perubahan;
  return sebelum > 0 ? perubahan / sebelum : null;
}

String _arah(num x) => x > 0 ? '▲' : (x < 0 ? '▼' : '◆');

/// Mis. "▲ +1.234 (+1,25%)"; tanpa persen bila tidak bisa dihitung; "-" bila
/// perubahannya tidak ada.
String teksPerubahanPemegang(int? jumlah, int? perubahan) {
  if (perubahan == null) return teksKosong;
  final persen = persenPerubahanPemegang(jumlah, perubahan);
  final dasar = '${_arah(perubahan)} ${formatTanda(perubahan, 0)}';
  return persen == null ? dasar : '$dasar (${formatPersen(persen * 100, 2)})';
}

/// Perubahan laba kuartal terbaru terhadap kuartal yang sama tahun lalu.
/// [laba] memetakan `periodeKode` (`YYYY-Qn`) ke laba bersih. Pembagi memakai
/// nilai mutlak pembanding, jadi rugi yang mengecil terbaca naik (USULAN).
/// [perubahan] null bila salah satunya tidak ada atau pembandingnya nol.
/// Null bila tidak ada kuartal sama sekali.
({String terbaru, String banding, double? perubahan, bool bandingRugi})?
yoyLaba(Map<String, double?> laba) {
  if (laba.isEmpty) return null;
  final terbaru = laba.keys.reduce((a, b) => a.compareTo(b) >= 0 ? a : b);
  final m = RegExp(r'^(\d{4})(-Q\d)$').firstMatch(terbaru);
  if (m == null) return null;
  final banding = '${int.parse(m.group(1)!) - 1}${m.group(2)}';
  final kini = laba[terbaru];
  final lalu = laba[banding];
  final bisa = adaNilai(kini) && adaNilai(lalu) && lalu != 0;
  return (
    terbaru: terbaru,
    banding: banding,
    perubahan: bisa ? (kini! - lalu!) / lalu.abs() : null,
    bandingRugi: bisa && lalu! < 0,
  );
}

/// Perubahan bulanan kepemilikan apa adanya (satuan BELUM DIPASTIKAN, P3):
/// angka dari sumber dengan paling banyak enam desimal, nol di belakang
/// dibuang.
String teksPerubahanMom(double? x) {
  if (!adaNilai(x)) return teksKosong;
  var angka = formatDesimal(x!.abs(), 6);
  angka = angka.replaceFirst(RegExp(r',?0+$'), '');
  if (!angka.contains(RegExp('[1-9]'))) return '◆ 0';
  return '${_arah(x)} ${x < 0 ? tandaMinus : '+'}$angka';
}
