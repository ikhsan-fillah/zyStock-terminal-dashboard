import '../../core/data_contoh/bar_contoh.dart';
import '../../core/idx/kode_saham.dart';
import '../models/hasil_cek.dart';
import 'cek_koneksi_repository.dart';

/// Implementasi contoh: nilai dari generator deterministik, tanpa jaringan.
class CekKoneksiRepositoryContoh implements CekKoneksiRepository {
  /// Membuat repositori cek koneksi contoh.
  const CekKoneksiRepositoryContoh();

  @override
  Future<HasilCek> jalankan() async {
    final bar = buatBarContoh(kodeIhsgYahoo);
    return HasilCek(
      barIhsg: CekBerhasil(
        RingkasanBarIhsg(
          jumlahBar: bar.length,
          tanggalTerakhir: bar.last.tanggal,
        ),
        jumlahBaris: bar.length,
      ),
      freshness: CekBerhasil(
        RingkasanFreshness(
          ticker: kodeIhsgYahoo,
          status: 'segar',
          isMacro: true,
          lastDate: bar.last.tanggal,
          refDate: bar.last.tanggal,
          lagDays: 0,
          nBars: bar.length,
        ),
        jumlahBaris: 1,
      ),
      watchlist: const CekBerhasil(
        RingkasanWatchlist(ticker: 'BBCA', isActive: true),
        jumlahBaris: 1,
      ),
    );
  }
}
