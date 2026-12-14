/// Keadaan antrean analisa otomatis di HP. Selama ada permintaan aktif, antrean
/// dibaca ulang tiap [selangPantauPermintaan]; begitu satu selesai, analisa
/// swing dibaca ulang.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/berita/hari_bursa.dart';
import '../../data/models/permintaan_analisa.dart';
import '../../data/repositories/permintaan_analisa_repository.dart';
import '../../data/seluler/providers_seluler.dart' show lapisanCacheProvider;
import '../swing/data_swing.dart';

/// Selang pantau selama ada permintaan aktif.
const Duration selangPantauPermintaan = Duration(seconds: 3);

/// Batas harian; sama dengan konstanta di `sql/016` (USULAN). Server yang
/// menegakkannya, app hanya menampilkan.
const int batasHarianAnalisa = 5;

/// Panjang daftar "Permintaan analisa".
const int hariDaftarPermintaan = 7;

/// Null = fitur tidak tersedia (mode contoh, atau belum dipasang). Dipasang di
/// `main_android.dart`.
final permintaanAnalisaRepositoryProvider =
    Provider<PermintaanAnalisaRepository?>((ref) => null);

/// Permintaan yang dipakai hari ini (WIB), dengan aturan yang sama dengan
/// server: batal, ditolak, dan bertanda tanpa kuota tidak dihitung.
int terpakaiHariIni(List<PermintaanAnalisa> daftar, DateTime sekarang) {
  final hari = tanggalWib(sekarang);
  return daftar
      .where(
        (p) =>
            tanggalWib(p.dibuat) == hari &&
            p.status != StatusPermintaan.batal &&
            p.status != StatusPermintaan.ditolak &&
            !p.tanpaKuota,
      )
      .length;
}

/// Permintaan terbaru untuk [kode]; [daftar] sudah terbaru dulu.
PermintaanAnalisa? permintaanTerbaru(
  List<PermintaanAnalisa> daftar,
  String kode,
) {
  for (final p in daftar) {
    if (p.ticker == kode) return p;
  }
  return null;
}

/// Daftar permintaan milik sendiri.
class PermintaanNotifier extends AsyncNotifier<List<PermintaanAnalisa>> {
  Timer? _pewaktu;
  final Set<String> _selesai = {};

  @override
  Future<List<PermintaanAnalisa>> build() async {
    ref.onDispose(() => _pewaktu?.cancel());
    final repo = ref.watch(permintaanAnalisaRepositoryProvider);
    if (repo == null) return const [];
    final daftar = await repo.terbaru(_sejak());
    _selesai.addAll([
      for (final p in daftar)
        if (p.status == StatusPermintaan.selesai) p.id,
    ]);
    if (ref.mounted) _jadwalkan(daftar);
    return daftar;
  }

  DateTime _sejak() => ref
      .read(waktuSekarangProvider)
      .subtract(const Duration(days: hariDaftarPermintaan));

  void _jadwalkan(List<PermintaanAnalisa> daftar) {
    _pewaktu?.cancel();
    if (daftar.any((p) => p.aktif)) {
      _pewaktu = Timer(selangPantauPermintaan, muat);
    }
  }

  /// Membaca ulang. Gagal membaca tidak menghapus daftar yang sudah tampil.
  Future<void> muat() async {
    final repo = ref.read(permintaanAnalisaRepositoryProvider);
    if (repo == null) return;
    final List<PermintaanAnalisa> daftar;
    try {
      daftar = await repo.terbaru(_sejak());
    } on Object catch (galat, jejak) {
      if (!ref.mounted) return;
      final lama = state.value;
      if (lama == null) {
        state = AsyncError(galat, jejak);
      } else {
        _jadwalkan(lama);
      }
      return;
    }
    if (!ref.mounted) return;
    state = AsyncData(daftar);
    var adaBaru = false;
    for (final p in daftar) {
      if (p.status == StatusPermintaan.selesai && _selesai.add(p.id)) {
        adaBaru = true;
      }
    }
    if (adaBaru) {
      // Buang hasil yang diambil di belakang layar sebelum analisa baru ada.
      ref.read(lapisanCacheProvider)?.buangHasilTunggu();
      ref.invalidate(swingDasarProvider);
      ref.invalidate(swingStatusDasarProvider);
    }
    _jadwalkan(daftar);
  }

  /// Mengirim permintaan untuk [kode]. Melempar [KirimGagal].
  Future<void> kirim(String kode) async {
    final repo = ref.read(permintaanAnalisaRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.kirim(kode);
    } finally {
      if (ref.mounted) await muat();
    }
  }

  /// Membatalkan permintaan antre.
  Future<void> batalkan(String id) async {
    final repo = ref.read(permintaanAnalisaRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.batalkan(id);
    } finally {
      if (ref.mounted) await muat();
    }
  }
}

/// Antrean permintaan.
/// Dibuang saat tidak ada layar yang memakai (mis. sesudah keluar akun).
final permintaanAnalisaProvider =
    AsyncNotifierProvider.autoDispose<
      PermintaanNotifier,
      List<PermintaanAnalisa>
    >(PermintaanNotifier.new, retry: (_, _) => null);
