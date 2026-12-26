/// G10. Hitungan donat hasil di Jurnal HP (DN1 sampai DN5). Dart murni.
library;

import 'dart:math' as math;

import '../swing/jurnal/ringkasan_jurnal.dart';

/// Kelompok hasil, searah jarum jam mulai dari atas (DN2).
enum IrisDonat {
  /// TP1 atau TP2.
  tpKena('TP kena'),

  /// Stop loss.
  slKena('SL kena'),

  /// Batal sebelum entry.
  batal('Batal'),

  /// Terlewat.
  terlewat('Terlewat'),

  /// Kedaluwarsa.
  kedaluwarsa('Kedaluwarsa'),

  /// Ambigu (USULAN DN2: tidak ada di kanvas, tanpanya jumlah tidak cocok).
  ambigu('Ambigu');

  const IrisDonat(this.nama);

  /// Nama di legenda.
  final String nama;
}

/// Satu irisan. Sudut dalam derajat, −90 = atas, searah jarum jam.
typedef Irisan = ({
  IrisDonat jenis,
  int jumlah,
  double dari,
  double sampai,
  int persen,
});

/// Selalu satu per [IrisDonat] (yang nol dari = sampai); kosong bila belum ada
/// analisa selesai.
List<Irisan> irisanDonat(RingkasanJurnal r) {
  final jumlah = {
    IrisDonat.tpKena: r.menang,
    IrisDonat.slKena: r.sl,
    IrisDonat.batal: r.batal,
    IrisDonat.terlewat: r.terlewat,
    IrisDonat.kedaluwarsa: r.kedaluwarsa,
    IrisDonat.ambigu: r.ambigu,
  };
  final total = jumlah.values.fold(0, (a, b) => a + b);
  if (total == 0) return const [];
  var lewat = 0;
  return [
    for (final j in IrisDonat.values)
      (
        jenis: j,
        jumlah: jumlah[j]!,
        dari: -90 + 360 * lewat / total,
        sampai: -90 + 360 * (lewat += jumlah[j]!) / total,
        persen: (100 * jumlah[j]! / total).round(),
      ),
  ];
}

/// DN4: irisan di bawah jari, [dx] dan [dy] dari pusat donat selebar [lebar].
/// Null bila terlalu dekat pusat.
int? irisDiSudut(List<Irisan> iris, double dx, double dy, double lebar) {
  if (math.sqrt(dx * dx + dy * dy) < lebar * 0.16) return null;
  var sudut = math.atan2(dy, dx) * 180 / math.pi;
  if (sudut < -90) sudut += 360;
  for (final (i, s) in iris.indexed) {
    if (sudut >= s.dari && sudut < s.sampai) return i;
  }
  return null;
}

/// Pilihan yang berlaku: [pilihan] bila irisannya berisi, selain itu irisan
/// berisi yang pertama.
int? pilihanSah(List<Irisan> iris, int? pilihan) {
  if (pilihan != null && pilihan < iris.length && iris[pilihan].jumlah > 0) {
    return pilihan;
  }
  final i = iris.indexWhere((s) => s.jumlah > 0);
  return i < 0 ? null : i;
}
