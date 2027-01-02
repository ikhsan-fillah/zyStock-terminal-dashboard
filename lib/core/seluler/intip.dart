/// Penyusun teks kartu Intip (UX4a). Murni Dart: hanya mengubah angka yang
/// sudah ada menjadi kata; tidak membaca data dan tidak menghitung ulang.
/// Data tidak ada ditulis "-" (aturan d).
library;

import 'dart:math' as math;

import '../broker/kategori_broker.dart';
import '../format/format_angka.dart';
import '../format/perubahan.dart';
import '../teknikal/tren_pasar.dart';

/// Arah kategori satu kelompok broker pada 7D.
///
/// Null di [kategori] (saham tanpa data broker) atau harinya belum lengkap
/// ([cukup] false) memberi [ArahKategori.kosong]: sama dengan tag "BIG -" di
/// kartu Watchlist saya, supaya satu hari tidak terbaca sebagai tren.
ArahKategori arah7dIntip(KategoriKelompok? kategori, {required bool cukup}) {
  if (kategori == null || !cukup) return ArahKategori.kosong;
  return kategori.d7;
}

/// Kata arah: "Akum", "Dist", atau "-".
String kataArahIntip(ArahKategori arah) => switch (arah) {
  ArahKategori.akumulasi => 'Akum',
  ArahKategori.distribusi => 'Dist',
  ArahKategori.kosong => teksKosong,
};

/// Teks tag Stoch RSI, mis. "Stoch RSI 45,2"; "Stoch RSI -" bila tidak ada.
String teksStochIntip(double? k) => 'Stoch RSI ${formatDesimal(k, 1)}';

/// Teks zona Stoch RSI: "◆ Netral", "Jenuh beli", "Jenuh jual", atau "-".
/// Zona dinilai dari angka yang tampil (1 desimal), seperti kartu IHSG.
String teksZonaStochIntip(double? k) {
  final zona = zonaStoch(bulatkanUntukTampil(k, 1));
  return switch (zona) {
    null => teksKosong,
    ZonaStoch.netral => '◆ Netral',
    ZonaStoch.jenuhBeli => 'Jenuh beli',
    ZonaStoch.jenuhJual => 'Jenuh jual',
  };
}

/// IT2. Jarak dari titik sentuh ([x], [y], relatif terhadap kartu) ke sudut
/// kartu yang paling jauh. Jari-jari lingkaran = q x jarak ini.
double jariIntip(double x, double y, double lebar, double tinggi) {
  final dx = x.abs() > (x - lebar).abs() ? x : x - lebar;
  final dy = y.abs() > (y - tinggi).abs() ? y : y - tinggi;
  return math.sqrt(dx * dx + dy * dy);
}
