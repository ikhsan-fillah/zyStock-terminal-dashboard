/// Jam yang bisa diinjeksi untuk analisa B: waktu sekarang dan pencacah detik
/// untuk tampilan "berjalan". Tes memakai jam palsu (tik dipicu tangan), jadi
/// tidak ada `Timer` tak terkendali di tes.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sumber waktu dan pencacah berkala.
abstract interface class JamAnalisaB {
  /// Instan sekarang.
  DateTime sekarang();

  /// Memanggil [saatTik] tiap [selang] sampai fungsi yang dikembalikan
  /// dipanggil (pembatal). Memanggil pembatal berulang aman.
  void Function() ulangi(Duration selang, void Function() saatTik);
}

/// Jam nyata: `DateTime.now` dan `Timer.periodic`.
class JamNyataAnalisaB implements JamAnalisaB {
  /// Membuat jam nyata.
  const JamNyataAnalisaB();

  @override
  DateTime sekarang() => DateTime.now();

  @override
  void Function() ulangi(Duration selang, void Function() saatTik) {
    final pewaktu = Timer.periodic(selang, (_) => saatTik());
    return pewaktu.cancel;
  }
}

/// Jam yang dipakai Notifier analisa B. Tes menimpanya dengan jam palsu.
final jamAnalisaBProvider = Provider<JamAnalisaB>(
  (ref) => const JamNyataAnalisaB(),
);
