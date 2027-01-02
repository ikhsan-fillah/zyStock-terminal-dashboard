// Tahap T3: data harga siang (SG1, SG3, SG6, SG10, ST2). Dijalankan di Z1.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_siang.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/harga_siang.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/harga_siang_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/utama/chart/data_chart_siang.dart';

/// Jam WIB pada Selasa 29 Des 2026.
DateTime _wib(int jam, int menit) => DateTime.utc(2026, 12, 29, jam - 7, menit);

PutaranSiang _putaran(int id) => PutaranSiang(
  id: id,
  dikirim: _wib(10, id),
  diolah: _wib(10, id),
  diminta: 2,
  berhasil: 2,
  hariIni: 2,
  gagal: 0,
  belum: const [],
  lingkup: 'semua',
);

HargaSiang _harga(String kode, double harga) => HargaSiang(
  kode: kode,
  tanggal: DateTime.utc(2026, 12, 29),
  waktuHarga: _wib(10, 0),
  buka: harga,
  tinggi: harga,
  rendah: harga,
  harga: harga,
  volume: 100,
  janggal: false,
  diambil: _wib(10, 1),
);

class _Siang implements HargaSiangRepository {
  bool tabelAda = true;
  bool galat = false;
  int id = 1;
  int baca = 0;
  int tanya = 0;
  final sesudahPotret = <DateTime>[];

  void _mungkinGalat() {
    if (galat) throw StateError('jaringan');
  }

  @override
  Future<List<PutaranSiang>?> putaranSejak(DateTime awal) async {
    _mungkinGalat();
    baca++;
    return tabelAda ? [_putaran(id)] : null;
  }

  @override
  Future<PutaranSiang?> putaranTerakhir() async {
    _mungkinGalat();
    tanya++;
    return tabelAda ? _putaran(id) : null;
  }

  @override
  Future<List<HargaSiang>> harga() async => [
    _harga('AAAA', 111),
    _harga('BBBB', 222),
  ];

  @override
  Future<List<PotretSiang>> potret(
    String kode, {
    required DateTime sesudah,
  }) async {
    _mungkinGalat();
    sesudahPotret.add(sesudah);
    final w = _wib(10, id);
    return [
      if (w.isAfter(sesudah))
        PotretSiang(
          kode: kode,
          waktuHarga: w,
          tinggi: 1,
          rendah: 1,
          harga: 1,
          volume: 1,
        ),
    ];
  }

  @override
  Future<Map<DateTime, double>> peringkat(String kode) async => const {};
}

class _Harga implements HargaRepository {
  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async => [
    for (var i = 1; i <= 28; i++)
      PriceBar(
        ticker: ticker,
        tradeDate: DateTime.utc(2026, 12, i),
        open: 100,
        high: 101,
        low: 99,
        close: 100,
        volume: 1,
      ),
  ];

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async =>
      FreshnessRow(ticker: ticker, refDate: DateTime.utc(2026, 12, 28));
}

void main() {
  late _Siang repo;
  late DateTime sekarang;

  ProviderContainer wadah() {
    final c = ProviderContainer(
      overrides: [
        hargaSiangRepositoryProvider.overrideWithValue(repo),
        hargaRepositoryProvider.overrideWithValue(_Harga()),
        sumberJamProvider.overrideWithValue(() => sekarang),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    repo = _Siang();
    sekarang = _wib(10, 5);
  });

  Future<ProviderContainer> dimuat() async {
    final c = wadah()..listen(siangProvider, (_, _) {});
    await c.read(siangProvider.notifier).muat();
    return c;
  }

  test('tabel belum ada: dimatikan, chart tetap penutupan', () async {
    repo.tabelAda = false;
    final c = await dimuat();
    expect(c.read(siangProvider).status, FreshnessStatus.dimatikan);
    c.listen(dataChartSiangProvider('AAAA'), (_, _) {});
    final l = await c.read(dataChartSiangProvider('AAAA').future);
    expect((l.adaHariIni, l.data.jumlah), (false, 28));
  });

  test('galat baca mempertahankan data dan tidak merusak chart', () async {
    final c = await dimuat();
    repo.galat = true;
    await c.read(siangProvider.notifier).muat();
    expect(c.read(siangProvider).harga, hasLength(2));
    c.listen(dataChartSiangProvider('AAAA'), (_, _) {});
    final l = await c.read(dataChartSiangProvider('AAAA').future);
    expect((l.adaHariIni, l.data.jumlah), (true, 29));
    expect(l.penutupan.jumlah, 28);
  });

  test('putaran yang sama tidak memicu baca ulang', () async {
    final c = await dimuat();
    final awal = repo.baca;
    await c.read(siangProvider.notifier).periksa();
    expect(repo.baca, awal);
    repo.id = 2;
    await c.read(siangProvider.notifier).periksa();
    expect(repo.baca, awal + 1);
  });

  test('di luar jam tidak ada permintaan', () async {
    final c = await dimuat();
    final awal = repo.tanya;
    for (final t in [
      _wib(9, 0),
      _wib(17, 0),
      DateTime.utc(2027, 1, 2, 3), // Sabtu
    ]) {
      sekarang = t;
      await c.read(siangProvider.notifier).periksa();
    }
    expect(repo.tanya, awal);
  });

  test('potret hanya mengambil yang lebih baru', () async {
    final c = await dimuat();
    c.listen(potretSiangProvider('AAAA'), (_, _) {});
    expect(await c.read(potretSiangProvider('AAAA').future), hasLength(1));
    repo.id = 2;
    await c.read(siangProvider.notifier).periksa();
    await c.pump();
    expect(await c.read(potretSiangProvider('AAAA').future), hasLength(2));
    expect(repo.sesudahPotret, [_wib(0, 0), _wib(10, 1)]);
  });

  test('ganti saham tidak memakai data saham sebelumnya', () async {
    final c = await dimuat();
    c
      ..listen(dataChartSiangProvider('AAAA'), (_, _) {})
      ..listen(dataChartSiangProvider('BBBB'), (_, _) {});
    final a = c.read(dataChartSiangProvider('AAAA').future);
    final b = c.read(dataChartSiangProvider('BBBB').future);
    expect((await a).data.bar.last.close, 111);
    expect((await b).data.bar.last.close, 222);
    expect(c.read(hargaSiangProvider('CCCC')), isNull);
  });

  test('tidak ada insert, update, delete, upsert, atau rpc', () {
    final isi = File('lib/data/repositories/harga_siang_repository_live.dart')
        .readAsStringSync();
    expect(isi, isNot(matches(r'\.(insert|update|delete|upsert|rpc)\(')));
  });
}
