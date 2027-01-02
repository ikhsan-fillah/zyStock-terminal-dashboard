/// Composition root repositori: satu-satunya tempat yang memilih implementasi
/// live atau contoh berdasarkan [AppConfig].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/keadaan_broker.dart';
import '../../core/config/app_config.dart';
import '../supabase/supabase_client_provider.dart';
import 'backfill_repository.dart';
import 'backfill_repository_contoh.dart';
import 'backfill_repository_live.dart';
import 'berita_repository.dart';
import 'berita_repository_contoh.dart';
import 'berita_repository_live.dart';
import 'fundamental_repository.dart';
import 'fundamental_repository_contoh.dart';
import 'fundamental_repository_live.dart';
import 'log_berita_repository.dart';
import 'penanda_berita_repository.dart';
import 'log_berita_repository_contoh.dart';
import 'log_berita_repository_live.dart';
import 'broker_lanjutan_repository.dart';
import 'broker_lanjutan_repository_contoh.dart';
import 'broker_lanjutan_repository_live.dart';
import 'broker_master_repository.dart';
import 'broker_master_repository_contoh.dart';
import 'broker_master_repository_live.dart';
import 'broker_repository.dart';
import 'broker_repository_contoh.dart';
import 'broker_repository_live.dart';
import 'harga_repository.dart';
import 'harga_siang_repository.dart';
import 'harga_siang_repository_contoh.dart';
import 'harga_siang_repository_live.dart';
import 'harian_saham_repository.dart';
import 'harian_saham_repository_contoh.dart';
import 'harian_saham_repository_live.dart';
import 'kategori_broker_repository.dart';
import 'kondisi_jenuh_repository.dart';
import 'kondisi_jenuh_repository_contoh.dart';
import 'kondisi_jenuh_repository_live.dart';
import 'orbit_repository.dart';
import 'run_harian_repository.dart';
import 'orbit_repository_contoh.dart';
import 'orbit_repository_live.dart';
import 'kategori_broker_repository_contoh.dart';
import 'kategori_broker_repository_live.dart';
import 'harga_repository_contoh.dart';
import 'harga_repository_live.dart';
import 'ml_repository.dart';
import 'ml_repository_contoh.dart';
import 'ml_repository_live.dart';
import 'auth_repository.dart';
import 'auth_repository_contoh.dart';
import 'auth_repository_live.dart';
import 'catatan_maju_repository.dart';
import 'catatan_maju_repository_contoh.dart';
import 'catatan_maju_repository_live.dart';
import 'cek_koneksi_repository.dart';
import 'cek_koneksi_repository_contoh.dart';
import 'cek_koneksi_repository_live.dart';
import 'sumber_data_repository.dart';
import 'sumber_data_repository_contoh.dart';
import 'sumber_data_repository_live.dart';
import 'swing_repository.dart';
import 'swing_repository_contoh.dart';
import 'swing_repository_live.dart';
import 'universe_repository.dart';
import 'universe_repository_contoh.dart';
import 'universe_repository_live.dart';
import 'watchlist_repository.dart';
import 'watchlist_repository_contoh.dart';
import 'watchlist_repository_live.dart';

/// Konfigurasi aplikasi. Uji menimpanya dengan `overrideWithValue`.
final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.dariLingkungan(),
);

/// Repositori sumber data sesuai mode. Mode tak dikenal jatuh ke live karena
/// layar galat env sudah mencegah aplikasi sampai ke sini.
final sumberDataRepositoryProvider = Provider<SumberDataRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const SumberDataRepositoryContoh(),
    ModeData.live || null => const SumberDataRepositoryLive(),
  };
});

/// Repositori autentikasi sesuai mode. Mode sample tidak memakai Supabase dan
/// tidak butuh login.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const AuthRepositoryContoh(),
    ModeData.live ||
    null => AuthRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori smoke test koneksi (rute debug /cek).
final cekKoneksiRepositoryProvider = Provider<CekKoneksiRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const CekKoneksiRepositoryContoh(),
    ModeData.live ||
    null => CekKoneksiRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Galat saat menyiapkan koneksi di main() (null = baik). Dipasang lewat
/// override; pesannya tidak memuat detail yang bisa membocorkan kunci.
final galatBootstrapProvider = Provider<String?>((ref) => null);

/// Repositori harga sesuai mode.
final hargaRepositoryProvider = Provider<HargaRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const HargaRepositoryContoh(),
    ModeData.live ||
    null => HargaRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Pemuat aset contoh harga siang; null = tanpa data. Dipasang `main` di mode
/// sample.
final muatContohSiangProvider = Provider<Future<String> Function(String)?>(
  (ref) => null,
);

/// Repositori harga siang dan peringkat kekuatan sesuai mode.
final hargaSiangRepositoryProvider = Provider<HargaSiangRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => HargaSiangRepositoryContoh(
      ref.watch(muatContohSiangProvider),
    ),
    ModeData.live ||
    null => HargaSiangRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori tab BUY SELL (CM1) sesuai mode.
final catatanMajuRepositoryProvider = Provider<CatatanMajuRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => CatatanMajuRepositoryContoh(
      ref.watch(muatContohSiangProvider),
    ),
    ModeData.live ||
    null => CatatanMajuRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori daftar saham ber-data (universe watchlist Detail) sesuai mode.
