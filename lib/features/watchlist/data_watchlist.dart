import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/watchlist/riwayat.dart';
import '../../data/models/backfill_saham.dart';
import '../../data/repositories/providers.dart';
import '../utama/chart/data_chart.dart';
import '../utama/data_utama.dart';
import '../utama/teknikal/data_teknikal.dart';
import 'data_universe.dart';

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

/// Catatan backfill satu saham (null = belum ada barisnya).
final statusBackfillProvider = FutureProvider.autoDispose
    .family<BackfillSaham?, String>(
      (ref, kode) => ref.watch(backfillRepositoryProvider).status(kode),
      retry: (_, _) => null,
    );

/// Jeda muat ulang selama saham menunggu data.
const Duration jedaMuatUlangBackfill = Duration(seconds: 30);

/// Lama paling panjang muat ulang otomatis untuk satu kali tunggu.
const Duration batasMuatUlangBackfill = Duration(minutes: 10);

/// Selama ditonton, memuat ulang data [kode] tiap [jedaMuatUlangBackfill]
/// sampai [batasMuatUlangBackfill]. autoDispose: timer dibatalkan begitu tidak
/// ada lagi yang menonton (data masuk, saham diganti, atau widget dibuang).
final muatUlangBackfillProvider = Provider.autoDispose.family<void, String>((
  ref,
  kode,
) {
  final maksimum =
      batasMuatUlangBackfill.inSeconds ~/ jedaMuatUlangBackfill.inSeconds;
  final timer = Timer.periodic(jedaMuatUlangBackfill, (t) {
    ref
      ..invalidate(kesegaranProvider(kode))
      ..invalidate(barUtamaProvider(kode))
      // Chart dan pemindai sempat memuat saat jumlah bar belum diketahui;
      // tanpa ini hasil kosongnya tetap tersimpan setelah data masuk.
      ..invalidate(dataChartProvider(kode))
      ..invalidate(barPemindaiProvider(kode))
      ..invalidate(universeMentahProvider)
      ..invalidate(statusBackfillProvider(kode));
    if (t.tick >= maksimum) t.cancel();
  });
  ref.onDispose(timer.cancel);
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
