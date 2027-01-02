import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/core/seluler/riwayat_cari.dart';
import 'package:zystock/core/seluler/waktu_wib.dart';
import 'package:zystock/data/seluler/cache_json.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';

import 'tiruan_seluler.dart';

final DateTime _waktu = DateTime.utc(2026, 12, 4, 13, 14);

bool _tulis(CacheJson c, Object? data, {String pemilik = 'a', String? kunci}) =>
    c.tulis(
      pemilik,
      kunci ?? 'bar|^JKSE|120',
      data,
      diambilPada: _waktu,
      generasi: c.generasi,
    );

File _satuBerkas(CacheJson c) =>
    c.akar.listSync(recursive: true).whereType<File>().single;

void main() {
  group('pengaturan', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('kunci di luar daftar ditolak', () async {
      final p = await PengaturanSeluler.buka();
      await expectLater(
        p.simpan.setString('seluler.token', 'x'),
        throwsArgumentError,
      );
      expect(() => p.simpan.getString('zoom_tampilan'), throwsArgumentError);
    });

    test('semua kunci berawalan "seluler." dan tidak menyimpan tab', () {
      expect(
        KunciPengaturan.semua.every((k) => k.startsWith('seluler.')),
        isTrue,
      );
      expect(KunciPengaturan.semua.any((k) => k.contains('tab')), isFalse);
    });

    test(
      'saham terakhir: hanya kode saham, dibaca lagi setelah dibuka',
      () async {
        final p = await PengaturanSeluler.buka();
        expect(p.sahamTerakhir, isNull);

        await p.simpanSahamTerakhir('^JKSE');
        await p.simpanSahamTerakhir('bukan kode');
        expect(p.sahamTerakhir, isNull);

        await p.simpanSahamTerakhir('BBCA');
        expect((await PengaturanSeluler.buka()).sahamTerakhir, 'BBCA');
      },
    );
  });

  group('riwayat Cari', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test(
      'disimpan dan dibaca lagi setelah dibuka; kosong menghapus kunci',
      () async {
        final p = await PengaturanSeluler.buka();
        expect(p.riwayatCari.kosong, isTrue);

        final r = const RiwayatCari()
            .tambah('BBCA', DateTime.utc(2026, 12, 11, 9))
            .tambah('CUAN', DateTime.utc(2026, 12, 11, 10));
        await p.simpanRiwayatCari(r);
        expect((await PengaturanSeluler.buka()).riwayatCari.kode, [
          'CUAN',
          'BBCA',
        ]);

        await p.simpanRiwayatCari(const RiwayatCari());
        expect((await PengaturanSeluler.buka()).riwayatCari.kosong, isTrue);
        expect(p.simpan.getString(KunciPengaturan.riwayatCari), isNull);
      },
    );

    test('isi simpanan rusak dibaca kosong', () async {
      final p = await PengaturanSeluler.buka();
      await p.simpan.setString(KunciPengaturan.riwayatCari, '{rusak');
      expect(p.riwayatCari.kosong, isTrue);
    });
  });

  group('cache JSON', () {
    test('simpan lalu baca; amplop berisi versi dan waktu UTC', () {
      final c = cacheSementara(addTearDown);
      expect(_tulis(c, [1, 2]), isTrue);

      final entri = c.baca('a', 'bar|^JKSE|120')!;
      expect(entri.data, [1, 2]);
      expect(entri.diambilPada, _waktu);
      expect(entri.diambilPada.isUtc, isTrue);

      final amplop = jsonDecode(_satuBerkas(c).readAsStringSync()) as Map;
      expect(amplop.keys, {'versi', 'kunci', 'diambilPada', 'data'});
      expect(amplop['diambilPada'], '2026-12-04T13:14:00.000Z');
      // Tulis atomik: tidak ada berkas sementara tersisa.
      expect(_satuBerkas(c).path.endsWith('.json'), isTrue);
    });

    test('menimpa berkas yang sudah ada', () {
      final c = cacheSementara(addTearDown);
      _tulis(c, 'lama');
      _tulis(c, 'baru');
      expect(c.baca('a', 'bar|^JKSE|120')!.data, 'baru');
    });

    test('data null yang tersimpan berbeda dari tidak ada', () {
      final c = cacheSementara(addTearDown);
      _tulis(c, null);
      expect(c.baca('a', 'bar|^JKSE|120'), isNotNull);
      expect(c.baca('a', 'kesegaran|XXXX'), isNull);
    });

    test('berkas rusak dan versi lain dianggap tidak ada', () {
      final c = cacheSementara(addTearDown);
      _tulis(c, 'x');
      final berkas = _satuBerkas(c);
      final asli = berkas.readAsStringSync();

      for (final rusak in [
        '',
        '{"versi":1,',
        '[1,2,3]',
        asli.replaceFirst('"versi":1', '"versi":0'),
        asli.replaceFirst('2026-12-04T13:14:00.000Z', 'kemarin'),
        asli.replaceFirst('"kunci":"bar|^JKSE|120"', '"kunci":"lain"'),
      ]) {
        berkas.writeAsStringSync(rusak);
        expect(c.baca('a', 'bar|^JKSE|120'), isNull, reason: rusak);
      }
      berkas.writeAsBytesSync([0xff, 0xfe, 0x00]);
      expect(c.baca('a', 'bar|^JKSE|120'), isNull);
    });

    test('dipisah per pemilik, dan nama berkas tidak bertabrakan', () {
      final c = cacheSementara(addTearDown);
      _tulis(c, 'milik a');
      expect(c.baca('b', 'bar|^JKSE|120'), isNull);

      expect(CacheJson.namaAman('a|b'), isNot(CacheJson.namaAman('a~7cb')));
      expect(CacheJson.namaAman('../x'), isNot(contains('/')));
    });

    test('hapusSemua mengosongkan dan membatalkan tulisan yang tertunda', () {
      final c = cacheSementara(addTearDown);
      _tulis(c, 'x');
      final generasiLama = c.generasi;

      c.hapusSemua();
      expect(c.akar.existsSync(), isFalse);
      final ditulis = c.tulis(
        'a',
        'bar|^JKSE|120',
        'terlambat',
        diambilPada: _waktu,
        generasi: generasiLama,
      );
      expect(ditulis, isFalse);
      expect(isiSemuaCache(c), isEmpty);
      // Induk folder cache tidak ikut dihapus.
      expect(c.akar.parent.existsSync(), isTrue);
    });

    test('pangkas menghitung saham, bukan berkas', () {
      final c = cacheSementara(addTearDown);
      for (final (i, kunci) in [
        'bar|AAAA|120',
        'bar|AAAA|250',
        'bar|BBBB|120',
        'bar|BBBB|500',
      ].indexed) {
        _tulis(c, i, kunci: kunci);
        final berkas = c.akar
            .listSync(recursive: true)
            .whereType<File>()
            .firstWhere((f) => f.path.contains(CacheJson.namaAman(kunci)));
        berkas.setLastModifiedSync(DateTime(2026, 12, i + 1));
      }

      c.pangkas('a', awalan: 'bar|', maks: 1);
      expect(c.baca('a', 'bar|AAAA|120'), isNull);
      expect(c.baca('a', 'bar|AAAA|250'), isNull);
      expect(c.baca('a', 'bar|BBBB|120'), isNotNull);
      expect(c.baca('a', 'bar|BBBB|500'), isNotNull);
    });

    test('pangkas menyisakan berkas terbaru dengan awalan yang sama', () {
      final c = cacheSementara(addTearDown);
      for (var i = 0; i < 4; i++) {
        _tulis(c, i, kunci: 'bar|AAA$i|120');
        final berkas = c.akar
            .listSync(recursive: true)
            .whereType<File>()
            .firstWhere((f) => f.path.contains('AAA$i'));
        berkas.setLastModifiedSync(DateTime(2026, 12, i + 1));
      }
      _tulis(c, 'w', kunci: 'watchlist|aktif');

      c.pangkas('a', awalan: 'bar|', maks: 2);
      expect(c.baca('a', 'bar|AAA0|120'), isNull);
      expect(c.baca('a', 'bar|AAA1|120'), isNull);
      expect(c.baca('a', 'bar|AAA2|120'), isNotNull);
      expect(c.baca('a', 'bar|AAA3|120'), isNotNull);
      expect(c.baca('a', 'watchlist|aktif'), isNotNull);
    });
  });

  group('waktu WIB', () {
    test('melewati tengah malam UTC: tanggal dan jam ikut WIB', () {
      // 4 Des 18.30 UTC = 5 Des 01.30 WIB.
      final t = DateTime.utc(2026, 12, 4, 18, 30);
      expect(jamWib(t), '01.30');
      expect(tanggalJamWib(t), '5 Des 01.30');
    });

    test('tidak bergantung zona HP', () {
      final t = DateTime.utc(2026, 12, 4, 13, 14);
      expect(tanggalJamWib(t.toLocal()), '4 Des 20.14');
    });

    test('pergantian tahun', () {
      expect(tanggalJamWib(DateTime.utc(2026, 12, 31, 17, 5)), '1 Jan 00.05');
    });

    test('tanggal bursa tidak digeser', () {
      expect(tanggalBursaPanjang(jumat), 'Jumat, 4 Des 2026');
    });
  });
}