final universeRepositoryProvider = Provider<UniverseRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const UniverseRepositoryContoh(),
    ModeData.live ||
    null => UniverseRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori angka harian semua saham (Pemindai, Peta panas) sesuai mode.
final harianSahamRepositoryProvider = Provider<HarianSahamRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const HarianSahamRepositoryContoh(),
    ModeData.live ||
    null => HarianSahamRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori kondisi jenuh bawah semua saham (JB17) sesuai mode. Sample
/// menghitungnya dari bar contoh.
final kondisiJenuhRepositoryProvider = Provider<KondisiJenuhRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const KondisiJenuhRepositoryContoh(),
    ModeData.live ||
    null => KondisiJenuhRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori kategori broker BIG dan RITEL sesuai mode.
final kategoriBrokerRepositoryProvider = Provider<KategoriBrokerRepository>((
  ref,
) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const KategoriBrokerRepositoryContoh(),
    ModeData.live ||
    null => KategoriBrokerRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori watchlist sesuai mode.
final watchlistRepositoryProvider = Provider<WatchlistRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => WatchlistRepositoryContoh(),
    ModeData.live ||
    null => WatchlistRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori ML sesuai mode.
final mlRepositoryProvider = Provider<MlRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const MlRepositoryContoh(),
    ModeData.live ||
    null => MlRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Keadaan data broker contoh yang dipaksakan lewat pemilih debug (hanya mode
/// sample). Null = lengkap. Tidak berpengaruh di mode live.
class KeadaanBrokerContohNotifier extends Notifier<KeadaanBroker?> {
  @override
  KeadaanBroker? build() => null;

  /// Memaksa [keadaan] (null = kembali ke lengkap).
  void paksa(KeadaanBroker? keadaan) => state = keadaan;
}

/// Keadaan broker contoh yang dipaksakan (pemilih debug).
final keadaanBrokerContohProvider =
    NotifierProvider<KeadaanBrokerContohNotifier, KeadaanBroker?>(
      KeadaanBrokerContohNotifier.new,
    );

/// Repositori broker sesuai mode. Live membaca `broker_daily` (kosong sejak
/// 18 Nov 2026); sample memakai data contoh sesuai keadaan yang dipaksakan.
final brokerRepositoryProvider = Provider<BrokerRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => BrokerRepositoryContoh(
      keadaan: ref.watch(keadaanBrokerContohProvider) ?? KeadaanBroker.lengkap,
    ),
    ModeData.live ||
    null => BrokerRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori fundamental sesuai mode. Live membaca empat tabel
/// `fundamental_*` (masih kosong); sample memakai data karangan.
final fundamentalRepositoryProvider = Provider<FundamentalRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const FundamentalRepositoryContoh(),
    ModeData.live ||
    null => FundamentalRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori broker lanjutan (kelompok dan net harian) sesuai mode.
final brokerLanjutanRepositoryProvider = Provider<BrokerLanjutanRepository>((
  ref,
) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const BrokerLanjutanRepositoryContoh(),
    ModeData.live ||
    null => BrokerLanjutanRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori swing sesuai mode. Live membaca `swing_analisa` (B1); sample memakai
/// analisa contoh.
final swingRepositoryProvider = Provider<SwingRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return mode == ModeData.sample
      ? const SwingRepositoryContoh()
      : SwingRepositoryLive(ref.watch(supabaseClientProvider));
});

/// Repositori berita sesuai mode. Live membaca `news_item` dan `news_ticker`
/// (skema baru); sample memakai berita contoh.
final beritaRepositoryProvider = Provider<BeritaRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const BeritaRepositoryContoh(),
    ModeData.live ||
    null => BeritaRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Status backfill riwayat saham baru sesuai mode (baca-saja).
final backfillRepositoryProvider = Provider<BackfillRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const BackfillRepositoryContoh(),
    ModeData.live ||
    null => BackfillRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Log pengambilan berita sesuai mode (membedakan "0" dan "-").
final logBeritaRepositoryProvider = Provider<LogBeritaRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const LogBeritaRepositoryContoh(),
    ModeData.live ||
    null => LogBeritaRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Riwayat run harian `run_log` sesuai mode (baca-saja).
final runHarianRepositoryProvider = Provider<RunHarianRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const RunHarianRepositoryContoh(),
    ModeData.live ||
    null => RunHarianRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori data Orbit sesuai mode.
final orbitRepositoryProvider = Provider<OrbitRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const OrbitRepositoryContoh(),
    ModeData.live ||
    null => OrbitRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Penanda perubahan berita untuk pembaruan otomatis (hanya mode live; klien
/// Supabase baru dibaca saat dipakai).
final penandaBeritaRepositoryProvider = Provider<PenandaBeritaRepository>(
  (ref) => PenandaBeritaRepository(ref.watch(supabaseClientProvider)),
);

/// Nama sekuritas per kode broker.
final brokerMasterRepositoryProvider = Provider<BrokerMasterRepository>((ref) {
  return switch (ref.watch(appConfigProvider).mode) {
    ModeData.sample => const BrokerMasterRepositoryContoh(),
    ModeData.live ||
    null => BrokerMasterRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});
