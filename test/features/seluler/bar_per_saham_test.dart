import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_bar_lama.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/seluler/cache_json.dart';
import 'package:zystock/data/seluler/lapisan_cache.dart';
import 'package:zystock/data/seluler/repositori_cache.dart';
import 'package:zystock/core/seluler/detail_saham.dart';

import 'tiruan_seluler.dart';

/// Server tiruan: [total] bar harian berurutan; menghitung baris yang dikirim.
class _Server implements HargaRepository, HargaBarLama {
  _Server(this.total);

  int total;
  int baris = 0;
  int panggilanBar = 0;
  int panggilanSebelum = 0;
  bool bisaSebelum = true;

  DateTime _t(int i) => DateTime.utc(2024, 1, 1).add(Duration(days: i));

  PriceBar _b(int i) =>
      PriceBar(ticker: 'AAAA', tradeDate: _t(i), close: 1000.0 + i);

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    panggilanBar++;
    final n = jumlah < total ? jumlah : total;
    baris += n;
    return [for (var i = total - n; i < total; i++) _b(i)];
  }

  @override
  Future<List<PriceBar>> barSebelum(
    String ticker,
    DateTime sebelum, {
    required int jumlah,
  }) async {
    panggilanSebelum++;
    final batas = sebelum.difference(_t(0)).inDays;
    final akhir = batas < total ? batas : total;
    final awal = akhir - jumlah < 0 ? 0 : akhir - jumlah;
    baris += akhir - awal;
    return [for (var i = awal; i < akhir; i++) _b(i)];
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async => null;
}

/// Server yang tidak punya kemampuan [HargaBarLama].
class _ServerBiasa implements HargaRepository {
  _ServerBiasa(this.dalam);
  final _Server dalam;

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) =>
      dalam.bar(ticker, jumlah: jumlah);

  @override
  Future<FreshnessRow?> kesegaran(String ticker) => dalam.kesegaran(ticker);
}

Iterable<File> _berkasBar(LapisanCache l) => l.cache.akar.existsSync()
    ? l.cache.akar
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.uri.pathSegments.last.startsWith('bar~7c'))
    : const [];

LapisanCache _lapisan(Object? _, {required CacheJson cache}) {
  final l = LapisanCache(cache: cache, pemilik: () => 'pengguna-uji');
  addTearDown(l.dispose);
  return l;
}

