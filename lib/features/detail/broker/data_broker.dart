import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/kategori_broker.dart';
import '../../../core/broker/keadaan_broker.dart';
import '../../../core/broker/top5_kelompok.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../data/models/broker_models.dart';
import '../../../data/repositories/broker_lanjutan_repository.dart';
import '../../../data/repositories/providers.dart';
import '../../utama/data_utama.dart';

/// Ringkasan broker terbaru satu saham, atau null bila belum ada data.
/// Tanpa pengulangan otomatis: galat ditampilkan di panel.
final brokerRingkasanProvider = FutureProvider.family<BrokerRingkasan?, String>(
  (ref, kode) => ref.watch(brokerRepositoryProvider).ringkasan(kode),
  retry: (_, _) => null,
);

/// Kunci ringkasan broker: saham, label rentang batch (`Latest`, `7D`, `1M`,
/// `3M`), dan investor (`all`/`foreign`).
typedef KunciRingkasanBroker = ({String kode, String rentang, String investor});

/// Ringkasan broker untuk rentang dan investor tertentu, dibaca dari batch
/// tangkapan terminal (`broker_capture_batch` + `broker_summary_row`). Null =
/// tidak ada batch (ditulis "-"); batch tanpa baris = ringkasan kosong (0).
/// Tanpa pengulangan otomatis: galat ditampilkan di panel.
final brokerRingkasanRentangProvider =
    FutureProvider.family<BrokerRingkasan?, KunciRingkasanBroker>(
      (ref, k) => ref
          .watch(brokerRepositoryProvider)
          .ringkasan(k.kode, rentang: k.rentang, investor: k.investor),
      retry: (_, _) => null,
    );

/// Kategori BIG dan RITEL per saham dari server (`v_broker_kategori`). Gagal
/// baca menjadi peta kosong: kolom kategori ditulis "-", panel lain jalan.
final kategoriBrokerProvider = FutureProvider<Map<String, KategoriBroker>>((
  ref,
) async {
  try {
    return await ref.watch(kategoriBrokerRepositoryProvider).semua();
  } on Object {
    return const {};
  }
}, retry: (_, _) => null);

/// Apakah [kode] ada di watchlist broker (penanda "B", Q3). False untuk
/// indeks dan saham yang tidak ada di watchlist sama sekali (watchlist broker
/// adalah bagian dari watchlist). Null bila kolom `broker_collect` belum ada
/// di database (permintaan-skema B5): belum bisa dibedakan, jadi tidak
/// ditebak. Di mode sample, pemilih debug bisa memaksa "bukan watchlist".
final brokerCollectProvider = Provider.family<bool?, String>((ref, kode) {
  if (isIndeks(kode)) return false;
  if (ref.watch(keadaanBrokerContohProvider) == KeadaanBroker.bukanWatchlist) {
    return false;
  }
  final daftar = ref.watch(watchlistProvider).value;
  if (daftar == null) return null;
  for (final w in daftar) {
    if (w.ticker == kode) return w.brokerCollect;
  }
  return false;
});

/// Keadaan broker beserta data dan keterangannya.
class InfoBroker {
  /// Membuat info.
  const InfoBroker({
    required this.keadaan,
    required this.data,
    required this.hariTertinggal,
    required this.brokerCollect,
    required this.indeks,
  });

  /// Satu dari lima keadaan.
  final KeadaanBroker keadaan;

  /// Data broker, null bila kosong atau bukan watchlist.
  final BrokerRingkasan? data;

  /// Hari bursa data tertinggal (0 bila tidak ada data atau terbaru).
  final int hariTertinggal;

  /// Penanda watchlist broker; null = belum bisa dibedakan.
  final bool? brokerCollect;

  /// Apakah kodenya indeks (tidak punya broker).
  final bool indeks;
}

/// Keadaan broker untuk [kode]: dari data, penanda watchlist broker, dan
/// tanggal bar harga saham itu (hari bursa, bukan kalender).
final infoBrokerProvider = Provider.family<AsyncValue<InfoBroker>, String>((
  ref,
  kode,
) {
  final indeks = isIndeks(kode);
  final collect = ref.watch(brokerCollectProvider(kode));
  final bar = ref.watch(barUtamaProvider(kode)).value;
  return ref.watch(brokerRingkasanProvider(kode)).whenData((data) {
    final tertinggal = (data == null || bar == null)
        ? 0
        : hariBursaTertinggal(data.tanggal, bar.map((b) => b.tradeDate));
    final keadaan = tentukanKeadaanBroker(
      adaData: data != null,
      brokerCollect: collect,
      indeks: indeks,
      brokerTerbaca: data?.kualitas.brokerTerbaca,
      brokerTotal: data?.kualitas.brokerTotal,
      hariTertinggal: tertinggal,
    );
    return InfoBroker(
      keadaan: keadaan,
      // Bukan watchlist: tampilan sama dengan kolom "-", jadi data tidak dipakai.
      data: keadaan == KeadaanBroker.bukanWatchlist ? null : data,
      hariTertinggal: tertinggal,
      brokerCollect: collect,
      indeks: indeks,
    );
  });
});

/// Peta kode broker ke kelompok (BIG, RITEL). Gagal baca: peta kosong, jadi
/// semua broker masuk BELUM (bukan galat satu layar).
final kelompokBrokerProvider = FutureProvider<Map<String, KelompokBroker>>((
  ref,
) async {
  try {
    return await ref.watch(brokerLanjutanRepositoryProvider).kelompok();
  } on Object {
    return const {};
  }
}, retry: (_, _) => null);

/// Net semua per hari untuk [kode], paling banyak 30 hari bursa terbaru.
final netHarianProvider = FutureProvider.family<List<NetHarianBroker>, String>(
  (ref, kode) =>
      ref.watch(brokerLanjutanRepositoryProvider).netHarian(kode, hari: 30),
  retry: (_, _) => null,
);

/// Info data hilang (strip 20 hari dan streak) untuk [kode].
final infoDataBrokerProvider = FutureProvider.family<InfoDataBroker, String>(
  (ref, kode) =>
      ref.watch(brokerLanjutanRepositoryProvider).infoData(kode, hari: 20),
  retry: (_, _) => null,
);
