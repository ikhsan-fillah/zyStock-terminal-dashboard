/// Panel "Permintaan hari ini" (artboard 3d, kolom kanan): jumlah analisa
/// otomatis hari ini (WIB) dari [jumlahAnalisaBHariIniProvider] dan keadaan
/// analisa sesi ini.
///
/// PERLU DICEK: artboard menampilkan tabel jam, kode, status, dan lama tiap
/// permintaan hari ini; belum ada provider riwayat permintaan, jadi hanya
/// keadaan yang sedang berlaku yang ditampilkan.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'analisa_b_notifier.dart';
import 'format_analisa_b.dart';
import 'keadaan_analisa_b.dart';

/// Panel kecil "Permintaan hari ini (n dari 5)". Pergantian hari WIB dan
/// pembacaan yang gagal ditangani [jumlahAnalisaBHariIniProvider] (G5).
class PanelPermintaanHariIni extends ConsumerWidget {
  /// Membuat panel.
  const PanelPermintaanHariIni({this.selaluTampil = false, super.key});

  /// DD81: di keadaan analisa laptop panel tampil juga saat 0.
  final bool selaluTampil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jumlah = ref.watch(jumlahAnalisaBHariIniProvider);
    final keadaan = ref.watch(analisaBProvider);
    // G5: dihitung WIB; yang gagal tidak dihitung. Belum terbaca = "-".
    final n = ref.watch(terpakaiAnalisaBHariIniProvider);
    final status = switch (keadaan) {
      AnalisaBBerjalan(:final detik) => (
        ZyTagVarian.ml,
        '◐ BERJALAN',
        teksJamAnalisa(detik),
      ),
      AnalisaBSelesai(:final durasi) => (
        ZyTagVarian.segar,
        '✓ SELESAI',
        teksJamAnalisa(durasi.inSeconds),
      ),
      AnalisaBGagal(mungkinTersimpan: true) => (
        ZyTagVarian.sebagian,
        'PERLU DICEK',
        teksKosong,
      ),
      AnalisaBGagal() => (ZyTagVarian.gagal, '✕ GAGAL', teksKosong),
      _ => null,
    };
    final ticker = tickerAnalisaB(keadaan);
    // DD79 (USULAN): panel hanya tampil bila hari ini ada permintaan, atau
    // jumlahnya belum bisa dipastikan.
    if (!selaluTampil && n == 0 && status == null && !jumlah.hasError) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ZyPanel(
        tinggiJudul: ZyPanel.tinggiJudulLaman,
        judul: 'Permintaan hari ini',
        aksi: Text(
          '${formatInt(n)} dari $batasHarianAnalisaB',
          style: ZyText.isiTabelAngka.copyWith(color: ZyColors.textBright),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (jumlah.isLoading && n == null)
              const Text('Memuat jumlah…', style: ZyText.catatan)
            else if (jumlah.hasError)
              const Align(
                alignment: Alignment.centerLeft,
                child: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
              )
            else if (n != null && n >= batasHarianAnalisaB)
              const Align(
                alignment: Alignment.centerLeft,
                child: ZyTag(ZyTagVarian.sebagian, label: 'KUOTA PENUH'),
              ),
            if (status != null && ticker != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      labelKode(ticker),
                      style: ZyText.isiTabelAngka.copyWith(
                        color: ZyColors.textBright,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ZyTag(status.$1, label: status.$2),
                    const Spacer(),
                    Text(status.$3, style: ZyText.isiTabelAngka),
                  ],
                ),
              ),
            Text(
              keadaan is AnalisaBGagal && keadaan.mungkinTersimpan
                  ? 'Batas $batasHarianAnalisaB analisa otomatis per hari (WIB). '
                        'Yang belum pasti ikut dihitung bila ternyata tersimpan.'
                  : 'Batas $batasHarianAnalisaB analisa otomatis per hari (WIB). '
                        'Yang gagal tidak dihitung.',
              style: ZyText.catatan,
            ),
          ],
        ),
      ),
    );
  }
}
