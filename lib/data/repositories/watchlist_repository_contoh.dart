import '../models/watchlist_item.dart';
import 'watchlist_galat.dart';
import 'watchlist_repository.dart';

/// Implementasi contoh [WatchlistRepository]: mulai dari empat saham (sama
/// dengan watchlist aktif di kontrak data), tanpa jaringan. Menambah dan
/// menonaktifkan hanya mengubah daftar di memori selama aplikasi berjalan.
class WatchlistRepositoryContoh implements WatchlistRepository {
  /// Membuat repositori contoh dengan empat saham awal.
  WatchlistRepositoryContoh()
      : _item = [
          for (final (i, kode) in ['BBCA', 'CUAN', 'DOOH', 'MMIX'].indexed)
            WatchlistItem(
              id: 'contoh-${i + 1}',
              ticker: kode,
              isActive: true,
              pilihan: false,
            ),
        ];

  final List<WatchlistItem> _item;

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async {
    final hasil = hanyaAktif ? _item.where((e) => e.aktif).toList() : [..._item];
    return hasil..sort((a, b) => a.ticker.compareTo(b.ticker));
  }

  @override
  Future<HasilTulisWatchlist> tambah(String kode) async {
    final i = _item.indexWhere((e) => e.ticker == kode);
    if (i < 0) {
      _item.add(
        WatchlistItem(
          id: 'contoh-${_item.length + 1}',
          ticker: kode,
          isActive: true,
          pilihan: false,
        ),
      );
      return HasilTulisWatchlist.ditambahkan;
    }
    if (_item[i].aktif) return HasilTulisWatchlist.sudahAktif;
    _item[i] = _item[i].salin(isActive: true);
    return HasilTulisWatchlist.diaktifkanKembali;
  }

  @override
  Future<void> nonaktifkan(String kode) async {
    final i = _indeksAktif(kode);
    _item[i] = _item[i].salin(isActive: false);
  }

  @override
  Future<void> ubahBroker(String kode, {required bool nilai}) async {
    final i = _indeksAktif(kode);
    _item[i] = _item[i].salin(brokerCollect: nilai);
  }

  @override
  Future<void> ubahPilihan(String kode, {required bool nilai}) async {
    final i = _indeksAktif(kode);
    _item[i] = _item[i].salin(pilihan: nilai);
  }

  int _indeksAktif(String kode) {
    final i = _item.indexWhere((e) => e.ticker == kode && e.aktif);
    if (i < 0) {
      throw WatchlistGalat('$kode tidak ditemukan di watchlist aktif.');
    }
    return i;
  }
}
