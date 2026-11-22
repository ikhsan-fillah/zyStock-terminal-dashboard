import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/chart/zoom_chart.dart' show zoomIhsg;
import '../../core/idx/kode_saham.dart';
import '../../core/format/format_angka.dart';
import '../../core/teknikal/tren_pasar.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../detail/panel_teknikal_detail.dart';
import '../utama/chart/data_chart.dart';
import 'data_pemindai.dart';
import 'panel_kondisi_global.dart';
import 'panel_peta_panas.dart';
import 'panel_status_berita_swing.dart';
import 'panel_pemindai.dart';
import '../utama/panel_chart.dart';
import '../utama/teknikal/data_teknikal.dart';

/// Ukuran tata letak tab IHSG (kanvas MainRevisi), piksel logis.
abstract final class UkuranIhsg {
  /// Tinggi strip "Hari ini".
  static const double tinggiStrip = 48;

  /// Tinggi baris hero dan teknikal.
  static const double tinggiBarisA = 640;

  /// Tinggi baris Peta panas.
  static const double tinggiBarisB = 400;

  /// Tinggi baris kondisi pasar, pasar global, status data, berita, swing.
  static const double tinggiBarisC = 300;

  /// Lebar kolom kanan.
  static const double lebarKolomKanan = 396;

  /// Tinggi area gambar chart hero.
  static const double tinggiChart = 440;

  /// Jarak antarpanel.
  static const double jarak = 6;
}

/// Tab IHSG (N8): strip "Hari ini", hero candlestick IHSG, dan Teknikal IHSG.
/// Panel lain (pasar global, peta panas, pemindai, kondisi pasar, status data,
/// berita pasar, swing dan ML) dikerjakan di N9 dan N10.
class LayarIhsg extends ConsumerWidget {
  /// Membuat layar.
  const LayarIhsg({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const SingleChildScrollView(
      padding: EdgeInsets.all(UkuranIhsg.jarak),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StripHariIni(),
          SizedBox(height: UkuranIhsg.jarak),
          SizedBox(
            height: UkuranIhsg.tinggiBarisA,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: PanelChart(
                    kodeTetap: kodeIhsgYahoo,
                    tinggiChart: UkuranIhsg.tinggiChart,
                    denganZoom: true,
                    pengaturanZoom: zoomIhsg,
                    denganSrFibo: false,
                    denganMacd: false,
                  ),
                ),
                SizedBox(width: UkuranIhsg.jarak),
                SizedBox(
                  width: UkuranIhsg.lebarKolomKanan,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [PanelTeknikalDetail(kodeTetap: kodeIhsgYahoo)],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: UkuranIhsg.jarak),
          SizedBox(
            height: UkuranIhsg.tinggiBarisC,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: PanelKondisiPasar()),
                SizedBox(width: UkuranIhsg.jarak),
                Expanded(child: PanelPasarGlobal()),
                SizedBox(width: UkuranIhsg.jarak),
                Expanded(child: PanelStatusData()),
              ],
            ),
          ),
          SizedBox(height: UkuranIhsg.jarak),
          SizedBox(
            height: UkuranIhsg.tinggiBarisC,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: PanelBeritaPasar()),
                SizedBox(width: UkuranIhsg.jarak),
                Expanded(child: PanelSwingMlIhsg()),
              ],
            ),
          ),
          SizedBox(height: UkuranIhsg.jarak),
          SizedBox(height: UkuranIhsg.tinggiBarisB, child: PanelPetaPanas()),
          SizedBox(height: UkuranIhsg.jarak),
          PanelPemindai(),
        ],
      ),
    );
  }
}

/// Strip "Hari ini": tren IHSG, Stoch RSI %K dengan kata, serta jumlah naik,
/// turun, tetap dan jumlah perhatian. Dua yang terakhir butuh angka harian
/// semua saham dari server (K3, belum ada), jadi ditulis "-" dengan tag.
class StripHariIni extends ConsumerWidget {
  /// Membuat strip.
  const StripHariIni({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teknikal = ref.watch(teknikalProvider(kodeIhsgYahoo)).value;
    final r = teknikal?.ringkasan;
    final tren = trenIhsg(tutup: r?.tutup, ma20: r?.ma20, ma50: r?.ma50);
    final k = ref
        .watch(dataChartProvider(kodeIhsgYahoo))
        .value
        ?.stochK
        .lastOrNull;
    final zona = zonaStoch(k);
    final daftar = ref.watch(barisPemindaiProvider).value;
    final arah = daftar == null || daftar.isEmpty
        ? null
        : hitungArahSaham([for (final b in daftar) b.ubahPct]);
    final teksArah = arah == null
        ? teksKosong
        : '▲ ${arah.naik} · ▼ ${arah.turun} · ◆ ${arah.tetap}'
              '${arah.terisi < arah.total ? ' (dari ${arah.terisi} terisi)' : ''}';
    final teksPerhatian = daftar == null || daftar.isEmpty
        ? teksKosong
        : '${daftar.where((b) => b.perhatian).length}';
    return Container(
      height: UkuranIhsg.tinggiStrip,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: ZyColors.panel,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          _Butir(
            judul: 'Tren IHSG',
            nilai: tren == null ? teksKosong : '${tren.simbol} ${tren.label}',
          ),
          _Butir(
            judul: 'Stoch RSI %K',
            nilai: k == null
                ? teksKosong
                : '${formatDesimal(k, 1)} · ${zona!.kata}',
          ),
          _Butir(judul: 'Naik / turun / tetap', nilai: teksArah),
          _Butir(judul: 'Perlu perhatian', nilai: teksPerhatian),
          const Spacer(),
          if (daftar == null || daftar.isEmpty)
            const ZyTag(
              ZyTagVarian.info,
              label: 'DAFTAR SAHAM MENUNGGU DATA HARIAN (K3)',
            ),
        ],
      ),
    );
  }
}

class _Butir extends StatelessWidget {
  const _Butir({required this.judul, required this.nilai});

  final String judul;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$judul: $nilai',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(right: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul, style: ZyText.catatan),
            Text(nilai, style: ZyText.isiTabelAngka),
          ],
        ),
      ),
    );
  }
}
