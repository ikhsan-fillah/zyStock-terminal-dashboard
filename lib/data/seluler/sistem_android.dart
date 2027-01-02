/// Status baterai, info app, versi app, dan versi Android lewat kanal kecil di
/// `MainActivity`.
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

  /// Tingkat API Android (33 = Android 13), null bila tidak terbaca.
  Future<int?> sdk();
}

/// Implementasi lewat [MethodChannel].
class SistemAndroid implements SistemHp {
  /// Membuat.
  const SistemAndroid();

  static const MethodChannel _kanal = MethodChannel(
    'id.zystock.zystock/sistem',
  );

  Future<T?> _panggil<T>(String metode) async {
    try {
      return await _kanal.invokeMethod<T>(metode);
    } on Object {
      return null;
    }
  }

  @override
  Future<StatusBaterai?> baterai() async =>
      switch (await _panggil<String>('baterai')) {
        'tidak_dibatasi' => StatusBaterai.tidakDibatasi,
        'dioptimalkan' => StatusBaterai.dioptimalkan,
        'dibatasi' => StatusBaterai.dibatasi,
        _ => null,
      };

  @override
  Future<void> bukaPengaturanBaterai() async {
    await _panggil<void>('bukaBaterai');
  }

  @override
  Future<String?> versi() => _panggil<String>('versi');

  @override
  Future<int?> sdk() => _panggil<int>('sdk');
}
