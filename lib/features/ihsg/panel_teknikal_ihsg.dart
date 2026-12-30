import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/indikator/sr_fibo.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/chart/data_chart.dart';
import '../utama/chart/data_chart_siang.dart';
import '../utama/data_utama.dart';
import '../utama/ml/data_ml.dart';
import '../utama/teknikal/data_teknikal.dart';
import '../utama/teknikal/format_teknikal.dart';

/// Satu baris: label, nilai, dan warna nilai.
typedef _BarisIhsg = (String label, String nilai, Color warna);

/// DD54. Panel "Teknikal IHSG": tujuh baris indikator dari bar yang sama dengan
/// chart, lalu "ML IHSG" di bawah garis. Nilai yang tidak ada ditulis "-".
/// Arah selalu ▲ ▼ dan tanda, tidak hanya warna (aturan f).
class PanelTeknikalIhsg extends ConsumerWidget {
  /// Membuat panel.
  const PanelTeknikalIhsg({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasil = ref.watch(teknikalProvider(kodeIhsgYahoo));
    final segar = ref.watch(kesegaranProvider(kodeIhsgYahoo)).value;
    final status = segar?.statusPanel;
    // LS2. Sebelum tutup, indikator memakai bar hari ini.
    final lapisan = ref.watch(dataChartSiangProvider(kodeIhsgYahoo)).value;
    final hariIni = lapisan?.adaHariIni ?? false;
    final waktu = ref.watch(hargaSiangProvider(kodeIhsgYahoo))?.waktuHarga;
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulIhsg,
      judul: 'Teknikal IHSG',
      judulKustom: hariIni && waktu != null
          ? Row(
              children: [
                const Text('Teknikal IHSG', style: ZyText.judulPanel),
                const SizedBox(width: 9),
                Text(
                  'sementara ${jamWib(waktu)}',
                  style: ZyText.keterangan,
                ),
              ],
            )
          : null,
      // DD101: kanvas menggambar keadaan segar, tanpa tag.
      aksi:
          status == null ||
              status == FreshnessStatus.segar ||
              hasil.value == null
          ? null
          : ZyStatusTag(
              status,
              label: labelTagHarga(
                status,
                hariTertinggal: segar?.hariBursaTertinggal,
              ),
            ),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: hasil.when(
        loading: () => const Text('Menghitung…', style: ZyText.catatan),
        error: (_, _) => const ZyEmptyState(
          judul: 'Teknikal gagal dihitung',
          penjelasan:
              'Harga harian tidak bisa dibaca, jadi indikator tidak '
              'bisa dihitung.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (tutupan) {
          final h = hariIni
              ? hitungTeknikalDariBar(kodeIhsgYahoo, lapisan!.data.bar)
              : tutupan;
          if (h == null) {
            return const ZyEmptyState(
              judul: 'Teknikal IHSG belum tersedia',
              penjelasan:
                  'Belum ada bar harga lengkap untuk IHSG. Aplikasi '
                  'tidak menebak angka yang belum ada.',
              status: FreshnessStatus.kosong,
            );
          }
          final isi = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, b) in _baris(
                ref,
                h,
                hariIni ? lapisan : null,
              ).indexed)
                _Baris(baris: b, garis: i < 7),
              const _BarisMl(),
            ],
          );
          return status == FreshnessStatus.basi
              ? Opacity(opacity: 0.6, child: isi)
              : isi;
        },
      ),
    );
  }

  static List<_BarisIhsg> _baris(
    WidgetRef ref,
    HasilTeknikal h,
    LapisanSiang? siang,
  ) {
    final r = h.ringkasan;
    final d =
        siang?.data ?? ref.watch(dataChartProvider(kodeIhsgYahoo)).value;
    // Support dan resist tetap dari penutupan.
    final dasar = siang?.penutupan ?? d;
    final sr = dasar == null || dasar.kosong
        ? null
        : hitungSupportResist(
            [for (final b in dasar.bar) b.high!],
            [for (final b in dasar.bar) b.low!],
            dasar.bar.last.close,
          );
    final vsMa20 = selTutupVsMa20(r);
    final ma = selMa20VsMa50(r);
    final ma20 = r.ma20;
    final ma50 = r.ma50;
    final stoch = selStochRsi(d?.stochK.lastOrNull, d?.stochD.lastOrNull);
    final jenuh = stoch.kata != null && stoch.kata != 'netral';
    final macd = selHistogram(r);
    final atr = r.atr14;
    final persen = r.atrPersen;
    String level(List<LevelSr>? l) =>
        l == null || l.isEmpty ? teksKosong : formatDesimal(l.first.harga, 0);
    return [
      (
        siang == null ? 'Tutup vs MA20' : 'Harga vs MA20',
        vsMa20.teks,
        vsMa20.warna,
      ),
      (
        'MA20 / MA50',
        ma20 == null || ma50 == null
            ? teksKosong
            : '${ma.arah.simbol} ${formatDesimal(ma20, 0)} / '
                  '${formatDesimal(ma50, 0)}',
        ma.warna,
      ),
      (
        'Stoch RSI %K / %D',
        jenuh ? '${stoch.teks} · ${stoch.kata}' : stoch.teks,
        stoch.warna,
      ),
      ('MACD histogram', macd.teks, macd.warna),
      (
        'ATR 14',
        atr == null
            ? teksKosong
            : '${formatDesimal(atr, 0)}'
                  '${persen == null ? '' : ' (${formatDesimal(persen, 1)}%)'}',
        ZyColors.text,
      ),
      ('Support terdekat (pivot)', level(sr?.support), ZyColors.supportSr),
      ('Resist terdekat (pivot)', level(sr?.resist), ZyColors.warn),
    ];
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.baris, required this.garis});

  final _BarisIhsg baris;
  final bool garis;

  @override
  Widget build(BuildContext context) {
    final (label, nilai, warna) = baris;
    return Semantics(
      container: true,
      label: '$label: $nilai',
      excludeSemantics: true,
      child: Container(
        height: 32,
        decoration: garis
            ? const BoxDecoration(
                border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
              )
            : null,
        child: Row(
          children: [
            Text(label, style: ZyText.isiTabel.copyWith(color: ZyColors.dim)),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  nilai,
                  style: ZyText.isiTabelAngka.copyWith(
                    color: nilai == teksKosong ? ZyColors.dim : warna,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris "ML IHSG": pendukung minor, bukan penentu. Tanpa model aktif
/// ditulis apa adanya.
class _BarisMl extends ConsumerWidget {
  const _BarisMl();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (nilai, warna) = ref
        .watch(sinyalPasarProvider)
        .when(
          loading: () => ('memuat…', ZyColors.dim),
          error: (_, _) => ('gagal dibaca', ZyColors.dim),
          data: (d) => d.isEmpty
              ? ('belum ada model aktif', ZyColors.dim)
              : (
                  '${d.first.kondisi ?? teksKosong} '
                      '(${d.first.modelVersion})',
                  ZyColors.ml,
                ),
        );
    return _Baris(baris: ('ML IHSG', nilai, warna), garis: false);
  }
}
