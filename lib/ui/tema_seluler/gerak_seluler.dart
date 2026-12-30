/// Tabel pegas app HP (GD1). Satu-satunya tempat pegas dibuat.
library;

import 'package:motor/motor.dart';

/// Pegas bernama: durasi dan pantul.
abstract final class PegasSeluler {
  /// Kartu mekar, Intip.
  static const CupertinoMotion halaman = CupertinoMotion(
    duration: Duration(milliseconds: 460),
  );

  /// Lembar bawah, roda, pesan bawah.
  static const CupertinoMotion lembar = CupertinoMotion(
    duration: Duration(milliseconds: 420),
    bounce: 0.08,
  );

  /// Batal geser, pil dock, segmen, penggeser.
  static const CupertinoMotion kembali = CupertinoMotion(
    duration: Duration(milliseconds: 340),
    bounce: 0.12,
  );

  /// Donat.
  static const CupertinoMotion lentur = CupertinoMotion(
    duration: Duration(milliseconds: 420),
    bounce: 0.30,
  );

  /// Angka besar yang berganti.
  static const CupertinoMotion angka = CupertinoMotion(
    duration: Duration(milliseconds: 500),
  );

  /// Permintaan terbang.
  static const CupertinoMotion terbang = CupertinoMotion(
    duration: Duration(milliseconds: 780),
  );

  /// Segmen progres terisi.
  static const CupertinoMotion isiTahap = CupertinoMotion(
    duration: Duration(milliseconds: 600),
  );

  /// Tab Analisa menangkap permintaan; kecepatan awalnya
  /// [kecepatanAwalPantulTab].
  static const CupertinoMotion pantulTab = CupertinoMotion(
    duration: Duration(milliseconds: 450),
    bounce: 0.50,
  );

  /// Kecepatan awal [pantulTab].
  static const double kecepatanAwalPantulTab = 5;

  /// Gedung kota malam ke-[i].
  static CupertinoMotion gedung(int i) => CupertinoMotion(
    duration: Duration(milliseconds: 500 + 22 * i),
    bounce: 0.18,
  );

  /// Butir menu busur ke-[i].
  static CupertinoMotion butir(int i) => CupertinoMotion(
    duration: Duration(milliseconds: 360 + 50 * i),
    bounce: 0.24,
  );
}
