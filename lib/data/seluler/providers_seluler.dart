/// Provider penyimpanan HP dan override yang dipasang `main_android.dart`.
/// Provider desktop tidak diubah.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../bersama/saham_terpilih.dart';
import '../../core/config/app_config.dart';
import '../../core/seluler/riwayat_cari.dart';
import '../../core/seluler/susunan_ihsg.dart';
import '../repositories/chat_hp_repository.dart';
import '../repositories/harga_repository.dart';
import '../repositories/harga_repository_contoh.dart';
import '../repositories/harga_repository_live.dart';
import '../repositories/providers.dart';
import '../repositories/providers_chat_hp.dart';
import '../repositories/swing_repository.dart';
import '../repositories/swing_repository_contoh.dart';
import '../repositories/swing_repository_live.dart';
import '../repositories/watchlist_repository.dart';
import '../repositories/watchlist_repository_contoh.dart';
import '../repositories/watchlist_repository_live.dart';
import '../supabase/supabase_client_provider.dart';
import 'cache_json.dart';
import 'chat_hp_cache.dart';
import 'lapisan_cache.dart';
import 'pengaturan_seluler.dart';
import 'pengirim_notifikasi.dart';
import 'repositori_cache.dart';
import 'sistem_android.dart';
import 'tugas_latar.dart';

/// Cache berkas, null bila tidak tersedia (app tetap jalan tanpa cache).
final cacheJsonProvider = Provider<CacheJson?>((ref) => null);

/// Pengaturan, null bila tidak tersedia.
final pengaturanSelulerProvider = Provider<PengaturanSeluler?>((ref) => null);

/// Berkas bersama isolate latar (penanda keluar, log galat). Null di tes.
final berkasSelulerProvider = Provider<BerkasSeluler?>((ref) => null);

/// Notifikasi lokal. Null di tes dan bila plugin tidak tersedia.
final pengirimNotifikasiProvider = Provider<PengirimNotifikasi?>((ref) => null);

/// Pekerjaan berkala. Null di tes.
final penjadwalLatarProvider = Provider<PenjadwalLatar?>((ref) => null);

/// Status baterai dan versi. Null di tes.
final sistemHpProvider = Provider<SistemHp?>((ref) => null);

/// Memakai sesi yang disegarkan isolate latar. Bawaan: tidak ada apa-apa.
final pakaiSesiLatarProvider = Provider<Future<void> Function()>(
  (ref) => () async {},
);

/// Mendengarkan kabar isolate latar; hasilnya melepas pendengar.
final dengarLatarProvider =
    Provider<void Function() Function(void Function())?>((ref) => null);

/// Lapisan cache. Null tanpa cache atau di mode sample.
final lapisanCacheProvider = Provider<LapisanCache?>((ref) {
  final cache = ref.watch(cacheJsonProvider);
  if (cache == null || ref.watch(appConfigProvider).mode != ModeData.live) {
    return null;
  }
  final auth = ref.watch(authRepositoryProvider);
  final lapisan = LapisanCache(
    cache: cache,
    pemilik: () => auth.sesiSaatIni?.userId,
  );
  ref.onDispose(lapisan.dispose);
  return lapisan;
});

/// Repositori live di balik cache (diganti tiruan di tes).
final hargaAsalProvider = Provider<HargaRepository>(
  (ref) => HargaRepositoryLive(ref.watch(supabaseClientProvider)),
);

/// Watchlist live di balik cache.
final watchlistAsalProvider = Provider<WatchlistRepository>(
  (ref) => WatchlistRepositoryLive(ref.watch(supabaseClientProvider)),
);

/// Swing live di balik cache.
final swingAsalProvider = Provider<SwingRepository>(
  (ref) => SwingRepositoryLive(ref.watch(supabaseClientProvider)),
);

/// Riwayat saham yang dibuka (UX1c): disimpan lokal lewat pengaturan, tidak
/// ke server. Tanpa penyimpanan, riwayat hanya hidup selama app berjalan.
class RiwayatCariNotifier extends Notifier<RiwayatCari> {
  @override
  RiwayatCari build() =>
      ref.read(pengaturanSelulerProvider)?.riwayatCari ?? const RiwayatCari();

  /// Mencatat [kode] sebagai baru dibuka. Gagal menyimpan tidak mengganggu.
  void catat(String kode) {
    final baru = state.tambah(kode, ref.read(waktuSekarangProvider));
    if (identical(baru, state)) return;
    state = baru;
    _simpan(baru);
  }

