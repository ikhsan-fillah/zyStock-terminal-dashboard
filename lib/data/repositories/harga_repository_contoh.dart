import '../../core/data_contoh/bar_contoh.dart';
import '../../core/idx/kode_saham.dart';
import '../models/freshness_row.dart';
import '../models/price_bar.dart';
import 'harga_repository.dart';

/// Kode contoh yang tidak punya data harga sama sekali (untuk mencoba
/// penolakan "belum ada datanya" di mode sample).
const String kodeTanpaDataContoh = 'ZZZZ';

/// Kode contoh yang baru ditambahkan: hanya [jumlahBarKodeBaruContoh] bar,
/// jadi tampil "backfill" (kurang dari 60 bar).
const String kodeBaruContoh = 'BARU';

/// Jumlah bar [kodeBaruContoh].
const int jumlahBarKodeBaruContoh = 12;

/// Implementasi contoh [HargaRepository]: bar deterministik dari
/// [buatBarContoh], tanpa jaringan. Semua kode dianggap punya data, kecuali
/// [kodeTanpaDataContoh] (kosong) dan [kodeBaruContoh] (riwayat pendek).
class HargaRepositoryContoh implements HargaRepository {
  /// Membuat repositori contoh.
  const HargaRepositoryContoh();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    if (ticker == kodeTanpaDataContoh) return [];
    final semua = _semua(ticker);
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
    if (ticker == kodeTanpaDataContoh) return null;
    final semua = _semua(ticker);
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

  static List<BarContoh> _semua(String ticker) {
    final semua = buatBarContoh(ticker);
    return ticker == kodeBaruContoh
        ? semua.sublist(semua.length - jumlahBarKodeBaruContoh)
        : semua;
  }
}
