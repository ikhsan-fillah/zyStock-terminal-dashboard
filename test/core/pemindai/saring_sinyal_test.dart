// DD43: saringan Sinyal naik dan Sinyal turun.
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';

BarisPemindai _b(String kode, SinyalSaham? s) =>
    BarisPemindai(kode: kode, sinyal: s);

void main() {
  final semua = [
    _b('AAAA', const SinyalSaham(label: LabelSinyal.naik, skor: 4, maks: 6)),
    _b('BBBB', const SinyalSaham(label: LabelSinyal.turun, skor: -4, maks: 6)),
    _b('CCCC', const SinyalSaham(label: LabelSinyal.netral, skor: 0, maks: 6)),
    _b('DDDD', null),
    // Label tanpa skor: belum terhitung, tidak ikut.
    _b('EEEE', const SinyalSaham(label: LabelSinyal.naik)),
  ];

  List<String> kode(FilterPemindai f) => [
    for (final b in saringDanUrut(
      semua,
      filter: f,
      urutan: const UrutanPemindai(KolomPemindai.kode, naik: true),
    ))
      b.kode,
  ];

  test('Sinyal naik dan turun hanya yang terhitung', () {
    expect(kode(FilterPemindai.sinyalNaik), ['AAAA']);
    expect(kode(FilterPemindai.sinyalTurun), ['BBBB']);
  });
}
