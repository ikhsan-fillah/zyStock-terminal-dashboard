import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';

/// Repositori harga tiruan: data contoh, kecuali kode khusus.
/// - `ZZZZ`: tidak punya data (daftar kosong, tanpa baris freshness);
/// - `ERRR`: melempar galat jaringan.
class HargaTiruan implements HargaRepository {
  const HargaTiruan();

  static const _contoh = HargaRepositoryContoh();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    if (ticker == 'ZZZZ') return [];
    if (ticker == 'ERRR') throw StateError('jaringan putus');
    return _contoh.bar(ticker, jumlah: jumlah);
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async {
    if (ticker == 'ZZZZ') return null;
    return _contoh.kesegaran(ticker);
  }
}
