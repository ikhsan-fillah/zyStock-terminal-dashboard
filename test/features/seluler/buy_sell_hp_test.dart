// M8: pembagian calon (MH3, MH6) dan teks Cara membaca (MJ2, MJ3).
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/buy_sell/indikator_buy_sell.dart';
import 'package:zystock/core/buy_sell/tabel_peluang.dart';
import 'package:zystock/data/models/catatan_maju.dart';
import 'package:zystock/data/models/harga_siang.dart';
import 'package:zystock/features/seluler/layar_penjelasan_buy_sell_hp.dart';
import 'package:zystock/features/seluler/panel_calon_hp.dart';

CalonHarian calon(String kode, SisiTitik sisi, int persen) => CalonHarian(
  kode: kode,
  sisi: sisi,
  tanggalTitik: DateTime.utc(2026, 12, 20),
  tanggal: DateTime.utc(2026, 12, 28),
  hargaTitik: 100,
  tutup: 110,
  umur: 3,
  persen: persen,
  titikSaham: 10,
  titikBertahan: 6,
  cek: const CekCalon(stoch: true, candle: null, macd: false),
  harian: const [],
);

void main() {
  test('MH6: tanpa harga siang semuanya masih ada, urut potensi', () {
    final s = susunCalon(
      [calon('AAAA', SisiTitik.buy, 40), calon('BBBB', SisiTitik.sell, 90)],
      harga: (_) => null,
      potret: (_) => const <PotretSiang>[],
    );
    expect([for (final c in s.ada) c.kode], ['BBBB', 'AAAA']);
    expect(s.gugur, isEmpty);
    expect(s.keadaan, isEmpty);
  });

  test('MJ2: Saham terkuat tanpa Asal persen', () {
    expect(bagianBaca(terkuat: false), BagianBaca.values);
    expect(bagianBaca(terkuat: true), isNot(contains(BagianBaca.asal)));
  });

  test('MJ3: angka kotak dari tabel peluang', () {
    expect(persenKotak(1, 0), 26);
    expect(persenKotak(2, 2), 60);
    expect(persenKotak(9, 5), 100);
  });
}
