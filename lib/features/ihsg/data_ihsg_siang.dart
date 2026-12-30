/// Lapisan harga siang tab IHSG (LS1). `barisPemindaiProvider` tidak diubah,
/// jadi HP, analisa B, Orbit, dan bar saham tetap memakai penutupan.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../core/pemindai/pemindai_siang.dart';
import '../utama/data_utama.dart';
import 'data_pemindai.dart';

/// Angka harian dengan harga dan Ubah siang.
final pemindaiSiangProvider = Provider<AsyncValue<PemindaiSiang>>((ref) {
  final siang = ref.watch(siangProvider);
  final refDate = ref.watch(tanggalAcuanProvider);
  return ref
      .watch(barisPemindaiProvider)
      .whenData(
        (semua) => gabungPemindai(
          semua: semua,
          harga: siang.harga,
          putaran: siang.putaran,
          status: siang.status,
          refDate: refDate,
          hariIni: siang.hariIni,
          sekarang: siang.sekarang,
        ),
      );
});
