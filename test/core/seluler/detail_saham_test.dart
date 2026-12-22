import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/rentang_chart.dart';
import 'package:zystock/core/seluler/detail_saham.dart';
import 'package:zystock/core/seluler/ringkasan_malam.dart';
import 'package:zystock/core/swing/istilah_swing.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/chart/scene_chart.dart';

void main() {
  group('jendela chart', () {
    test('awal 60 candle pada bar terbaru', () {
      expect(const JendelaChart(), const JendelaChart(lebar: 60, geser: 0));
    });

    test('geser dijepit pada ujung data', () {
      const j = JendelaChart();
      expect(j.geserSebanyak(10, 250).geser, 10);
      expect(j.geserSebanyak(-10, 250).geser, 0);
      expect(j.geserSebanyak(1000, 250).geser, 190);
      expect(j.geserSebanyak(5, 40).geser, 0);
    });

    test('cubit mempertahankan candle di titik cubit dan dibatasi', () {
      const j = JendelaChart(lebar: 60, geser: 40);
      // Titik di tepi kanan: ujung kanan tidak bergerak.
      expect(
        j.cubit(2, posisi: 1, total: 250),
        const JendelaChart(lebar: 30, geser: 40),
      );
      // Titik di tepi kiri: ujung kiri tidak bergerak.
      expect(
        j.cubit(2, posisi: 0, total: 250),
        const JendelaChart(lebar: 30, geser: 70),
      );
      expect(j.cubit(100, posisi: 1, total: 250).lebar, lebarJendelaMin);
      expect(j.cubit(0.001, posisi: 1, total: 900).lebar, lebarJendelaMaks);
      expect(j.cubit(0, posisi: 1, total: 250), j);
    });

    test('muat bar lama hanya dekat ujung kiri dan bila masih ada', () {
      bool perlu(int geser, {int diterima = 250, int diminta = 250}) =>
          perluBarLama(
            JendelaChart(geser: geser),
            terisi: diterima,
            diterima: diterima,
            diminta: diminta,
          );
      expect(perlu(0), isFalse);
      expect(perlu(180), isTrue);
      expect(perlu(180, diterima: 200), isFalse, reason: 'riwayat habis');
      expect(
        perlu(1230, diterima: 1300, diminta: barMaksDetail),
        isFalse,
        reason: 'sudah batas',
      );
    });
  });

  test('label tepi kanan tidak bertumpuk dan tetap di dalam area', () {
    final y = susunLabel(
      [50, 52, 51, 199, 200],
      tinggi: 16,
      atas: 0,
      bawah: 200,
    );
    final urut = [...y]..sort();
    for (var i = 1; i < urut.length; i++) {
      expect(urut[i] - urut[i - 1], greaterThanOrEqualTo(16 - 1e-9));
    }
    expect(urut.first, greaterThanOrEqualTo(8));
    expect(urut.last, lessThanOrEqualTo(192));
    expect(y[0], lessThan(y[2]));
  });

  test('volume lembar menjadi lot; nol ditulis 0, tidak ada ditulis -', () {
    expect(teksVolumeLot(120000000), '1,2 jt lot');
    expect(teksVolumeLot(150), '1 lot');
    expect(teksVolumeLot(0), '0 lot');
    expect(teksVolumeLot(null), '-');
  });

  test('ringkasan pembaca layar', () {
    expect(
      ringkasanPembacaLayar(
        label: 'BBCA',
        harga: '9.450',
        persen: 1.2,
        tanggal: '5 Des',
      ),
      'BBCA, tutup 9.450, naik 1,20 persen, data 5 Des',
    );
    expect(
      ringkasanPembacaLayar(
        label: 'BBCA',
        harga: '-',
        persen: null,
        tanggal: '-',
      ),
      'BBCA, harga tidak ada data, perubahan tidak ada data, '
      'tanggal tidak ada data',
    );
  });

  test('strip swing: judul dan jarak ke level', () {
    expect(
      judulStripSwing(ArahSwing.naik, StatusSentuh.entryTersentuh),
      'Up trend, entry',
    );
    expect(
      judulStripSwing(ArahSwing.turun, StatusSentuh.tp1Tersentuh),
      'Down trend, TP1',
    );
    expect(judulStripSwing(null, null), 'Arah -, belum dievaluasi');
    expect(
      keteranganStripSwing(
        const AnalisaPantau(
          id: 'a',
          kode: 'BBCA',
          status: StatusSentuh.entryTersentuh,
          tutup: 9250,
          sl: 8150,
          tp1: 9400,
          tp2: 9800,
        ),
      ),
      'Tinggal 1,6% lagi ke TP1 9.400',
    );
    expect(
      keteranganStripSwing(
        const AnalisaPantau(
          id: 'a',
          kode: 'BBCA',
          status: StatusSentuh.terlewat,
        ),
      ),
      'Perlu keputusan',
    );
    expect(
      keteranganStripSwing(const AnalisaPantau(id: 'a', kode: 'BBCA')),
      '-',
    );
  });

  group('SceneChart untuk HP', () {
    late DataChart data;
    setUpAll(() async {
      final bar = await const HargaRepositoryContoh().bar('BBCA', jumlah: 250);
      data = DataChart.dari('BBCA', bar);
    });

    SceneChart scene({int geser = 0, List<double> ikut = const []}) =>
        SceneChart.buat(
          data: data,
          rentang: RentangChart.h60,
          konfig: const KonfigChart(),
          ukuran: const Size(400, 300),
          jumlahBar: 60,
          geser: geser,
          ikutRentang: ikut,
        );

    test('geser memotong bar terbaru, peta tetap konsisten', () {
      final s = scene(geser: 30);
      expect(s.jumlah, 60);
      expect(s.global(s.jumlah - 1), data.jumlah - 31);
      for (var i = 0; i < s.jumlah; i++) {
        expect(s.petaX.indeksDariX(s.petaX.xTengah(i)), i);
      }
    });

    test('tanpa parameter baru hasilnya sama dengan sebelumnya', () {
      expect(scene(), scene(geser: 0, ikut: const []));
      expect(scene().awal, data.jumlah - 60);
    });

    test('level tambahan masuk rentang harga', () {
      final jauh = scene().petaHarga.tertinggi * 2;
      final s = scene(ikut: [jauh]);
      expect(s.petaHarga.tertinggi, greaterThanOrEqualTo(jauh));
      expect(s, isNot(scene()), reason: 'harus digambar ulang');
    });
  });
}
