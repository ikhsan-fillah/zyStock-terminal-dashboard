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
/// watchlist aktif, ber-B dulu lalu abjad. Menunggu keduanya; bila salah satu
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

/// Chip filter daftar Detail.
class FilterUniverseNotifier extends Notifier<FilterUniverse> {
  @override
  FilterUniverse build() => FilterUniverse.semua;

  /// Mengganti filter.
  void pilih(FilterUniverse f) => state = f;
}

/// Filter chip yang aktif.
final filterUniverseProvider =
    NotifierProvider<FilterUniverseNotifier, FilterUniverse>(
      FilterUniverseNotifier.new,
    );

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
