import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/watchlist/riwayat.dart';
import '../utama/data_utama.dart';

/// Status riwayat harga satu saham: dari `v_price_freshness.n_bars`, atau
/// jumlah bar yang dimuat bila view tak punya baris untuk kode itu. Null selama
/// belum diketahui (memuat atau galat), supaya tidak salah ditandai backfill.
final statusRiwayatProvider = Provider.family<StatusRiwayat?, String>((
  ref,
  kode,
) {
  final nBars = ref.watch(kesegaranProvider(kode)).value?.nBars;
  final jumlahBar = ref.watch(barUtamaProvider(kode)).value?.length;
  return statusRiwayat(nBars: nBars, jumlahBar: jumlahBar);
});

/// Jumlah saham yang ikut koleksi broker, atau null bila kolom penyimpanan
/// belum ada di baris yang dibaca (Q3). Dihitung dari data, bukan konstanta.
final jumlahBrokerProvider = Provider<int?>((ref) {
  final daftar = ref.watch(watchlistProvider).value;
  if (daftar == null) return null;
  final ada = daftar.where((e) => e.brokerCollect != null).toList();
  if (ada.isEmpty) return null;
  return ada.where((e) => e.brokerCollect == true).length;
});
