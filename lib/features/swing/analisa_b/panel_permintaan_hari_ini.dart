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
import 'jam_analisa_b.dart';
import 'keadaan_analisa_b.dart';

/// Panel kecil "Permintaan hari ini (n dari 5)". Selama tampil, pergantian
/// hari WIB dan pembacaan yang gagal diperiksa berkala: saat kuota penuh
/// tombol mati, jadi tidak ada alur yang membaca ulang hitungannya (G5).
class PanelPermintaanHariIni extends ConsumerStatefulWidget {
  /// Membuat panel.
  const PanelPermintaanHariIni({super.key});

  @override
  ConsumerState<PanelPermintaanHariIni> createState() =>
      _PanelPermintaanHariIniState();
}

class _PanelPermintaanHariIniState
    extends ConsumerState<PanelPermintaanHariIni> {
  void Function()? _henti;

  @override
  void initState() {
    super.initState();
    _henti = ref
        .read(jamAnalisaBProvider)
        .ulangi(selangPeriksaKuotaAnalisaB, _periksa);
    // Layar bisa dibuka lagi pada hari lain; provider tidak boleh diubah saat
    // pohon widget sedang dibangun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _periksa();
    });
  }

  void _periksa() {
    ref.read(hariKuotaAnalisaBProvider.notifier).periksa();
    if (ref.read(jumlahAnalisaBHariIniProvider).hasError) {
      ref.invalidate(jumlahAnalisaBHariIniProvider);
    }
  }

  @override
  void dispose() {
    _henti?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final jumlah = ref.watch(jumlahAnalisaBHariIniProvider);
    final keadaan = ref.watch(analisaBProvider);
    // G5: dihitung WIB; yang gagal tidak dihitung. Belum terbaca = "-".
    final n = ref.watch(terpakaiAnalisaBProvider);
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
    return ZyPanel(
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
    );
  }
}
