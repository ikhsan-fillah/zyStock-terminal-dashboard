import 'dart:async';
import 'dart:io';

import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/seluler/cache_json.dart';

/// Hari bursa contoh: Jumat 4 Desember 2026.
final DateTime jumat = DateTime.utc(2026, 12, 4);

/// Jumat 4 Des 2026 pukul 21.00 WIB (data hari itu seharusnya sudah ada).
final DateTime jumatMalam = DateTime.utc(2026, 12, 4, 14);

/// Dua bar IHSG berakhir pada [akhir].
List<PriceBar> barIhsg({DateTime? akhir, double tutup = 7412.35}) {
  final t = akhir ?? jumat;
  return [
    PriceBar(
      ticker: '^JKSE',
      tradeDate: t.subtract(const Duration(days: 1)),
      close: 7350.25,
    ),
    PriceBar(
      ticker: '^JKSE',
      tradeDate: t,
      open: 7360,
      high: 7430,
      low: 7355,
      close: tutup,
      volume: 0,
    ),
  ];
}

/// Baris kesegaran IHSG.
FreshnessRow segarIhsg({String status = 'segar', DateTime? tanggal}) =>
    FreshnessRow(
      ticker: '^JKSE',
      isMacro: true,
      lastDate: tanggal ?? jumat,
      refDate: tanggal ?? jumat,
      lagDays: 0,
      nBars: 2,
      status: status,
    );

/// Repositori harga tiruan: bisa gagal atau ditahan.
class HargaTiruan implements HargaRepository {
  HargaTiruan({this.galat, List<PriceBar>? bar}) : daftar = bar ?? barIhsg();

  List<PriceBar> daftar;
  FreshnessRow? baris = segarIhsg();
  Object? galat;
  Completer<void>? tahan;
  int panggilanBar = 0;

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    panggilanBar++;
    await tahan?.future;
    if (galat != null) throw galat!;
    return daftar;
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async {
    await tahan?.future;
    if (galat != null) throw galat!;
    return baris;
  }
}

/// Folder cache sementara. Windows menolak menghapus berkas yang masih dibuka
/// penulisan async (REV6); sisa folder di temp sistem dibiarkan bila itu terjadi.
/// Tidak menunggu penulisan di sini: di tes widget jam palsu membuat penantian
/// itu menggantung.
CacheJson cacheSementara(void Function(void Function()) pembersih) {
  final induk = Directory.systemTemp.createTempSync('zystock_cache_');
  pembersih(() {
    try {
      if (induk.existsSync()) induk.deleteSync(recursive: true);
    } on FileSystemException {
      // Penulisan async terakhir masih memegang berkas.
    }
  });
  return CacheJson(Directory('${induk.path}/cache_data'));
}

/// Seluruh isi berkas di bawah folder cache.
String isiSemuaCache(CacheJson cache) => cache.akar.existsSync()
    ? cache.akar
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => '${f.path}\n${f.readAsStringSync()}')
          .join('\n')
    : '';
