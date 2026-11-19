import '../../core/data_contoh/bar_contoh.dart';
import '../../core/idx/kode_saham.dart';
import '../models/freshness_row.dart';
import '../models/price_bar.dart';
import 'harga_repository.dart';

/// Implementasi contoh [HargaRepository]: bar deterministik dari
/// [buatBarContoh], tanpa jaringan. Semua kode dianggap punya data.
class HargaRepositoryContoh implements HargaRepository {
  /// Membuat repositori contoh.
  const HargaRepositoryContoh();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    final semua = buatBarContoh(ticker);
    final ambil = semua.length > jumlah ? semua.sublist(semua.length - jumlah) : semua;
    return [
      for (final b in ambil)
        PriceBar(
          ticker: ticker,
          tradeDate: b.tanggal,
          open: b.open,
          high: b.high,
          low: b.low,
          close: b.close,
          volume: b.volume,
          source: 'contoh',
        ),
    ];
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async {
    final semua = buatBarContoh(ticker);
    return FreshnessRow(
      ticker: ticker,
      isMacro: isIndeks(ticker),
      lastDate: semua.last.tanggal,
      refDate: tanggalAkhirContoh,
      lagDays: 0,
      nBars: semua.length,
      status: 'segar',
    );
  }
}
