import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/saham_terpilih.dart';
import 'daftar_saham_swing.dart';
import 'panel_donat_riwayat.dart';
import 'panel_hasil_analisa.dart';
import 'panel_minta_analisa.dart';

/// Ukuran tata letak Analisa swing (Lampiran C.10), dalam piksel logis.
abstract final class UkuranSwing {
  /// Lebar kolom daftar saham.
  static const double lebarDaftar = 300;

  /// Lebar kolom kanan (donat dan riwayat).
  static const double lebarKanan = 360;

  /// Jarak antarpanel.
  static const double jarak = 6;
}

/// Halaman Analisa swing untuk saham terpilih: daftar saham 300 | minta
/// analisa dan hasil (fleksibel) | donat hasil selesai dan riwayat 360.
///
/// Rute `/swing` memakai saham terpilih global (sama dengan Utama, Detail, dan
/// bar perintah), bukan `/swing/:kode` seperti di panduan, supaya semua
/// halaman tetap mengikuti satu saham terpilih (keputusan yang sama dengan
/// P11). Aplikasi hanya MENYALIN kalimat permintaan; analisa dijalankan
/// manual di Claude Code (PUTUSAN).
class LayarSwing extends ConsumerWidget {
  /// Membuat layar.
  const LayarSwing({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    const j = UkuranSwing.jarak;
    return Padding(
      padding: const EdgeInsets.all(j),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            width: UkuranSwing.lebarDaftar,
            child: DaftarSahamSwing(),
          ),
          const SizedBox(width: j),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PanelMintaAnalisa(kode: kode),
                  const SizedBox(height: j),
                  PanelHasilAnalisa(kode: kode),
                ],
              ),
            ),
          ),
          const SizedBox(width: j),
          const SizedBox(
            width: UkuranSwing.lebarKanan,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PanelDonatHasil(),
                SizedBox(height: j),
                Expanded(child: PanelRiwayatSwing()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
