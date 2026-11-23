import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pemindai/pemindai.dart';
import '../../core/pemindai/sinyal.dart';
import '../../data/repositories/providers.dart';
import '../detail/broker/data_broker.dart' show kategoriBrokerProvider;
import '../watchlist/data_universe.dart';

/// Angka harian semua saham (dari server, K3) digabung dengan penanda B dari
/// watchlist dan kategori broker. Bila daftar universe belum terbaca, B
/// dianggap tidak ada.
final barisPemindaiProvider = FutureProvider<List<BarisPemindai>>((ref) async {
  final harian = await ref.watch(harianSahamRepositoryProvider).semua();
  final kategori = await ref.watch(kategoriBrokerProvider.future);
  var adaB = <String>{};
  try {
    final universe = await ref.watch(daftarUniverseProvider.future);
    adaB = {
      for (final u in universe)
        if (u.adaB) u.kode,
    };
  } on Object {
    // Universe gagal dibaca: B tidak diketahui, jadi tidak ditandai.
  }
  return [
    for (final b in harian)
      BarisPemindai(
        kode: b.kode,
        tanggal: b.tanggal,
        tutup: b.tutup,
        ubahPct: b.ubahPct,
        vsMa20Pct: b.vsMa20Pct,
        vsMa50Pct: b.vsMa50Pct,
        stochK: b.stochK,
        volumeRasio: b.volumeRasio,
        adaB: adaB.contains(b.kode),
        kategori: b.kategori ?? kategori[b.kode],
        sinyal: b.sinyal,
        alasanServer: b.alasanServer,
      ),
  ];
}, retry: (_, _) => null);

/// Sinyal satu saham dari daftar harian server (K3): null bila daftar belum
/// ada, kode tidak ada di daftar, atau sinyalnya belum terhitung.
final sinyalSahamProvider = Provider.family<SinyalSaham?, String>((ref, kode) {
  final daftar = ref.watch(barisPemindaiProvider).value;
  if (daftar == null) return null;
  final s = daftar.where((b) => b.kode == kode).firstOrNull?.sinyal;
  return s != null && s.terhitung ? s : null;
});

/// Kolom cari kode, dipakai bersama Pemindai dan Peta panas.
class CariKodeNotifier extends Notifier<String> {
  @override
  String build() => '';

  /// Mengisi teks cari.
  void isi(String teks) => state = teks;
}

/// Teks cari kode bersama.
final cariKodeProvider = NotifierProvider<CariKodeNotifier, String>(
  CariKodeNotifier.new,
);

/// Filter Pemindai.
class FilterPemindaiNotifier extends Notifier<FilterPemindai> {
  @override
  FilterPemindai build() => FilterPemindai.semua;

  /// Mengganti filter.
  void pilih(FilterPemindai f) => state = f;
}

/// Filter chip Pemindai.
final filterPemindaiProvider =
    NotifierProvider<FilterPemindaiNotifier, FilterPemindai>(
      FilterPemindaiNotifier.new,
    );

/// Urutan Pemindai.
class UrutanPemindaiNotifier extends Notifier<UrutanPemindai> {
  @override
  UrutanPemindai build() => UrutanPemindai.bawaan;

  /// Klik judul kolom [k].
  void klik(KolomPemindai k) => state = state.klik(k);
}

/// Urutan kolom Pemindai.
final urutanPemindaiProvider =
    NotifierProvider<UrutanPemindaiNotifier, UrutanPemindai>(
      UrutanPemindaiNotifier.new,
    );

/// Filter Peta panas.
class FilterPetaNotifier extends Notifier<FilterPeta> {
  @override
  FilterPeta build() => FilterPeta.semua;

  /// Mengganti filter.
  void pilih(FilterPeta f) => state = f;
}

/// Filter chip Peta panas.
final filterPetaProvider = NotifierProvider<FilterPetaNotifier, FilterPeta>(
  FilterPetaNotifier.new,
);

/// Kode ubin terpilih di Peta panas (null = belum ada).
class UbinTerpilihNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  /// Memilih ubin.
  void pilih(String? kode) => state = kode;
}

/// Ubin terpilih.
final ubinTerpilihProvider = NotifierProvider<UbinTerpilihNotifier, String?>(
  UbinTerpilihNotifier.new,
);