  /// Menghapus seluruh riwayat.
  void hapusSemua() {
    state = state.hapusSemua();
    _simpan(state);
  }

  void _simpan(RiwayatCari r) => ref
      .read(pengaturanSelulerProvider)
      ?.simpanRiwayatCari(r)
      .catchError((Object _) {});
}

/// Riwayat Cari.
final riwayatCariProvider = NotifierProvider<RiwayatCariNotifier, RiwayatCari>(
  RiwayatCariNotifier.new,
);

/// Susunan kartu tab IHSG (UX5): disimpan lokal lewat pengaturan, tidak ke
/// server. Tanpa penyimpanan, susunan hanya hidup selama app berjalan. Bukan
/// data milik akun, jadi tidak dihapus saat keluar akun.
class SusunanIhsgNotifier extends Notifier<SusunanIhsg> {
  @override
  SusunanIhsg build() =>
      ref.read(pengaturanSelulerProvider)?.susunanIhsg ?? SusunanIhsg.bawaan;

  /// Memindahkan kartu di indeks [dari] ke indeks akhir [ke].
  void pindah(int dari, int ke) => _ganti(state.pindah(dari, ke));

  /// Menampilkan atau menyembunyikan [kartu].
  void atur(KartuTabIhsg kartu, {required bool tampil}) =>
      _ganti(state.atur(kartu, tampil: tampil));

  /// Kembali ke susunan awal.
  void kembalikan() => _ganti(state.kembalikan());

  void _ganti(SusunanIhsg baru) {
    if (identical(baru, state)) return;
    state = baru;
    ref
        .read(pengaturanSelulerProvider)
        ?.simpanSusunanIhsg(baru)
        .catchError((Object _) {});
  }
}

/// Susunan kartu tab IHSG.
final susunanIhsgProvider = NotifierProvider<SusunanIhsgNotifier, SusunanIhsg>(
  SusunanIhsgNotifier.new,
);

/// Saham terpilih yang diingat antar pembukaan app.
class SahamTerpilihSeluler extends SahamTerpilihNotifier {
  @override
  String build() =>
      ref.watch(pengaturanSelulerProvider)?.sahamTerakhir ?? super.build();

  @override
  void pilih(String kode) {
    super.pilih(kode);
    // Detail saham dibuka dari mana pun (kartu, Cari, Analisa): masuk riwayat.
    ref.read(riwayatCariProvider.notifier).catat(kode);
    // Gagal menyimpan pengaturan tidak boleh mengganggu pemilihan.
    ref
        .read(pengaturanSelulerProvider)
        ?.simpanSahamTerakhir(kode)
        .catchError((Object _) {});
  }
}

/// Override app HP: pengaturan, cache, dan repositori bercache.
List<Override> overridePenyimpanan({
  required CacheJson? cache,
  required PengaturanSeluler? pengaturan,
}) => [
  cacheJsonProvider.overrideWithValue(cache),
  pengaturanSelulerProvider.overrideWithValue(pengaturan),
  sahamTerpilihProvider.overrideWith(SahamTerpilihSeluler.new),
  hargaRepositoryProvider.overrideWith((ref) {
    if (ref.watch(appConfigProvider).mode == ModeData.sample) {
      return const HargaRepositoryContoh();
    }
    final asal = ref.watch(hargaAsalProvider);
    final lapisan = ref.watch(lapisanCacheProvider);
    return lapisan == null ? asal : HargaRepositoryCache(asal, lapisan);
  }),
  watchlistRepositoryProvider.overrideWith((ref) {
    if (ref.watch(appConfigProvider).mode == ModeData.sample) {
      return WatchlistRepositoryContoh();
    }
    final asal = ref.watch(watchlistAsalProvider);
    final lapisan = ref.watch(lapisanCacheProvider);
    return lapisan == null ? asal : WatchlistRepositoryCache(asal, lapisan);
  }),
  chatHpRepositoryProvider.overrideWith((ref) {
    final asal = chatHpUntukMode(ref);
    if (asal is! ChatHpRepositoryLive) return asal;
    final lapisan = ref.watch(lapisanCacheProvider);
    return lapisan == null ? asal : ChatHpRepositoryCache(asal, lapisan);
  }),
  swingRepositoryProvider.overrideWith((ref) {
    if (ref.watch(appConfigProvider).mode == ModeData.sample) {
      return const SwingRepositoryContoh();
    }
    final asal = ref.watch(swingAsalProvider);
    final lapisan = ref.watch(lapisanCacheProvider);
    return lapisan == null ? asal : SwingRepositoryCache(asal, lapisan);
  }),
];
