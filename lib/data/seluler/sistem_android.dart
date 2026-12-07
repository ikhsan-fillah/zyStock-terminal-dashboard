/// Status baterai, info app, dan versi lewat kanal kecil di `MainActivity`.
library;

import 'package:flutter/services.dart';

/// Pembatasan baterai app.
enum StatusBaterai {
  /// Tidak dibatasi (disarankan, R15).
  tidakDibatasi('Tidak dibatasi'),

  /// Bawaan Android.
  dioptimalkan('Dioptimalkan'),

  /// Dibatasi pengguna atau sistem.
  dibatasi('Dibatasi');

  const StatusBaterai(this.teks);

  /// Teks tampil.
  final String teks;
}

/// Hal sistem yang ditampilkan di Pengaturan.
abstract interface class SistemHp {
  /// Pembatasan baterai, null bila tidak terbaca.
  Future<StatusBaterai?> baterai();

  /// Membuka halaman info app (tempat pengaturan baterai).
  Future<void> bukaPengaturanBaterai();

  /// Versi app, null bila tidak terbaca.
  Future<String?> versi();
}

/// Implementasi lewat [MethodChannel].
class SistemAndroid implements SistemHp {
  /// Membuat.
  const SistemAndroid();

  static const MethodChannel _kanal = MethodChannel(
    'id.zystock.zystock/sistem',
  );

  Future<String?> _teks(String metode) async {
    try {
      return await _kanal.invokeMethod<String>(metode);
    } on Object {
      return null;
    }
  }

  @override
  Future<StatusBaterai?> baterai() async => switch (await _teks('baterai')) {
    'tidak_dibatasi' => StatusBaterai.tidakDibatasi,
    'dioptimalkan' => StatusBaterai.dioptimalkan,
    'dibatasi' => StatusBaterai.dibatasi,
    _ => null,
  };

  @override
  Future<void> bukaPengaturanBaterai() async {
    await _teks('bukaBaterai');
  }

  @override
  Future<String?> versi() => _teks('versi');
}
