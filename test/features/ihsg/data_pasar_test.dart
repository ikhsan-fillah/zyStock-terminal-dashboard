import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/features/ihsg/data_pasar.dart';
import 'package:zystock/features/ihsg/panel_status_berita_swing.dart';

NewsItem _n(String id, DateTime? t, {String? kode}) => NewsItem(
  id: id,
  url: 'https://contoh.test/$id',
  title: 'Judul $id',
  publishedAt: t,
  kodeSaham: kode,
);

void main() {
  group('beritaPasar', () {
    // Rabu 19 Nov 2026 sebagai acuan; 5 hari bursa mulai Kamis 13 Nov.
    final acuan = DateTime.utc(2026, 11, 19);
    test('hanya tanpa kode atau berlabel indeks; saham ditolak', () {
      final hasil = beritaPasar([
        _n('1', DateTime.utc(2026, 11, 19, 3)),
        _n('2', DateTime.utc(2026, 11, 19, 4), kode: '^JKSE'),
        _n('3', DateTime.utc(2026, 11, 19, 5), kode: 'BBCA'),
        _n('4', DateTime.utc(2026, 11, 19, 6), kode: ' '),
      ], acuan: acuan);
      expect([for (final b in hasil) b.id], ['4', '2', '1']);
    });

    test('terlalu lama dan tanpa waktu terbit tidak masuk', () {
      final hasil = beritaPasar([
        _n('lama', DateTime.utc(2026, 10, 1)),
        _n('tanpa', null),
      ], acuan: acuan);
      expect(hasil, isEmpty);
    });
  });

  group('swing ber-B', () {
    final acuan = DateTime.utc(2026, 11, 20);
    SwingAnalisa a(DateTime t) => SwingAnalisa(ticker: 'BBCA', tanggal: t);

    test('status: kosong, sebagian, basi, segar', () {
      expect(statusSwingB(const [], acuan), FreshnessStatus.kosong);
      expect(
        statusSwingB([(kode: 'BBCA', analisa: null)], acuan),
        FreshnessStatus.kosong,
      );
      expect(
        statusSwingB([
          (kode: 'BBCA', analisa: a(acuan)),
          (kode: 'BBRI', analisa: null),
        ], acuan),
        FreshnessStatus.sebagian,
      );
      expect(
        statusSwingB([
          (kode: 'BBCA', analisa: a(DateTime.utc(2026, 11, 18))),
        ], acuan),
        FreshnessStatus.basi,
      );
      expect(
        statusSwingB([(kode: 'BBCA', analisa: a(acuan))], acuan),
        FreshnessStatus.segar,
      );
    });

    test('umur dan zona kosong ditulis "-", bukan 0', () {
      expect(teksUmurAnalisa(acuan, null), '-');
      expect(teksUmurAnalisa(acuan, acuan), 'hari ini');
      expect(
        teksUmurAnalisa(DateTime.utc(2026, 11, 18), acuan),
        '2 hari bursa',
      );
      expect(teksZona(a(acuan)), '-');
      expect(teksRr(a(acuan)), '-');
    });

    test('kolom arah memakai arah; tanpa arah "-"', () {
      expect(teksArahSingkat(ArahSwing.naik), '▲ up trend');
      expect(teksArahSingkat(ArahSwing.sideways), '◆ sideways');
      expect(teksArahSingkat(ArahSwing.turun), '▼ down trend');
      expect(teksArahSingkat(null), '-');
    });
  });
}
