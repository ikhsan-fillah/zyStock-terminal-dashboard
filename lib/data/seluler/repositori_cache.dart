/// Pembungkus repositori live dengan cache. HP hanya membaca (K3).
library;

import '../../core/idx/kode_saham.dart';
import '../models/freshness_row.dart';
import '../models/price_bar.dart';
import '../models/swing_analisa.dart';
import '../models/swing_status.dart';
import '../models/watchlist_item.dart';
import '../repositories/harga_repository.dart';
import '../repositories/swing_repository.dart';
import '../repositories/watchlist_repository.dart';
import 'codec_cache.dart';
import 'lapisan_cache.dart';

/// Kunci cache per kueri.
abstract final class KunciCache {
  /// Bar harga satu kode. Indeks dan simbol makro diberi awalan lain supaya
  /// tidak ikut menghabiskan jatah [maksBerkasBar] saham.
  static String bar(String ticker, int jumlah) =>
      '${validasiKode(ticker) is KodeValid ? 'bar' : 'makro'}|$ticker|$jumlah';

  /// Baris kesegaran satu kode.
  static String kesegaran(String ticker) => 'kesegaran|$ticker';

  /// Salinan watchlist.
  static String watchlist({required bool hanyaAktif}) =>
      'watchlist|${hanyaAktif ? 'aktif' : 'semua'}';

  /// Analisa swing.
  static String swing(int batas) => 'swing|$batas';

  /// Status level swing.
  static const String statusSwing = 'swing_status';
}

/// Batas tunggu baris kesegaran (K-R4, 9 Des 2026). Lebih pendek dari batas
/// permintaan lain (20 detik) supaya kesegaran yang lambat tidak menahan
/// ringkasan IHSG dan tag status; yang lewat batas tampil "sebagian" atau "-".
const Duration batasTungguKesegaran = Duration(seconds: 8);

/// Paling banyak berkas bar harga yang disimpan (PUTUSAN 7 Des 2026).
const int maksBerkasBar = 30;

/// Harga dengan cache.
class HargaRepositoryCache implements HargaRepository {
  /// Membungkus [asal]. [batasKesegaran] dapat dipendekkan di uji.
  const HargaRepositoryCache(
    this.asal,
    this.lapisan, {
    this.batasKesegaran = batasTungguKesegaran,
  });

  /// Batas tunggu baris kesegaran; bar harga memakai batas lapisan.
  final Duration batasKesegaran;

  /// Repositori live.
  final HargaRepository asal;

  /// Lapisan cache.
  final LapisanCache lapisan;

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    final hasil = await lapisan.baca<List<PriceBar>>(
      kunci: KunciCache.bar(ticker, jumlah),
      dariServer: () => asal.bar(ticker, jumlah: jumlah),
      keJson: (d) => [for (final b in d) barKeJson(b)],
      dariJson: (j) => daftarDariJson(j, PriceBar.fromJson),
    );
    final akun = lapisan.pemilik();
    if (akun != null) {
      lapisan.cache.pangkas(akun, awalan: 'bar|', maks: maksBerkasBar);
    }
    return hasil;
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) => lapisan.baca<FreshnessRow?>(
    kunci: KunciCache.kesegaran(ticker),
    batas: batasKesegaran,
    dariServer: () => asal.kesegaran(ticker),
    keJson: (d) => d == null ? null : kesegaranKeJson(d),
    dariJson: (j) => j == null
        ? null
        : FreshnessRow.fromJson(Map<String, dynamic>.from(j as Map)),
  );
}

/// Watchlist dengan cache. Supabase tetap sumbernya; cache hanya salinan.
class WatchlistRepositoryCache implements WatchlistRepository {
  /// Membungkus [asal].
  const WatchlistRepositoryCache(this.asal, this.lapisan);

  /// Repositori live.
  final WatchlistRepository asal;

  /// Lapisan cache.
  final LapisanCache lapisan;

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) =>
      lapisan.baca<List<WatchlistItem>>(
        kunci: KunciCache.watchlist(hanyaAktif: hanyaAktif),
        dariServer: () => asal.baca(hanyaAktif: hanyaAktif),
        keJson: (d) => [for (final w in d) watchlistKeJson(w)],
        dariJson: (j) => daftarDariJson(j, WatchlistItem.fromJson),
      );

  static Never _bacaSaja() => throw UnsupportedError(
    'Watchlist di HP hanya dibaca (PUTUSAN K3). Ubah lewat laptop.',
  );

  @override
  Future<HasilTulisWatchlist> tambah(String kode) async => _bacaSaja();

  @override
  Future<void> nonaktifkan(String kode) async => _bacaSaja();

  @override
  Future<void> ubahBroker(String kode, {required bool nilai}) async =>
      _bacaSaja();
}

/// Analisa dan status swing dengan cache.
class SwingRepositoryCache implements SwingRepository {
  /// Membungkus [asal].
  const SwingRepositoryCache(this.asal, this.lapisan);

  /// Repositori live.
  final SwingRepository asal;

  /// Lapisan cache.
  final LapisanCache lapisan;

  @override
  Future<List<SwingAnalisa>> semua({int batas = 200}) =>
      lapisan.baca<List<SwingAnalisa>>(
        kunci: KunciCache.swing(batas),
        dariServer: () => asal.semua(batas: batas),
        keJson: (d) => [for (final a in d) swingKeJson(a)],
        dariJson: (j) => daftarDariJson(j, swingDariJson),
      );

  @override
  Future<List<SwingStatus>> statusSemua() => lapisan.baca<List<SwingStatus>>(
    kunci: KunciCache.statusSwing,
    dariServer: asal.statusSemua,
    keJson: (d) => [for (final s in d) statusSwingKeJson(s)],
    dariJson: (j) => daftarDariJson(j, SwingStatus.dariJson),
  );
}
