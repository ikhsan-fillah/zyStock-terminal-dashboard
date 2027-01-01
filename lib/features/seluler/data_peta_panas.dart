/// Sumber data Peta panas di HP (UX2). Satu sumber: snapshot Orbit
/// (`v_orbit_harian`), yang sudah dimuat Saring saham. Ubah harian dihitung
/// server (K3); app hanya membaca. USULAN: view ubah harian per saham khusus
/// Peta panas dicatat di `docs/permintaan-skema.md` bila Orbit terlalu lambat.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/siang.dart' show ubahSiang;
import '../../core/buy_sell/status_siang.dart';
import '../../core/seluler/peta_panas.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/warna_peta_panas.dart';
import '../orbit/orbit_state.dart' show orbitSnapshotProvider, statusOrbit;
import '../utama/data_utama.dart' show tanggalAcuanProvider;
import 'data_daftar_saham.dart' show jamSiangProvider;
import 'data_tab_ihsg.dart' show kodeWatchlistSayaProvider;

/// Isi Peta panas yang sudah siap dipakai widget.
typedef DataPetaPanas = ({
  List<KotakPeta> kotak,
  DateTime? tanggal,
  FreshnessStatus status,

  /// MP1. Waktu harga siang; null = persen dari penutupan.
  DateTime? jam,
});

/// Kotak per saham beserta tanggal dan status datanya. Watchlist saya yang
/// belum terbaca dianggap kosong dulu (bingkai muncul setelah terbaca).
final dataPetaPanasProvider = Provider<AsyncValue<DataPetaPanas>>((ref) {
  final orbit = ref.watch(orbitSnapshotProvider);
  final saya = ref.watch(kodeWatchlistSayaProvider).value ?? const <String>[];
  final acuan = ref.watch(tanggalAcuanProvider);
  final jam = ref.watch(jamSiangProvider);
  final siang = jam == null ? null : ref.watch(siangProvider);
  return orbit.whenData((d) {
    final kotak = susunKotak(d, saya.toSet());
    return (
      kotak: siang == null
          ? kotak
          : [for (final k in kotak) _kotakSiang(k, siang)],
      tanggal: d.tanggalAcuan,
      status: siang == null ? statusOrbit(d, acuan) : siang.status,
      jam: jam,
    );
  });
});

// MP1, MP4, MU6. Keadaan dan persen memakai aturan yang sama dengan desktop.
KotakPeta _kotakSiang(KotakPeta k, DataSiang siang) {
  final h = siang.harga[k.kode];
  final keadaan = keadaanSaham(
    kode: k.kode,
    pilihan: k.watchlistSaya,
    harga: h,
    putaran: siang.putaran,
    status: siang.status,
    sekarang: siang.sekarang,
  );
  final ada = h != null && keadaan.jenis != JenisKeadaan.belumTransaksi;
  return KotakPeta(
    kode: k.kode,
    persen: ada && !h.janggal ? ubahSiang(h) : null,
    watchlistSaya: k.watchlistSaya,
    adaB: k.adaB,
    belumTerambil: keadaan.jenis == JenisKeadaan.belumTerambil,
    janggal: ada && h.janggal,
  );
}

/// MP2. Jumlah saham per tingkat warna, urut [TingkatPetaPanas].
List<int> hitungTingkat(Iterable<KotakPeta> kotak) {
  final n = List.filled(TingkatPetaPanas.values.length, 0);
  for (final k in kotak) {
    final t = tingkatPetaPanas(k.persen);
    if (t != null) n[t.index]++;
  }
  return n;
}
