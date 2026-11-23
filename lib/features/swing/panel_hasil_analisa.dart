import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/umur_analisa.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_honest_warning.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import 'chart_swing.dart';
import 'data_swing.dart';
import 'format_swing.dart';
import 'kartu_level.dart';

/// Keterangan di bawah hasil. Dari panduan P12 tugas 6.
const String keteranganHasil =
    'Skenario, bukan saran investasi. Fundamental dan berita tidak dipakai; '
    'keputusan tetap di kamu. Keyakinan dilaporkan Claude sendiri dan belum '
    'terkalibrasi; nilainya baru berarti setelah dicocokkan dengan hasil nyata '
    'di riwayat.';

/// Panel "Hasil analisa" untuk saham [kode]: analisa terbaru, atau status
/// kosong yang jujur bila belum ada.
class PanelHasilAnalisa extends ConsumerWidget {
  /// Membuat panel.
  const PanelHasilAnalisa({required this.kode, super.key});

  /// Kode saham terpilih.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = labelKode(kode);
    if (isIndeks(kode)) {
      return ZyPanel(
        judul: 'Hasil analisa · $nama',
        child: const ZyEmptyState(
          judul: 'Belum ada analisa swing',
          penjelasan: 'IHSG adalah indeks; analisa swing hanya untuk saham.',
          status: FreshnessStatus.kosong,
        ),
      );
    }
    final terbaru = ref.watch(swingTerbaruProvider(kode));
    return ZyPanel(
      judul: 'Hasil analisa · $nama',
      aksi: const ZyTag(ZyTagVarian.manual),
      child: terbaru.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Memuat analisa…', style: ZyText.catatan),
        ),
        error: (_, _) => const ZyEmptyState(
          judul: 'Analisa gagal dibaca',
          penjelasan: 'Riwayat analisa swing tidak bisa dibaca saat ini.',
          status: FreshnessStatus.kosong,
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (analisa) => analisa == null
            ? _BelumAda(nama: nama)
            : HasilAnalisa(analisa: analisa),
      ),
    );
  }
}

class _BelumAda extends ConsumerWidget {
  const _BelumAda({required this.nama});

  final String nama;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sample = ref.watch(appConfigProvider).mode == ModeData.sample;
    return ZyEmptyState(
      judul: 'Belum ada analisa swing untuk $nama',
      penjelasan: sample
          ? 'Salin permintaan di atas, lalu pakai "Simulasikan hasil masuk" '
                'untuk melihat tampilan hasil (data contoh).'
          : 'Belum ada analisa swing Claude untuk $nama di database. Salin '
                'permintaan di atas, lalu jalankan di Claude Code.',
      status: FreshnessStatus.kosong,
    );
  }
}

/// Tampilan lengkap satu hasil analisa: keyakinan, level yang bisa diubah,
/// R:R, bias, tanggal, peringatan umur, chart 45 hari, dasar argumen, syarat
/// batal, dan keterangan. Level yang tidak lengkap ditulis "-" dan tidak
/// dilengkapi sendiri.
class HasilAnalisa extends ConsumerWidget {
  /// Membuat tampilan untuk [analisa].
  const HasilAnalisa({required this.analisa, super.key});

