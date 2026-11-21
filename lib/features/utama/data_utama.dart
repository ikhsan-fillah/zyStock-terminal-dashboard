import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/idx/kode_saham.dart';
import '../../data/models/freshness_row.dart';
import '../../data/models/price_bar.dart';
import '../../data/models/watchlist_item.dart';
import '../../data/repositories/providers.dart';

/// Jumlah bar yang dimuat per saham untuk Utama: cukup untuk grafik mini 20
/// hari dan perubahan harian. Satu permintaan dipakai bersama oleh judul harga
/// dan baris watchlist.
const int jumlahBarUtama = 120;

/// Bar terbaru satu saham (terlama dulu). Tanpa pengulangan otomatis: galat
/// ditampilkan di panel, tidak dicoba terus ke server.
final barUtamaProvider = FutureProvider.family<List<PriceBar>, String>(
  (ref, kode) =>
      ref.watch(hargaRepositoryProvider).bar(kode, jumlah: jumlahBarUtama),
  retry: (_, _) => null,
);

/// Baris `v_price_freshness` untuk satu saham, atau null bila tidak ada.
final kesegaranProvider = FutureProvider.family<FreshnessRow?, String>(
  (ref, kode) => ref.watch(hargaRepositoryProvider).kesegaran(kode),
  retry: (_, _) => null,
);

/// Watchlist aktif milik pengguna (tanpa IHSG, yang hanya ada di aplikasi).
final watchlistProvider = FutureProvider<List<WatchlistItem>>(
  (ref) => ref.watch(watchlistRepositoryProvider).baca(),
  retry: (_, _) => null,
);

/// Tanggal acuan penutupan: `ref_date` dari `v_price_freshness` (bukan jam
/// komputer). Diambil dari baris IHSG; null selama memuat atau bila kosong.
final tanggalAcuanProvider = Provider<DateTime?>(
  (ref) => ref.watch(kesegaranProvider(kodeIhsgYahoo)).value?.refDate,
);
