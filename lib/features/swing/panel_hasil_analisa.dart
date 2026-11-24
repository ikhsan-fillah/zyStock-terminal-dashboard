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
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../core/swing/permintaan.dart';
import '../utama/data_utama.dart';
import 'chart_swing.dart';
import 'data_swing.dart';
import 'format_swing.dart';
import 'kartu_level.dart';
import 'panel_minta_analisa.dart';

/// Keterangan di bawah hasil. Dari panduan P12 tugas 6; kalimat pertamanya
/// sama dengan kanvas ("Skenario, bukan saran investasi.").
const String keteranganHasil =
    'Skenario, bukan saran investasi. Fundamental dan berita tidak dipakai; '
    'keputusan tetap di kamu. Keyakinan dilaporkan Claude sendiri dan belum '
    'terkalibrasi; nilainya baru berarti setelah dicocokkan dengan hasil nyata '
    'di riwayat.';

/// Panel "Analisa" untuk saham [kode], gaya kanvas terbaru: satu panel.
/// Header berisi kode, tag bias, tanggal analisa, dan tombol "Minta analisa";
/// isi berisi chip pemeriksaan data, lalu (bila ada analisa) enam kotak level,
/// peringatan umur, chart, dasar argumen, dan syarat batal. Bila belum ada
/// analisa, keadaan kosong yang jujur.
class PanelAnalisa extends ConsumerWidget {
  /// Membuat panel.
  const PanelAnalisa({required this.kode, super.key});

  /// Kode saham terpilih.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = labelKode(kode);
    if (isIndeks(kode)) {
      return ZyPanel(
        judul: 'Analisa · $nama',
        child: const ZyEmptyState(
          judul: 'Analisa swing hanya untuk saham',
          penjelasan: pesanIndeksBukanSaham,
          status: FreshnessStatus.kosong,
        ),
      );
    }
    final terbaru = ref.watch(swingTerbaruProvider(kode));
    return ZyPanel(
      judul: 'Analisa · $nama',
      judulKustom: _JudulAnalisa(
        kode: kode,
        nama: nama,
        analisa: terbaru.value,
      ),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: PemeriksaanData(kode: kode),
          ),
          const Divider(height: 1, thickness: 1, color: ZyColors.line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
              data: (a) =>
                  a == null ? _BelumAda(nama: nama) : HasilAnalisa(analisa: a),
            ),
          ),
        ],
      ),
    );
  }
}

/// Header panel: "ANALISA", kode, tag bias, lalu di kanan "Analisa 14 Nov
/// 2026" dan tombol "Minta analisa" (menyalin kalimat permintaan). Tag bias
/// "BIAS: -" bila bias tidak ada. Tanggal boleh terpotong di jendela sempit.
class _JudulAnalisa extends StatelessWidget {
  const _JudulAnalisa({
    required this.kode,
    required this.nama,
    required this.analisa,
  });

  final String kode;
  final String nama;
  final SwingAnalisa? analisa;

  @override
  Widget build(BuildContext context) {
    final a = analisa;
    final hasil = a?.hasil;
    return Row(
      children: [
        const Text('ANALISA', style: ZyText.panelJudul),
        const SizedBox(width: 8),
        Text(
          nama,
          style: ZyText.isiTabelAngka.copyWith(
            color: ZyColors.accent,
            fontSize: 11,
          ),
        ),
        if (a != null) ...[
          const SizedBox(width: 8),
          if (a.bias != null)
            TagBiasSwing(a.bias!)
          else
            const ZyTag(ZyTagVarian.kosong, label: 'BIAS: -'),
          if (hasil != null && hasil.selesai) ...[
            const SizedBox(width: 6),
            TagHasilSwing(hasil),
          ],
        ],
        const Spacer(),
        if (a != null)
          Flexible(
            child: Text(
              'Analisa ${formatTanggal(a.tanggal)}',
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: ZyText.catatan.copyWith(color: ZyColors.mute),
            ),
          ),
        const SizedBox(width: 10),
        TombolSalinSwing(kode: kode, label: 'Minta analisa', kecil: true),
      ],
    );
  }
}

class _BelumAda extends ConsumerWidget {
  const _BelumAda({required this.nama});

  final String nama;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sample = ref.watch(appConfigProvider).mode == ModeData.sample;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ZyTag(ZyTagVarian.kosong, label: 'BELUM ADA ANALISA'),
          const SizedBox(height: 8),
          Text(
            sample
                ? 'Belum pernah ada analisa swing untuk $nama. Tekan "Minta '
                      'analisa" di atas, lalu pakai "Simulasikan hasil masuk" '
                      'untuk melihat tampilan hasil (data contoh).'
                : 'Belum pernah ada analisa swing untuk $nama. Datanya sudah '
                      'ada di zyStock, jadi bisa diminta lewat tombol di atas; '
                      'analisa memakai teknikal dan ML, dan broker bila ada.',
            textAlign: TextAlign.center,
            style: ZyText.isiTabel.copyWith(color: ZyColors.dim, height: 1.55),
          ),
        ],
      ),
    );
  }
}

