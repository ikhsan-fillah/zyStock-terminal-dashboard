import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/perintah_service.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/saham_terpilih.dart';

import 'fake_harga.dart';

ProviderContainer _wadah() {
  final w = ProviderContainer(overrides: [
    hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
  ]);
  addTearDown(w.dispose);
  return w;
}

void main() {
  test('saham terpilih awalnya IHSG', () {
    expect(_wadah().read(sahamTerpilihProvider), kodeIhsgYahoo);
  });

  test('KODE: memilih saham dan membuka Detail saham', () async {
    final w = _wadah();
    final hasil = await w.read(perintahServiceProvider).jalankan('bbca');
    expect(hasil, isA<PerintahBerhasil>());
    expect((hasil as PerintahBerhasil).rute, rutDetail);
    expect(w.read(sahamTerpilihProvider), 'BBCA');
  });

  test('TEKNIKAL membuka tab Teknikal tanpa mengubah saham terpilih', () async {
    final w = _wadah();
    final layanan = w.read(perintahServiceProvider);
    await layanan.jalankan('BBCA');
    final hasil = await layanan.jalankan('teknikal');
    expect((hasil as PerintahBerhasil).rute, rutTeknikal);
    expect(w.read(sahamTerpilihProvider), 'BBCA');
    final salah = await layanan.jalankan('TEKNIKAL BBCA');
    expect(salah, isA<PerintahGagal>());
  });

  test('DETAIL, SWING, NEWS membuka halaman terkait dengan saham itu', () async {
    final w = _wadah();
    final layanan = w.read(perintahServiceProvider);
    expect(((await layanan.jalankan('DETAIL BBCA')) as PerintahBerhasil).rute,
        rutDetail);
    expect(((await layanan.jalankan('SWING TLKM')) as PerintahBerhasil).rute,
        rutSwing);
    expect(((await layanan.jalankan('NEWS ASII')) as PerintahBerhasil).rute,
        rutBerita);
    expect(w.read(sahamTerpilihProvider), 'ASII');
  });

  test('DETAIL IHSG ditolak: IHSG indeks, hanya di tab IHSG', () async {
    final w = _wadah();
    final layanan = w.read(perintahServiceProvider);
    for (final m in ['DETAIL IHSG', 'detail ^JKSE']) {
      final hasil = await layanan.jalankan(m);
      expect(hasil, isA<PerintahGagal>(), reason: m);
      expect((hasil as PerintahGagal).pesan, pesanDetailHanyaSaham);
    }
    // Saham terpilih tidak berubah, dan IHSG biasa tetap bisa dipilih.
    expect(w.read(sahamTerpilihProvider), kodeIhsgYahoo);
    expect(((await layanan.jalankan('IHSG')) as PerintahBerhasil).rute, rutIhsg);
  });

  test('IHSG dipilih tanpa memeriksa data', () async {
    final w = _wadah();
    await w.read(perintahServiceProvider).jalankan('BBCA');
    final hasil = await w.read(perintahServiceProvider).jalankan('IHSG');
    expect((hasil as PerintahBerhasil).rute, rutIhsg);
    expect(w.read(sahamTerpilihProvider), kodeIhsgYahoo);
  });

  test('kode valid tanpa data harga: pesanTidakAdaData, pilihan tidak berubah',
      () async {
    final w = _wadah();
    final hasil = await w.read(perintahServiceProvider).jalankan('ZZZZ');
    expect(hasil, isA<PerintahGagal>());
    expect((hasil as PerintahGagal).pesan,
        'ZZZZ belum ada datanya di zyStock (harus ada dari Yahoo).');
    expect(w.read(sahamTerpilihProvider), kodeIhsgYahoo);
  });

  test('kode tidak valid: "Kode IDX harus 4 huruf."', () async {
    final w = _wadah();
    final hasil = await w.read(perintahServiceProvider).jalankan('abc');
    expect((hasil as PerintahGagal).pesan, 'Kode IDX harus 4 huruf.');
  });

  test('galat jaringan saat memeriksa data: pesan umum, tanpa detail', () async {
    final w = _wadah();
    final hasil = await w.read(perintahServiceProvider).jalankan('ERRR');
    expect((hasil as PerintahGagal).pesan, pesanGagalMemeriksaData);
    expect(hasil.pesan, isNot(contains('jaringan putus')));
    expect(w.read(sahamTerpilihProvider), kodeIhsgYahoo);
  });

  test('masukan kosong tidak melakukan apa-apa', () async {
    final w = _wadah();
    final hasil = await w.read(perintahServiceProvider).jalankan('  ');
    expect((hasil as PerintahBerhasil).rute, isNull);
  });
}
