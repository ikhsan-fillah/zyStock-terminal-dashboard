/// SG10. Lapisan siang untuk chart Detail: bar penutupan ditambah bar hari ini.
/// Provider penutupan yang lama tidak diubah.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bersama/data_siang.dart';
import '../../../core/buy_sell/siang.dart';
import '../../../data/models/freshness_row.dart';
import '../data_utama.dart';
import 'data_chart.dart';

class LapisanSiang {
  const LapisanSiang({
    required this.data,
    required this.penutupan,
    required this.adaHariIni,
  });

  /// Yang digambar.
  final DataChart data;

  /// Tanpa bar hari ini dan tanpa bar yang belum selesai (SG4). Dipakai S/R,
  /// Fibo, Gap, Jenuh bawah, dan semua hitungan penutupan.
  final DataChart penutupan;

  final bool adaHariIni;
}

final dataChartSiangProvider = FutureProvider.family<LapisanSiang, String>((
  ref,
  kode,
) async {
  final muatBar = ref.watch(dataChartProvider(kode).future);
  final muatSegar = ref.watch(kesegaranProvider(kode).future);
  final (harga, status, hariIni) = ref.watch(
    siangProvider.select((s) => (s.harga[kode], s.status, s.hariIni)),
  );
  final penuh = await muatBar;
  FreshnessRow? segar;
  try {
    segar = await muatSegar;
  } on Object {
    // Tanpa ref_date: tidak ada bar hari ini.
  }
  final g = gabungBarSiang(
    bar: penuh.bar,
    refDate: segar?.refDate,
    harga: harga,
    hariIni: hariIni,
    status: status,
  );
  final penutupan = g.penutupan.length == penuh.jumlah
      ? penuh
      : DataChart.dari(kode, g.penutupan);
  return LapisanSiang(
    data: g.adaHariIni
        ? DataChart.dari(kode, g.semua, adaHariIni: true)
        : penutupan,
    penutupan: penutupan,
    adaHariIni: g.adaHariIni,
  );
}, retry: (_, _) => null);