void main() {
  test('kunci cache bar: satu per saham, tanpa jumlah', () {
    expect(KunciCache.bar('BBCA'), 'bar|BBCA');
    expect(KunciCache.bar('^JKSE'), 'makro|^JKSE');
  });

  test(
    'langkah tambah 250, 500, 750: satu berkas, selisih saja yang diunduh',
    () async {
      final cache = cacheSementara(addTearDown);
      final server = _Server(1400);
      final l = _lapisan(null, cache: cache);
      final repo = HargaRepositoryCache(server, l);

      var bar = await repo.bar('AAAA', jumlah: barAwalDetail);
      await cache.tungguTulis();
      expect(bar.length, 250);
      expect(server.baris, 250);

      bar = await repo.bar('AAAA', jumlah: barAwalDetail + tambahBarDetail);
      await cache.tungguTulis();
      expect(bar.length, 500);
      // Hanya 250 bar lebih lama yang diunduh, bukan 500 lagi.
      expect(server.baris, 500);
      expect(server.panggilanSebelum, 1);

      bar = await repo.bar('AAAA', jumlah: 750);
      await cache.tungguTulis();
      expect(bar.length, 750);
      expect(server.baris, 750);
      expect(server.panggilanSebelum, 2);

      // Urut naik, tanpa tumpang tindih, sama dengan 750 bar terbaru server.
      final tanggal = [for (final b in bar) b.tradeDate];
      expect(tanggal, [...tanggal]..sort());
      expect(tanggal.toSet().length, 750);
      expect(bar.last.close, 1000.0 + 1399);
      expect(bar.first.close, 1000.0 + 1400 - 750);

      // Kunci per saham tidak bertambah per langkah.
      expect(_berkasBar(l).length, 1);
      expect(l.cache.baca('pengguna-uji', 'bar|AAAA'), isNotNull);
    },
  );

  test(
    'pilihan Maks: riwayat penuh sekali, berkas saham itu diperbarui',
    () async {
      final cache = cacheSementara(addTearDown);
      final server = _Server(1400);
      final l = _lapisan(null, cache: cache);
      final repo = HargaRepositoryCache(server, l);

      await repo.bar('AAAA', jumlah: barAwalDetail);
      await cache.tungguTulis();
      final maks = await repo.bar('AAAA', jumlah: barMaksDetail);
      await cache.tungguTulis();

      expect(maks.length, barMaksDetail);
      // 250 awal + 1.050 selisih; bukan 1.300 penuh.
      expect(server.baris, barMaksDetail);
      final disimpan = l.cache.baca('pengguna-uji', 'bar|AAAA')!.data as List;
      expect(disimpan.length, barMaksDetail);
    },
  );

  test(
    'sesi baru: pembaca kecil mendapat ekor dan simpanan tidak menyusut',
    () async {
      final cache = cacheSementara(addTearDown);
      final server = _Server(1400);
      final awal = HargaRepositoryCache(server, _lapisan(null, cache: cache));
      await awal.bar('AAAA', jumlah: 500);
      await cache.tungguTulis();

      // Dua bar baru datang di server; sesi app baru membaca 120 bar.
      server.total = 1402;
      final l = _lapisan(null, cache: cache);
      final repo = HargaRepositoryCache(server, l);
      final barisSebelum = server.baris;
      final tampil = await repo.bar('AAAA', jumlah: 120);
      expect(tampil.length, 120, reason: 'dari simpanan, ekornya');
      expect(tampil.last.close, 1000.0 + 1399, reason: 'cache dulu');

      // Penyegaran di belakang layar: hanya 120 bar terbaru diunduh, dan berkas
      // tetap 500 bar (ditambah 2 yang baru), bukan menyusut jadi 120.
      await pumpEventQueue();
      await cache.tungguTulis();
      expect(server.baris - barisSebelum, 120);
      final disimpan = cache.baca('pengguna-uji', 'bar|AAAA')!.data as List;
      expect(disimpan.length, 502);
    },
  );

  test('simpanan yang tidak bersambung dengan bar baru dibuang', () {
    PriceBar b(int i) => PriceBar(
      ticker: 'A',
      tradeDate: DateTime.utc(2026, 1, 1 + i),
      close: 1,
    );
    final lama = [b(0), b(1), b(2)];
    final baru = [b(10), b(11)];
    expect(gabungBarLama(lama, baru), baru, reason: 'ada celah');
    expect(gabungBarLama(null, baru), baru);
    expect(gabungBarLama(lama, const []), isEmpty);
    // Bersambung: tumpang tindih diganti bar baru.
    final sambung = gabungBarLama([b(0), b(1), b(2)], [b(2), b(3)]);
    expect(sambung.map((x) => x.tradeDate.day), [1, 2, 3, 4]);
  });

  test(
    'tanpa kemampuan bar lebih lama: unduh penuh, tetap satu berkas',
    () async {
      final cache = cacheSementara(addTearDown);
      final server = _Server(1400);
      final l = _lapisan(null, cache: cache);
      final repo = HargaRepositoryCache(_ServerBiasa(server), l);

      await repo.bar('AAAA', jumlah: 250);
      await cache.tungguTulis();
      final bar = await repo.bar('AAAA', jumlah: 500);
      await cache.tungguTulis();
      expect(bar.length, 500);
      expect(server.panggilanSebelum, 0);
      expect(_berkasBar(l).length, 1);
    },
  );

  test(
    'langkah tambah yang gagal: simpanan jadi cadangan, banner dipasang',
    () async {
      final cache = cacheSementara(addTearDown);
      final server = _Server(1400);
      final l = _lapisan(null, cache: cache);
      final repo = HargaRepositoryCache(server, l);
      await repo.bar('AAAA', jumlah: 250);
      await cache.tungguTulis();

      final gagal = HargaRepositoryCache(_Gagal(), l);
      final bar = await gagal.bar('AAAA', jumlah: 500);
      expect(bar.length, 250, reason: 'yang ada di simpanan');
      expect(l.offline, isTrue);
    },
  );

  test(
    'dua pembaca berdekatan (120 dan 260): simpanan tidak menyusut',
    () async {
      final cache = cacheSementara(addTearDown);
      final server = _Server(1400);
      final repo = HargaRepositoryCache(server, _lapisan(null, cache: cache));

      // Bersamaan, seperti kartu IHSG dan grafik saat tab dibuka.
      final hasil = await Future.wait([
        repo.bar('AAAA', jumlah: 260),
        repo.bar('AAAA', jumlah: 120),
      ]);
      await cache.tungguTulis();
      expect(hasil[0].length, 260);
      expect(hasil[1].length, 120);
      final disimpan = cache.baca('pengguna-uji', 'bar|AAAA')!.data as List;
      expect(disimpan.length, 260);

      // Urutan terbalik.
      final cache2 = cacheSementara(addTearDown);
      final repo2 = HargaRepositoryCache(server, _lapisan(null, cache: cache2));
      await Future.wait([
        repo2.bar('AAAA', jumlah: 120),
        repo2.bar('AAAA', jumlah: 260),
      ]);
      await cache2.tungguTulis();
      expect(
        (cache2.baca('pengguna-uji', 'bar|AAAA')!.data as List).length,
        260,
      );
    },
  );

  test('riwayat pendek (habis): tidak minta bar lebih lama berulang', () async {
    final cache = cacheSementara(addTearDown);
    final server = _Server(80);
    final repo = HargaRepositoryCache(server, _lapisan(null, cache: cache));

    expect((await repo.bar('AAAA', jumlah: 250)).length, 80);
    await cache.tungguTulis();
    expect((await repo.bar('AAAA', jumlah: 500)).length, 80);
    expect((await repo.bar('AAAA', jumlah: 750)).length, 80);
    expect(server.panggilanSebelum, 0, reason: 'sudah diketahui habis');
  });
}

class _Gagal implements HargaRepository, HargaBarLama {
  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) =>
      Future.error(const SocketException('putus'));

  @override
  Future<List<PriceBar>> barSebelum(
    String ticker,
    DateTime sebelum, {
    required int jumlah,
  }) => Future.error(const SocketException('putus'));

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async => null;
}
