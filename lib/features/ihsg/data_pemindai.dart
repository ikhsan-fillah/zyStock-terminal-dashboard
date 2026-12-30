import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pemindai/daftar_jenuh.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/pemindai/sinyal.dart';
import '../../data/models/kondisi_jenuh_harian.dart';
import '../../data/repositories/providers.dart';
import '../detail/broker/data_broker.dart' show kategoriBrokerProvider;
import '../watchlist/data_universe.dart';

/// JB17. Kondisi jenuh bawah dari server per kode. Kosong bila tabelnya belum
/// ada; galat lain tetap galat di sini supaya tabel jenuh bisa menyebutnya.
final kondisiJenuhProvider = FutureProvider<Map<String, KondisiJenuhHarian>>((
  ref,
) async {
  final baris = await ref.watch(kondisiJenuhRepositoryProvider).semua();
  return {for (final j in baris) j.kode: j};
}, retry: (_, _) => null);

/// Angka harian semua saham (dari server, K3) digabung dengan penanda B dari
/// watchlist, kategori broker, dan kondisi jenuh bawah. Bila daftar universe
/// belum terbaca, B dianggap tidak ada.
final barisPemindaiProvider = FutureProvider<List<BarisPemindai>>((ref) async {
  // JB17: galat baca kondisi tidak boleh menggagalkan Pemindai. Penangkapnya
  // dipasang sebelum menunggu yang lain supaya galatnya tidak lolos.
  final jenuhNanti = ref
      .watch(kondisiJenuhProvider.future)
      .then<Map<String, KondisiJenuhHarian>>(
        (x) => x,
        onError: (Object _) => const <String, KondisiJenuhHarian>{},
      );
  final harian = await ref.watch(harianSahamRepositoryProvider).semua();
  final kategori = await ref.watch(kategoriBrokerProvider.future);
  var adaB = <String>{};
  var adaWatchlist = <String>{};
  try {
    final universe = await ref.watch(daftarUniverseProvider.future);
    adaB = {
      for (final u in universe)
        if (u.adaB) u.kode,
    };
    // WL13.
    adaWatchlist = {
      for (final u in universe)
        if (u.adaWatchlist) u.kode,
    };
  } on Object {
    // Universe gagal dibaca: penanda tidak diketahui, jadi tidak ditandai.
  }
  final jenuh = await jenuhNanti;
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
        adaWatchlist: adaWatchlist.contains(b.kode),
        kategori: b.kategori ?? kategori[b.kode],
        sinyal: b.sinyal,
        alasanServer: b.alasanServer,
        // JB17: hanya bila tanggalnya sama dengan angka harian saham itu.
        jenuh: (jenuh[b.kode]?.berlakuPada(b.tanggal) ?? false)
            ? jenuh[b.kode]
            : null,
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

/// JB16. Kondisi satu saham untuk penanda di watchlist Detail, dari daftar
/// yang sama dengan Pemindai. Null = tanpa kondisi atau belum dihitung.
final kondisiSahamProvider = Provider.family<KondisiJenuh?, String>((
  ref,
  kode,
) {
  final daftar = ref.watch(barisPemindaiProvider).value;
  return daftar?.where((b) => b.kode == kode).firstOrNull?.jenuh?.kondisi;
});

/// Urutan tabel jenuh bawah (JB18).
class UrutanJenuhNotifier extends Notifier<UrutanJenuh> {
  @override
  UrutanJenuh build() => UrutanJenuh.bawaan;

  /// Klik judul kolom [k].
  void klik(KolomJenuh k) => state = state.klik(k);
}

/// Urutan kolom tabel jenuh bawah.
final urutanJenuhProvider = NotifierProvider<UrutanJenuhNotifier, UrutanJenuh>(
  UrutanJenuhNotifier.new,
);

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

/// DD47. Naik tiap kali Pemindai diminta tampil dari luar (Arti label).
class MintaPemindaiNotifier extends Notifier<int> {
  @override
  int build() => 0;

  /// Meminta Pemindai digulirkan ke layar.
  void minta() => state++;
}

/// Permintaan menampilkan Pemindai.
final mintaPemindaiProvider = NotifierProvider<MintaPemindaiNotifier, int>(
  MintaPemindaiNotifier.new,
);
