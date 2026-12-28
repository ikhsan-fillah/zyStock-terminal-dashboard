import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/saham_terpilih.dart';
import 'analisa_b/dialog_konfirmasi_b.dart';
import 'analisa_b/panel_permintaan_hari_ini.dart';
import 'analisa_b/tampilan_analisa_naik.dart';
import 'daftar_saham_swing.dart';
import 'jurnal/bar_sub_tab_swing.dart';
import 'jurnal/layar_jurnal.dart';
import 'panel_donat_riwayat.dart';
import 'panel_hasil_analisa.dart';

/// Ukuran tata letak Analisa swing (Lampiran C.10), dalam piksel logis.
abstract final class UkuranSwing {
  /// Lebar kolom daftar saham.
  static const double lebarDaftar = 300;

  /// Lebar kolom kanan (donat dan riwayat).
  static const double lebarKanan = 360;

  /// Tinggi terkecil kolom kanan sebelum digulir: Riwayat tetap dapat tempat.
  /// USULAN.
  static const double tinggiKananMin = 580;

  /// Jarak antarpanel.
  static const double jarak = 6;
}

/// Halaman Analisa swing untuk saham terpilih: daftar saham 300 | minta
/// analisa dan hasil (fleksibel) | donat hasil selesai dan riwayat 360.
///
/// Rute `/swing` memakai saham terpilih global (sama dengan Utama, Detail, dan
/// bar perintah), bukan `/swing/:kode` seperti di panduan, supaya semua
/// halaman tetap mengikuti satu saham terpilih (keputusan yang sama dengan
/// P11). Analisa bisa diminta manual (menyalin kalimat permintaan ke Claude
/// Code) atau otomatis lewat tombol "Analisa dengan Claude" (versi B desktop,
/// PUTUSAN 15 Des 2026).
///
/// Dua sub tab (state lokal, bukan rute): "Analisa" (halaman di atas) dan
/// "Jurnal dan evaluasi".
class LayarSwing extends ConsumerStatefulWidget {
  /// Membuat layar.
  const LayarSwing({super.key});

  @override
  ConsumerState<LayarSwing> createState() => _LayarSwingState();
}

class _LayarSwingState extends ConsumerState<LayarSwing> {
  SubTabSwing _tab = SubTabSwing.analisa;

  void _pilihTab(SubTabSwing tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    // DD47: "Lihat di" meminta sub tab tertentu.
    ref.listen(mintaSubTabSwingProvider, (_, minta) {
      if (minta != null) _pilihTab(minta.tab);
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BarSubTabSwing(tab: _tab, onPilih: _pilihTab),
        Expanded(
          child: switch (_tab) {
            SubTabSwing.analisa => const _IsiAnalisa(),
            SubTabSwing.jurnal => LayarJurnal(
              onBukaAnalisa: () => _pilihTab(SubTabSwing.analisa),
            ),
          },
        ),
      ],
    );
  }
}

class _IsiAnalisa extends ConsumerWidget {
  const _IsiAnalisa();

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
            child: LapisanAnalisaNaik(
              child: LapisanKonfirmasiAnalisaB(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const KartuAnalisaNaik(),
                      const SizedBox(height: j),
                      PanelAnalisa(kode: kode),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: j),
          SizedBox(
            width: UkuranSwing.lebarKanan,
            // Di jendela pendek kolom ini digulir: bar saham mengambil 56 px
            // dan panel Riwayat tidak boleh tergencet di bawah judulnya.
            child: LayoutBuilder(
              builder: (context, batas) => SingleChildScrollView(
                child: SizedBox(
                  height: math.max(batas.maxHeight, UkuranSwing.tinggiKananMin),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PanelPermintaanHariIni(),
                      SizedBox(height: j),
                      PanelDonatHasil(),
                      SizedBox(height: j),
                      Expanded(child: PanelRiwayatSwing()),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
