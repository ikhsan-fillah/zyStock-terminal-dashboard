/// Broker flow: sumbu kiri (net kumulatif) dan kanan (harga) yang sejajar (D2).
/// Murni Dart. USULAN sesuai dokumen implementasi-tab-broker bagian 5.8.
///
/// Kedua sumbu punya jumlah selang yang sama, jadi tiap tanda kanan jatuh pada
/// garis bantu yang sama dengan tanda kiri.
library;

import 'dart:math' as math;

import '../../chart/peta_koordinat.dart';

/// Toleransi galat pembulatan biner.
const double _eps = 1e-9;

/// Banyak selang yang dituju sumbu kiri.
const int _selangTujuan = 6;

/// Angka bulat terkecil berbentuk 1, 2, 5, atau 10 x 10^n yang tidak kurang
/// dari [x]. Tidak pernah di bawah 1 (lot dan rupiah bilangan bulat; USULAN).
double langkahBulat(double x) {
  if (!x.isFinite || x <= 1) return 1;
  var dasar = 1.0;
  while (dasar * 10 < x * (1 - _eps)) {
    dasar *= 10;
  }
  for (final m in const [1, 2, 5]) {
    if (m * dasar >= x * (1 - _eps)) return m * dasar;
  }
  return 10 * dasar;
}

/// Satu sumbu: [selang] selang selebar [langkah] mulai dari [terendah].
class SumbuFlow {
  /// Membuat sumbu.
  const SumbuFlow({
    required this.terendah,
    required this.langkah,
    required this.selang,
  });

  /// Nilai di dasar.
  final double terendah;

  /// Jarak antartanda.
  final double langkah;

  /// Banyak selang (K).
  final int selang;

  /// Nilai di puncak.
  double get tertinggi => terendah + selang * langkah;

  /// Nilai tiap tanda, dari dasar ke puncak.
  List<double> get tanda => [
    for (var k = 0; k <= selang; k++) terendah + k * langkah,
  ];

  /// Peta nilai ke koordinat y pada area plot.
  PetaHarga peta({required double atas, required double tinggi}) => PetaHarga(
    atas: atas,
    tinggi: tinggi,
    tertinggi: tertinggi,
    terendah: terendah,
  );

  @override
  bool operator ==(Object other) =>
      other is SumbuFlow &&
      other.terendah == terendah &&
      other.langkah == langkah &&
      other.selang == selang;

  @override
  int get hashCode => Object.hash(terendah, langkah, selang);

  @override
  String toString() => 'SumbuFlow($terendah + $selang x $langkah)';
}

/// Sumbu kiri dari semua nilai kumulatif garis yang tampil. Nol selalu termasuk
/// dan selalu jatuh tepat pada satu tanda. Rentang diberi jarak 6% di kedua
/// ujung. Tanpa nilai selain nol: -1 sampai 1 (USULAN).
SumbuFlow sumbuNet(Iterable<double?> nilai) {
  var lo = 0.0, hi = 0.0;
  for (final v in nilai) {
    if (v == null || !v.isFinite) continue;
    lo = math.min(lo, v);
    hi = math.max(hi, v);
  }
  if (hi == lo) {
    return const SumbuFlow(terendah: -1, langkah: 1, selang: 2);
  }
  final jarak = (hi - lo) * 0.06;
  lo -= jarak;
  hi += jarak;
  final langkah = langkahBulat((hi - lo) / _selangTujuan);
  final dasar = (lo / langkah + _eps).floorToDouble() * langkah;
  final puncak = (hi / langkah - _eps).ceilToDouble() * langkah;
  final selang = math.max(2, ((puncak - dasar) / langkah).round());
  return SumbuFlow(terendah: dasar, langkah: langkah, selang: selang);
}

/// Sumbu kanan (harga) dengan [selang] yang sama dengan sumbu kiri. [hMin] dan
/// [hMax] adalah harga terendah dan tertinggi pada rentang.
///
/// PERLU DICEK (Q11): tanda belum dibulatkan ke tick IDX.
SumbuFlow sumbuHarga({
  required double hMin,
  required double hMax,
  required int selang,
}) {
  var lo = hMin, hi = hMax;
  if (hi <= lo) {
    // Satu harga saja: beri ruang di kedua sisi.
    lo -= 1;
    hi += 1;
  }
  var langkah = langkahBulat((hi - lo) / selang);
  while (true) {
    final dasar = (lo / langkah + _eps).floorToDouble() * langkah;
    if (dasar + selang * langkah >= hi - _eps) {
      return SumbuFlow(terendah: dasar, langkah: langkah, selang: selang);
    }
    // Langkah bulat berikutnya: 1, 2, 5, 10, 20, ...
    langkah = langkahBulat(langkah * 1.5);
  }
}
