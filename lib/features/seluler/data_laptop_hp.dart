/// Keadaan antrean "ke laptop" di HP (PUTUSAN Ikhsan 18 Des 2026): analisa
/// versi B satu saham dan analisa saham naik tinggi dikerjakan app desktop
/// yang terbuka di laptop. HP hanya mengantrekan, membatalkan, dan memantau.
/// Selama ada permintaan aktif, antrean dibaca ulang tiap
/// [selangPantauLaptop].
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../data/models/permintaan_laptop.dart';
import '../../data/repositories/permintaan_laptop_repository.dart';
import '../../data/repositories/providers_laptop.dart';
import 'kontrol_cache.dart' show bacaUlangAnalisa;

export '../../data/repositories/providers_laptop.dart'
    show permintaanLaptopRepositoryProvider;

/// Selang pantau selama ada permintaan aktif (disetujui Ikhsan 18 Des 2026; bisa diganti Realtime,
/// tabelnya masuk publikasi di SQL 020).
const Duration selangPantauLaptop = Duration(seconds: 3);

/// Daftar permintaan dibaca sejauh ini ke belakang (disetujui Ikhsan 18 Des 2026).
const Duration jangkauanDaftarLaptop = Duration(days: 2);

/// Permintaan aktif atau terbaru untuk [jenis] (dan [kode] untuk versi B);
/// [daftar] sudah terbaru dulu. Aktif didahulukan.
PermintaanLaptop? permintaanLaptopTerbaru(
  List<PermintaanLaptop> daftar,
  JenisLaptop jenis, {
  String? kode,
}) {
  PermintaanLaptop? pertama;
  for (final p in daftar) {
    if (p.jenis != jenis || (jenis == JenisLaptop.b && p.ticker != kode)) {
      continue;
    }
    if (p.aktif) return p;
    pertama ??= p;
  }
  return pertama;
}

/// Daftar permintaan ke laptop milik sendiri, dua hari terakhir.
class PermintaanLaptopNotifier extends AsyncNotifier<List<PermintaanLaptop>> {
  Timer? _pewaktu;

  /// Permintaan yang sudah diketahui selesai.
  final _selesai = <String>{};

  @override
  Future<List<PermintaanLaptop>> build() async {
    ref.onDispose(() => _pewaktu?.cancel());
    final repo = ref.watch(permintaanLaptopRepositoryProvider);
    if (repo == null) return const [];
    final daftar = await repo.terbaru(_sejak());
    if (ref.mounted) {
      _serapSelesai(daftar);
      _jadwalkan(daftar);
    }
    return daftar;
  }

  DateTime _sejak() =>
      ref.read(waktuSekarangProvider).subtract(jangkauanDaftarLaptop);

  /// Laptop menyimpan analisa SEBELUM menandai permintaan selesai, jadi saat
  /// ada yang selesai, analisa di HP dibaca ulang. Di HP tidak ada pembacaan
  /// berkala, sehingga tanpa ini analisanya tidak muncul.
  void _serapSelesai(List<PermintaanLaptop> daftar) {
    var adaBaru = false;
    for (final p in daftar) {
      if (p.status == StatusLaptop.selesai && _selesai.add(p.id)) {
        adaBaru = true;
      }
    }
    if (adaBaru) bacaUlangAnalisa(ref.container);
  }

  void _jadwalkan(List<PermintaanLaptop> daftar) {
    _pewaktu?.cancel();
    if (daftar.any((p) => p.aktif)) {
      _pewaktu = Timer(selangPantauLaptop, () {
        // AL12: di latar antrean tidak dibaca.
        switch (WidgetsBinding.instance.lifecycleState) {
          case AppLifecycleState.hidden ||
              AppLifecycleState.paused ||
              AppLifecycleState.detached:
            _jadwalkan(daftar);
          case _:
            muat();
        }
      });
    }
  }

  /// Membaca ulang. Gagal membaca tidak menghapus daftar yang sudah tampil.
  Future<void> muat() async {
    final repo = ref.read(permintaanLaptopRepositoryProvider);
    if (repo == null) return;
    final List<PermintaanLaptop> daftar;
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
    _serapSelesai(daftar);
    state = AsyncData(daftar);
    _jadwalkan(daftar);
  }

  /// Mengantrekan permintaan. Melempar [KirimLaptopGagal].
  Future<void> kirim(JenisLaptop jenis, {String? ticker}) async {
    final repo = ref.read(permintaanLaptopRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.kirim(jenis, ticker: ticker);
    } finally {
      if (ref.mounted) await muat();
    }
  }

  /// Membatalkan permintaan yang masih antre atau menunggu pilihan.
  Future<void> batalkan(String id) async {
    final repo = ref.read(permintaanLaptopRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.batalkan(id);
    } finally {
      if (ref.mounted) await muat();
    }
  }
}

/// Dibuang saat tidak ada layar yang memakai (mis. sesudah keluar akun).
final permintaanLaptopProvider =
    AsyncNotifierProvider.autoDispose<
      PermintaanLaptopNotifier,
      List<PermintaanLaptop>
    >(PermintaanLaptopNotifier.new, retry: (_, _) => null);
