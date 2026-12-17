/// Saklar bagian prompt analisa B (Teknikal saham dan berita). Dipisah dari
/// notifier supaya layar yang hanya perlu membaca saklar (mis. pemeriksaan
/// data di HP) tidak ikut mengimpor penjalan Claude desktop.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/swing/analisa_b/konstanta_analisa_b.dart';

/// Saklar bagian Teknikal saham di prompt (bisa ditimpa di tes).
final sertakanTeknikalAnalisaBProvider = Provider<bool>(
  (ref) => sertakanTeknikalAnalisaB,
);

/// Saklar bagian berita di prompt (bisa ditimpa di tes).
final sertakanBeritaAnalisaBProvider = Provider<bool>(
  (ref) => sertakanBeritaAnalisaB,
);

/// Saklar bagian gap harga di prompt (bisa ditimpa di tes).
final sertakanGapAnalisaBProvider = Provider<bool>(
  (ref) => sertakanGapAnalisaB,
);