  /// Analisa yang ditampilkan.
  final SwingAnalisa analisa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = levelEfektif(ref.watch(levelDisesuaikanProvider), analisa);
    final bar = ref.watch(barUtamaProvider(analisa.ticker)).value;
    final umur = bar == null || bar.isEmpty
        ? null
        : hitungUmurAnalisa(
            tanggalAnalisa: analisa.tanggal,
            bar: [
              for (final b in bar)
                if (b.close != null) (tanggal: b.tradeDate, close: b.close!),
            ],
          );
    final peringatan = pesanUmurAnalisa(umur);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (analisa.bias != null)
              TagBiasSwing(analisa.bias!)
            else
              const ZyTag(ZyTagVarian.kosong, label: 'BIAS: -'),
            Text(
              'Analisa per ${formatTanggalHari(analisa.tanggal)}',
              style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
            ),
            TagHasilSwing(analisa.hasil),
          ],
        ),
        if (peringatan != null) ...[
          const SizedBox(height: 8),
          ZyHonestWarning(judul: 'UMUR ANALISA', pesan: peringatan),
        ],
        const SizedBox(height: 8),
        KartuKeyakinan(keyakinan: analisa.keyakinan),
        const SizedBox(height: 8),
        if (analisa.catatan != null) ...[
          _CatatanTeks(teks: analisa.catatan!),
          const SizedBox(height: 8),
        ],
        if (analisa.saran != null)
          KartuLevel(key: ValueKey(analisa.kunci), analisa: analisa)
        else
          _LevelTidakLengkap(analisa: analisa),
        const SizedBox(height: 8),
        const Text('Chart 45 hari', style: ZyText.catatan),
        const SizedBox(height: 4),
        ChartSwing(
          kode: analisa.ticker,
          level: level,
          tanggalAnalisa: analisa.tanggal,
        ),
        const SizedBox(height: 10),
        const Text('Dasar argumen', style: ZyText.judulIsi),
        const SizedBox(height: 4),
        if (analisa.argumen.isEmpty)
          const Text(teksKosong, style: ZyText.isiTabel)
        else
          for (final a in analisa.argumen) _BarisArgumen(argumen: a),
        const SizedBox(height: 8),
        const Text('Batal bila', style: ZyText.judulIsi),
        const SizedBox(height: 4),
        Text(
          analisa.syaratBatal ?? teksKosong,
          style: ZyText.isiTabelRapat.copyWith(color: ZyColors.textBright),
        ),
        const SizedBox(height: 10),
        const Text(keteranganHasil, style: ZyText.catatan),
      ],
    );
  }
}

/// Catatan analisa Claude apa adanya (`technical_note`). Aplikasi tidak
/// mengambil level dari teks ini; sampai skema B1 ada, level tetap "-".
class _CatatanTeks extends StatelessWidget {
  const _CatatanTeks({required this.teks});

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('CATATAN CLAUDE (teks utuh)', style: ZyText.catatan),
          const SizedBox(height: 4),
          SelectableText(teks, style: ZyText.isiTabelRapat),
        ],
      ),
    );
  }
}

class _LevelTidakLengkap extends StatelessWidget {
  const _LevelTidakLengkap({required this.analisa});

  final SwingAnalisa analisa;

  @override
  Widget build(BuildContext context) {
    String t(double? v) => teksLevel(v);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: ZyColors.bg0,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'Level belum lengkap, R:R tidak dihitung. Zona ${t(analisa.zonaBawah)}'
        '–${t(analisa.zonaAtas)} · SL ${t(analisa.sl)} · TP1 ${t(analisa.tp1)} '
        '· TP2 ${t(analisa.tp2)}',
        style: ZyText.isiTabelRapat.copyWith(color: ZyColors.warn),
      ),
    );
  }
}

class _BarisArgumen extends StatelessWidget {
  const _BarisArgumen({required this.argumen});

  final ArgumenSwing argumen;

  @override
  Widget build(BuildContext context) {
    final varian = switch (argumen.sumber) {
      SumberArgumen.teknikal => ZyTagVarian.kandidat,
      SumberArgumen.ml => ZyTagVarian.ml,
      SumberArgumen.broker => ZyTagVarian.sebagian,
      SumberArgumen.konteks => ZyTagVarian.info,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Align(
              alignment: Alignment.centerLeft,
              child: ZyTag(varian, label: argumen.sumber.label),
            ),
          ),
          Expanded(
            child: Text(
              argumen.teks,
              style: ZyText.isiTabelRapat.copyWith(color: ZyColors.textBright),
            ),
          ),
        ],
      ),
    );
  }
}
