/// Data Daftar saham di HP (MD1 sampai MD10): pilihan daftar, isinya, mode
/// siang, dan persen untuk mengurutkan. Hanya membaca.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/buy_sell/siang.dart' show ubahSiang;
import '../../core/buy_sell/teks_siang.dart' show waktuHargaTerbaru;
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/pemindai_siang.dart';
import '../../core/seluler/daftar_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/catatan_maju.dart' show LingkupDaftar;
import '../../data/models/harga_siang.dart';
import '../../data/seluler/providers_seluler.dart';
import '../orbit/orbit_state.dart' show orbitSnapshotProvider;
import '../utama/data_utama.dart';
import 'data_tab_ihsg.dart';

/// MD1. Urutan pilihan di layar.
const List<LingkupDaftar> urutanDaftar = [
  LingkupDaftar.broker,
  LingkupDaftar.watchlist,
  LingkupDaftar.semua,
];

/// Nama pilihan.
String namaDaftar(LingkupDaftar d) => switch (d) {
  LingkupDaftar.broker => 'Broker',
  LingkupDaftar.watchlist => 'Watchlist',
  LingkupDaftar.semua => 'Semua',
};

/// Keterangan di bawah pilihan.
String keteranganDaftar(LingkupDaftar d) => switch (d) {
  LingkupDaftar.broker =>
    'Data brokernya dikumpulkan, paling banyak 10 saham.',
  LingkupDaftar.watchlist => 'Saham yang diberi bintang di app desktop.',
  LingkupDaftar.semua => 'Semua saham aktif.',
};

/// MD1. Bawaan Broker; diingat di HP, sama untuk tab IHSG, halaman daftar,
/// dan Ganti saham.
class PilihanDaftarNotifier extends Notifier<LingkupDaftar> {
  @override
  LingkupDaftar build() =>
      ref.watch(pengaturanSelulerProvider)?.pilihanDaftar ??
      LingkupDaftar.broker;

  /// Memilih daftar.
  void pilih(LingkupDaftar d) {
    state = d;
    ref
        .read(pengaturanSelulerProvider)
        ?.simpanPilihanDaftar(d)
        .catchError((Object _) {});
  }
}

/// Daftar yang dipilih.
final pilihanDaftarProvider =
    NotifierProvider<PilihanDaftarNotifier, LingkupDaftar>(
      PilihanDaftarNotifier.new,
    );

/// MD2. Saham aktif yang data brokernya dikumpulkan.
final kodeBrokerProvider = Provider<AsyncValue<List<String>>>(
  (ref) => ref
      .watch(watchlistProvider)
      .whenData(
        (daftar) => [
          for (final i in daftar)
            if (i.isActive != false &&
                !isIndeks(i.ticker) &&
                i.brokerCollect == true)
              i.ticker,
        ],
      ),
);

/// MD2. Isi satu daftar. MD10: Watchlist tetap [kodeWatchlistSayaProvider].
final kodeDaftarProvider =
    Provider.family<AsyncValue<List<String>>, LingkupDaftar>(
      (ref, d) => ref.watch(switch (d) {
        LingkupDaftar.broker => kodeBrokerProvider,
        LingkupDaftar.watchlist => kodeWatchlistSayaProvider,
        LingkupDaftar.semua => kodeWatchlistProvider,
      }),
    );

/// MI1, MU4. Waktu harga terbaru bila layar memakai harga siang; null = mode
/// malam.
final jamSiangProvider = Provider<DateTime?>((ref) {
  final siang = ref.watch(siangProvider);
  if (!pakaiHargaSiang(
    refDate: ref.watch(tanggalAcuanProvider),
    hariIni: siang.hariIni,
    status: siang.status,
  )) {
    return null;
  }
  return waktuHargaTerbaru(hargaSahamSaja(siang.harga), siang.hariIni);
});

/// Hari bursa dalam jam pemeriksaan, tetapi belum ada harga hari ini
/// (artboard 02d). Mode tetap malam (MI1).
final tanpaHargaHariIniProvider = Provider<bool>((ref) {
  final siang = ref.watch(siangProvider);
  final acuan = ref.watch(tanggalAcuanProvider);
  return siang.status == FreshnessStatus.kosong &&
      dalamJamPeriksaSiang(siang.sekarang) &&
      acuan != null &&
      kunciHari(acuan) < kunciHari(siang.hariIni);
});

/// MU6. Persen siang yang boleh dipakai: ada harga hari ini dan tidak janggal.
double? persenSiang(HargaSiang? h, DateTime hariIni) =>
    h == null || h.janggal || kunciHari(h.tanggal) != kunciHari(hariIni)
    ? null
    : ubahSiang(h);

/// Persen tiap [kode] untuk mengurutkan dan meringkas. Siang dari harga siang,
/// malam dari ubah penutupan server (`v_orbit_harian`).
final butirDaftarProvider =
    Provider.family<List<ButirUrut>, LingkupDaftar>((ref, d) {
      final kode = ref.watch(kodeDaftarProvider(d)).value ?? const [];
      return butirKode(ref, kode);
    });

/// [butirDaftarProvider] untuk deretan kode apa pun.
List<ButirUrut> butirKode(Ref ref, List<String> kode) {
  if (ref.watch(jamSiangProvider) != null) {
    final siang = ref.watch(siangProvider);
    return [
      for (final k in kode)
        (kode: k, persen: persenSiang(siang.harga[k], siang.hariIni)),
    ];
  }
  final orbit = ref.watch(orbitSnapshotProvider).value;
  final ubah = {
    if (orbit != null)
      for (final s in orbit.saham) s.kode: s.pada(0)?.ubahPct,
  };
  return [for (final k in kode) (kode: k, persen: ubah[k])];
}
