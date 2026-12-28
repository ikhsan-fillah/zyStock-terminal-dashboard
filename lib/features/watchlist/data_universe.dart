import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/idx/kode_saham.dart';
import '../../core/watchlist/universe.dart';
import '../../data/models/freshness_row.dart';
import '../../data/repositories/providers.dart';
import '../utama/data_utama.dart';

/// Baris `v_price_freshness` untuk saham (universe mentah, belum disaring).
final universeMentahProvider = FutureProvider<List<FreshnessRow>>(
  (ref) => ref.watch(universeRepositoryProvider).saham(),
  retry: (_, _) => null,
);

/// Daftar watchlist Detail: saham dengan riwayat cukup (K5) digabung baris
/// watchlist aktif, urut abjad (WL10). Menunggu keduanya; bila salah satu
/// gagal dibaca, galatnya diteruskan (panel menampilkan keadaan galat).
final daftarUniverseProvider = FutureProvider<List<BarisUniverse>>((ref) async {
  final mentah = await ref.watch(universeMentahProvider.future);
  final wl = await ref.watch(watchlistProvider.future);
  return susunUniverse(
    universe: [
      for (final r in mentah)
        if (!isIndeks(r.ticker)) (kode: r.ticker, nBars: r.nBars),
    ],
    watchlist: [
      for (final w in wl)
        if (w.aktif && !isIndeks(w.ticker))
          (
            kode: w.ticker,
            brokerCollect: w.brokerCollect,
            pilihan: w.pilihan,
          ),
    ],
  );
}, retry: (_, _) => null);

/// WL6. Pilihan tersimpan; `main` memasang yang dibaca dari komputer.
final filterUniverseAwalProvider = Provider<FilterUniverse?>((_) => null);

/// WL6. Menyimpan pilihan; bawaan tidak menyimpan, `main` memasang yang asli.
final simpanFilterUniverseProvider = Provider<void Function(FilterUniverse)>(
  (_) => (_) {},
);

/// WL6. Daftar yang dipilih. Null = belum ditentukan (daftar belum terbaca).
class FilterUniverseNotifier extends Notifier<FilterUniverse?> {
  @override
  FilterUniverse? build() {
    final tersimpan = ref.watch(filterUniverseAwalProvider);
    if (tersimpan != null) return tersimpan;
    final ada = ref.read(daftarUniverseProvider).value;
    if (ada != null) return _bawaan(ada);
    // Ditentukan sekali saja, saat daftar pertama terbaca: memberi atau
    // melepas bintang sesudahnya tidak boleh memindahkan daftar.
    ref.listen(daftarUniverseProvider, (_, baru) {
      final d = baru.value;
      if (d != null && state == null) state = _bawaan(d);
    });
    return null;
  }

  /// USULAN (WL6): pertama kali Watchlist bila ada isinya, selain itu Semua.
  static FilterUniverse _bawaan(List<BarisUniverse> d) => jumlahWatchlist(d) > 0
      ? FilterUniverse.watchlist
      : FilterUniverse.semua;

  /// Mengganti daftar dan menyimpannya.
  void pilih(FilterUniverse f) {
    state = f;
    ref.read(simpanFilterUniverseProvider)(f);
  }
}

/// Daftar yang dipilih pengguna.
final filterUniverseProvider =
    NotifierProvider<FilterUniverseNotifier, FilterUniverse?>(
      FilterUniverseNotifier.new,
    );

/// Daftar yang ditampilkan. WL2: selama kolom `pilihan` belum ada, pilihan
/// Watchlist dibuka sebagai Semua.
final filterUniverseAktifProvider = Provider<FilterUniverse>((ref) {
  final pilihan = ref.watch(filterUniverseProvider) ?? FilterUniverse.semua;
  if (pilihan != FilterUniverse.watchlist) return pilihan;
  final d = ref.watch(daftarUniverseProvider).value;
  return d != null && !kolomPilihanAda(d) ? FilterUniverse.semua : pilihan;
});

/// Apakah panel watchlist Detail terbuka (bawaan terbuka).
class WatchlistTerbukaNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  /// Membuka atau menutup panel.
  void balik() => state = !state;
}

/// Keadaan buka/tutup watchlist Detail.
final watchlistTerbukaProvider =
    NotifierProvider<WatchlistTerbukaNotifier, bool>(
      WatchlistTerbukaNotifier.new,
    );
