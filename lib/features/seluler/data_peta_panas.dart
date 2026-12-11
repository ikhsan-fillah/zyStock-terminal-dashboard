/// Sumber data Peta panas di HP (UX2). Satu sumber: snapshot Orbit
/// (`v_orbit_harian`), yang sudah dimuat Saring saham. Ubah harian dihitung
/// server (K3); app hanya membaca. USULAN: view ubah harian per saham khusus
/// Peta panas dicatat di `docs/permintaan-skema.md` bila Orbit terlalu lambat.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/seluler/peta_panas.dart';
import '../../core/status/freshness_status.dart';
import '../orbit/orbit_state.dart' show orbitSnapshotProvider, statusOrbit;
import '../utama/data_utama.dart' show tanggalAcuanProvider;
import 'data_tab_ihsg.dart' show kodeWatchlistBrokerProvider;

/// Isi Peta panas yang sudah siap dipakai widget.
typedef DataPetaPanas = ({
  List<KotakPeta> kotak,
  DateTime? tanggal,
  FreshnessStatus status,
});

/// Kotak per saham beserta tanggal dan status datanya. Watchlist saya yang
/// belum terbaca dianggap kosong dulu (bingkai muncul setelah terbaca).
final dataPetaPanasProvider = Provider<AsyncValue<DataPetaPanas>>((ref) {
  final orbit = ref.watch(orbitSnapshotProvider);
  final saya = ref.watch(kodeWatchlistBrokerProvider).value ?? const <String>[];
  final acuan = ref.watch(tanggalAcuanProvider);
  return orbit.whenData(
    (d) => (
      kotak: susunKotak(d, saya.toSet()),
      tanggal: d.tanggalAcuan,
      status: statusOrbit(d, acuan),
    ),
  );
});
