/// Keadaan segmen Jurnal di HP. Angkanya memakai `jurnalProvider` yang sama
/// dengan desktop; di sini hanya pilihan segmen dan saringan yang diingat.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/seluler/pengaturan_seluler.dart';
import '../../data/seluler/providers_seluler.dart';

/// Segmen tab Analisa.
enum SegmenAnalisa {
  /// Daftar analisa.
  analisa('Analisa'),

  /// Jurnal.
  jurnal('Jurnal');

  const SegmenAnalisa(this.label);

  /// Tulisan segmen.
  final String label;
}

/// Segmen aktif. Tidak disimpan: app dibuka di segmen Analisa.
class SegmenAnalisaNotifier extends Notifier<SegmenAnalisa> {
  @override
  SegmenAnalisa build() => SegmenAnalisa.analisa;

  /// Pindah segmen.
  void pilih(SegmenAnalisa segmen) => state = segmen;
}

/// Segmen tab Analisa yang aktif.
final segmenAnalisaProvider =
    NotifierProvider<SegmenAnalisaNotifier, SegmenAnalisa>(
      SegmenAnalisaNotifier.new,
    );

/// Banyaknya baris riwayat sekali tampil.
const int barisRiwayatSekali = 20;

/// Baris riwayat yang sedang ditampilkan. Di luar widget supaya bertahan
/// setelah kembali dari Rincian dan saat bagiannya tergulir keluar layar.
class BatasRiwayatNotifier extends Notifier<int> {
  @override
  int build() => barisRiwayatSekali;

  /// Menampilkan sekelompok baris lagi.
  void tambah() => state += barisRiwayatSekali;
}

/// Batas baris riwayat.
final batasRiwayatHpProvider = NotifierProvider<BatasRiwayatNotifier, int>(
  BatasRiwayatNotifier.new,
);

/// Saringan dan urutan riwayat, diingat di `seluler.saringan_jurnal`.
class SaringanJurnalHpNotifier extends Notifier<SaringanJurnalSimpan> {
  @override
  SaringanJurnalSimpan build() =>
      ref.watch(pengaturanSelulerProvider)?.saringanJurnal ??
      saringanJurnalBawaan;

  /// Mengubah dari nilai TERBARU (bukan nilai saat chip dibangun), lalu
  /// menyimpan.
  void ubah(SaringanJurnalSimpan Function(SaringanJurnalSimpan) pengubah) {
    final s = state = pengubah(state);
    final simpan = ref.read(pengaturanSelulerProvider);
    if (simpan != null) unawaited(simpan.simpanSaringanJurnal(s));
  }
}

/// Saringan riwayat jurnal yang aktif.
final saringanJurnalHpProvider =
    NotifierProvider<SaringanJurnalHpNotifier, SaringanJurnalSimpan>(
      SaringanJurnalHpNotifier.new,
    );
