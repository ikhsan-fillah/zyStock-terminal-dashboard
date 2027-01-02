/// Data uji tab Jenuh bawah: bar nyata dari `test/fixtures/jenuh_bawah/` dan
/// repositori harga tiruan.
library;

import 'dart:convert';
import 'dart:io';

import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';

/// Bar satu saham contoh (ADRO, BBRI, BMRI, BTPS, GOTO), terlama dulu.
List<PriceBar> barContoh(String kode) {
  final isi = jsonDecode(
    File('test/fixtures/jenuh_bawah/$kode.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return [
    for (final b in (isi['bar'] as List).cast<List<dynamic>>())
      PriceBar(
        ticker: kode,
        tradeDate: DateTime.parse('${b[0]}T00:00:00Z'),
        open: (b[1] as num?)?.toDouble(),
        high: (b[2] as num?)?.toDouble(),
        low: (b[3] as num?)?.toDouble(),
        close: (b[4] as num?)?.toDouble(),
        volume: (b[5] as num?)?.toInt(),
        source: 'contoh',
      ),
  ];
}

/// Potongan bar [kode] yang bar terakhirnya berkondisi [kondisi] (yang paling
/// baru). [umur] membatasi umur kondisinya.
List<PriceBar> barBerakhir(String kode, KondisiJenuh? kondisi, {int? umur}) {
  final semua = barContoh(kode);
  final hari = hitungJenuhBawah(semua).hari;
  for (var i = hari.length - 1; i >= 0; i--) {
    if (hari[i].kondisi == kondisi &&
        (umur == null || hari[i].umurBar == umur)) {
      return semua.sublist(0, semua.length - (hari.length - 1 - i));
    }
  }
  throw StateError('$kode tidak punya hari $kondisi');
}

/// IHSG buatan: 20 bar di [dasar] lalu satu bar di [kini].
List<PriceBar> barIhsg({double dasar = 7000, double kini = 7100}) => [
  for (var i = 0; i < 21; i++)
    PriceBar(
      ticker: '^JKSE',
      tradeDate: DateTime.utc(2026, 11, 1).add(Duration(days: i)),
      open: i < 20 ? dasar : kini,
      high: i < 20 ? dasar : kini,
      low: i < 20 ? dasar : kini,
      close: i < 20 ? dasar : kini,
    ),
];

/// Repositori harga dengan bar per kode dari [isi]; kode lain memakai data
/// contoh. Kode di [gagal] melempar galat.
class HargaJenuh implements HargaRepository {
  HargaJenuh(this.isi, {this.gagal = const {}});

  final Map<String, List<PriceBar>> isi;
  Set<String> gagal;

  static const _contoh = HargaRepositoryContoh();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    if (gagal.contains(ticker)) throw StateError('jaringan putus');
    final b = isi[ticker];
    if (b == null) return _contoh.bar(ticker, jumlah: jumlah);
    return b.length > jumlah ? b.sublist(b.length - jumlah) : b;
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) => _contoh.kesegaran(ticker);
}
