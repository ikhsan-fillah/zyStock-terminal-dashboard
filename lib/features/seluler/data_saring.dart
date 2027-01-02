/// Data "Saring saham" app HP. Angka chip dan daftarnya berasal dari
/// `orbitSnapshotProvider`, provider yang sama dengan tab Orbit desktop.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/kategori_broker.dart';
import '../../core/pemindai/daftar_jenuh.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/seluler/jenuh_hp.dart';
import '../../core/seluler/saring.dart';
import '../../core/status/freshness_status.dart';
import '../detail/broker/data_broker.dart' show kategoriBrokerProvider;
import '../detail/jenuh_bawah/data_jenuh_bawah.dart'
    show jenuhBawahDimatikanProvider;
import '../ihsg/data_pemindai.dart'
    show barisPemindaiProvider, kondisiJenuhProvider;
import '../utama/data_utama.dart' show tanggalAcuanProvider;
import '../watchlist/data_universe.dart' show daftarUniverseProvider;

/// Chip yang dipilih, dipakai bagian di tab IHSG dan layar lengkap. Awalnya
/// "Akum" (PUTUSAN 8 Des 2026).
class PilihanSaringNotifier extends Notifier<PilihanSaring> {
  @override
  PilihanSaring build() => PilihanSaring.akum;

  /// Mengganti chip.
  void pilih(PilihanSaring p) => state = p;
}

/// Chip saringan aktif.
final pilihanSaringProvider =
    NotifierProvider<PilihanSaringNotifier, PilihanSaring>(
      PilihanSaringNotifier.new,
    );

/// HJ9. Chip "Jenuh bawah" dipilih. Terpisah dari [PilihanSaring], yang
/// terikat ke `FilterOrbit`.
class SaringJenuhNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Memilih atau melepas.
  void atur(bool aktif) => state = aktif;
}

/// Apakah chip jenuh bawah aktif.
final saringJenuhProvider = NotifierProvider<SaringJenuhNotifier, bool>(
  SaringJenuhNotifier.new,
);

/// HJ10. Blok jumlah yang diketuk; null = semua kondisi.
class SaringKondisiNotifier extends Notifier<KondisiJenuh?> {
  @override
  KondisiJenuh? build() => null;

  /// Menyaring [k], atau melepas bila sudah aktif.
  void ketuk(KondisiJenuh k) => state = state == k ? null : k;
}

/// Kondisi yang disaring.
final saringKondisiProvider =
    NotifierProvider<SaringKondisiNotifier, KondisiJenuh?>(
      SaringKondisiNotifier.new,
    );

/// HJ10. Urutan daftar.
class UrutanJenuhHpNotifier extends Notifier<UrutanJenuhHp> {
  @override
  UrutanJenuhHp build() => UrutanJenuhHp.terbaru;

  /// Mengganti urutan.
  void pilih(UrutanJenuhHp u) => state = u;
}

/// Urutan aktif.
final urutanJenuhHpProvider =
    NotifierProvider<UrutanJenuhHpNotifier, UrutanJenuhHp>(
      UrutanJenuhHpNotifier.new,
    );

/// Keadaan daftar jenuh bawah. [ringkas] null = tidak ada angka, ditulis "-".
typedef KeadaanJenuhHp = ({
  FreshnessStatus status,
  RingkasJenuh? ringkas,
  List<BarisPemindai> semua,
  DateTime? tanggal,
  bool memuat,
  bool gagalDaftar,
  bool gagalKondisi,
});

/// HJ9 dan HJ12: angka chip, blok, dan status, dari daftar yang sama dengan
/// Pemindai desktop.
final keadaanJenuhHpProvider = Provider<KeadaanJenuhHp>((ref) {
  KeadaanJenuhHp tanpa(
    FreshnessStatus status, {
    bool memuat = false,
    bool gagalDaftar = false,
    bool gagalKondisi = false,
  }) => (
    status: status,
    ringkas: null,
    semua: const [],
    tanggal: null,
    memuat: memuat,
    gagalDaftar: gagalDaftar,
    gagalKondisi: gagalKondisi,
  );

  if (ref.watch(jenuhBawahDimatikanProvider)) {
    return tanpa(FreshnessStatus.dimatikan);
  }
  final daftar = ref.watch(barisPemindaiProvider);
  // JB17: galat baca kondisi tidak menggagalkan daftar, jadi dilihat sendiri.
  final kondisi = ref.watch(kondisiJenuhProvider);
  final semua = daftar.value;
  if (semua == null) {
    final gagal = daftar.hasError && !daftar.isLoading;
    return tanpa(
      FreshnessStatus.kosong,
      memuat: !gagal,
      gagalDaftar: gagal,
    );
  }
  if (kondisi.hasError && !kondisi.isLoading) {
    return tanpa(FreshnessStatus.kosong, gagalKondisi: true);
  }
  final status = statusJenuh(semua, acuan: ref.watch(tanggalAcuanProvider));
  return (
    status: status,
    ringkas: status == FreshnessStatus.kosong ? null : ringkasJenuh(semua),
    semua: semua,
    tanggal: tanggalJenuh(semua),
    memuat: false,
    gagalDaftar: false,
    gagalKondisi: false,
  );
});

/// Segmen BIG atau RITEL.
class SisiBrokerNotifier extends Notifier<SisiBroker> {
  @override
  SisiBroker build() => SisiBroker.big;

  /// Mengganti sisi.
  void pilih(SisiBroker s) => state = s;
}

/// Sisi broker aktif.
final sisiBrokerProvider = NotifierProvider<SisiBrokerNotifier, SisiBroker>(
  SisiBrokerNotifier.new,
);

/// Satu saham B dan kategorinya (null = tidak ada baris di server).
typedef SahamB = ({String kode, KategoriBroker? kategori});

/// Semua saham ber-B urut kode, termasuk yang belum punya data.
final sahamBProvider = Provider<AsyncValue<List<SahamB>>>((ref) {
  final universe = ref.watch(daftarUniverseProvider);
  final kategori = ref.watch(kategoriBrokerProvider);
  final daftar = universe.value;
  if (daftar == null) {
    return universe.hasError && !universe.isLoading
        ? AsyncValue.error(universe.error!, universe.stackTrace!)
        : const AsyncValue.loading();
  }
  final peta = kategori.value;
  if (peta == null) return const AsyncValue.loading();
  final kode = [
    for (final u in daftar)
      if (u.adaB) u.kode,
  ]..sort();
  return AsyncValue.data([for (final k in kode) (kode: k, kategori: peta[k])]);
});