/// Isi satu hasil analisa: enam kotak (keyakinan, zona entry, SL, TP1, TP2,
/// R:R), peringatan umur, chart 45 hari, dasar argumen, dan syarat batal.
/// Level yang tidak lengkap ditulis "-" dan tidak dilengkapi sendiri.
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
        if (analisa.saran != null)
          KartuLevel(key: ValueKey(analisa.kunci), analisa: analisa)
        else
          BarisLevelKosong(analisa: analisa),
        if (analisa.saran == null) ...[
          const SizedBox(height: 8),
          const _KotakPeringatan(
            teks: 'Level belum lengkap, R:R tidak dihitung.',
          ),
        ],
        if (peringatan != null) ...[
          const SizedBox(height: 8),
          _KotakPeringatan(teks: peringatan),
        ],
        const SizedBox(height: 8),
        ChartSwing(
          kode: analisa.ticker,
          level: level,
          tanggalAnalisa: analisa.tanggal,
        ),
        const SizedBox(height: 8),
        _ArgumenDanBatal(analisa: analisa),
      ],
    );
  }
}

/// Kotak amber satu kalimat (peringatan umur analisa, level belum lengkap).
class _KotakPeringatan extends StatelessWidget {
  const _KotakPeringatan({required this.teks});

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Peringatan. $teks',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: ZyColors.warnBoxBg,
          border: Border.all(color: ZyColors.warnBoxLine),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          teks,
          style: ZyText.isiTabelRapat.copyWith(
            color: ZyColors.warnBoxText,
            fontSize: 11,
            height: 1.45,
          ),
        ),
      ),
    );
  }
}

/// "Dasar argumen" dan "Batal bila": dua kolom bila lebar cukup (kanvas),
/// bertumpuk bila sempit. Syarat batal dipecah per baris menjadi butir.
/// Kalimat keterangan ("Skenario, bukan saran investasi...") ada di bawah
/// kolom "Batal bila", seperti di kanvas.
class _ArgumenDanBatal extends StatelessWidget {
  const _ArgumenDanBatal({required this.analisa});

  final SwingAnalisa analisa;

  /// Memecah syarat batal per baris dan membuang nomor di depan ("1. ").
  static List<String> butir(String? teks) {
    if (teks == null) return const [];
    final nomor = RegExp(r'^\s*(\d+[.)]|[-•])\s*');
    return [
      for (final baris in teks.split('\n'))
        if (baris.replaceFirst(nomor, '').trim().isNotEmpty)
          baris.replaceFirst(nomor, '').trim(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final kolomArgumen = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _JudulKecil('Dasar argumen'),
        const SizedBox(height: 3),
        if (analisa.argumen.isEmpty)
          const Text(teksKosong, style: ZyText.isiTabel)
        else
          for (final a in analisa.argumen) _BarisArgumen(argumen: a),
      ],
    );
    final daftarButir = butir(analisa.syaratBatal);
    final kolomBatal = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _JudulKecil('Batal bila'),
        const SizedBox(height: 3),
        if (daftarButir.isEmpty)
          const Text(teksKosong, style: ZyText.isiTabel)
        else
          for (final b in daftarButir)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Text(
                '• $b',
                style: ZyText.isiTabelRapat.copyWith(
                  color: ZyColors.textBright,
                  fontSize: 11,
                ),
              ),
            ),
        const SizedBox(height: 6),
        Text(keteranganHasil, style: ZyText.catatan.copyWith(height: 1.45)),
      ],
    );
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [kolomArgumen, const SizedBox(height: 8), kolomBatal],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: kolomArgumen),
            const SizedBox(width: 12),
            Expanded(child: kolomBatal),
          ],
        );
      },
    );
  }
}

/// Judul kecil kapital di dalam panel ("DASAR ARGUMEN", "BATAL BILA").
class _JudulKecil extends StatelessWidget {
  const _JudulKecil(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Text(
    teks.toUpperCase(),
    style: const TextStyle(
      fontFamily: ZyText.sans,
      fontFamilyFallback: ZyText.cadangan,
      fontSize: 10.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.63,
      color: ZyColors.dim,
    ),
  );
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
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Align(
              alignment: Alignment.centerLeft,
              child: ZyTag(varian, label: argumen.sumber.label),
            ),
          ),
          Expanded(
            child: Text(
              argumen.teks,
              style: ZyText.isiTabelRapat.copyWith(
                color: ZyColors.textBright,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
