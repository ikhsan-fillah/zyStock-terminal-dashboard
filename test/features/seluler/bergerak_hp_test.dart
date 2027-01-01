// M10: sisi pertama (MG3). Isi 2, 3, 5, 10% sudah diuji di
// test/features/ihsg/saham_bergerak_test.dart (fungsi yang sama).
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/saham_bergerak.dart';
import 'package:zystock/features/ihsg/teks_bergerak.dart';
import 'package:zystock/features/seluler/layar_bergerak_hp.dart';

SahamGerak saham(String kode) => SahamGerak(
  kode: kode,
  harga: 100,
  ubah: 5,
  terjauh: 5,
  waktuHarga: DateTime.utc(2026, 12, 29, 6, 38),
  tutupKemarin: 95,
);

HasilGerak hasil(int naik, int turun) => (
  naik: (
    sekarang: [for (var i = 0; i < naik; i++) saham('N$i')],
    sempat: <SahamGerak>[],
  ),
  turun: (
    sekarang: [for (var i = 0; i < turun; i++) saham('T$i')],
    sempat: <SahamGerak>[],
  ),
);

void main() {
  test('MG3: sisi pertama yang lebih banyak; sama = naik', () {
    expect(sisiPertamaGerak(hasil(0, 20)), -1);
    expect(sisiPertamaGerak(hasil(3, 1)), 1);
    expect(sisiPertamaGerak(hasil(2, 2)), 1);
  });

  test('MG5: kalimat bukan sinyal', () {
    expect(kalimatBukanSinyal, contains('bukan sinyal'));
  });
}
