/// WL6. Daftar saham yang terakhir dibuka di Detail, di SharedPreferences.
/// Bukan rahasia. Instance null (gagal dibuka di `main`) berarti tidak
/// disimpan.
library;

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/watchlist/universe.dart';

const String _kunci = 'daftar_saham_detail';

/// Pilihan tersimpan; null bila belum pernah memilih atau isinya tak dikenal.
FilterUniverse? bacaDaftarSaham(SharedPreferences? p) {
  final nilai = p?.getString(_kunci);
  return FilterUniverse.values.where((f) => f.name == nilai).firstOrNull;
}

/// Menyimpan [daftar].
void simpanDaftarSaham(SharedPreferences? p, FilterUniverse daftar) {
  p?.setString(_kunci, daftar.name);
}
