import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/chart/zoom_chart.dart' show zoomIhsg;
import '../../core/idx/kode_saham.dart';
import '../../core/format/format_angka.dart';
import '../../core/pemindai/daftar_jenuh.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/teknikal/tren_pasar.dart';
import '../../ui/komponen/penanda_jenuh.dart';
import '../../ui/komponen/zy_focusable.dart';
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

/// Ukuran tata letak tab IHSG (kanvas MainRevisi, 1440 x 900), piksel logis.
abstract final class UkuranIhsg {
  /// Tinggi strip "Hari ini" (satu baris).
  static const double tinggiStrip = 40;

  /// Tinggi baris hero dan kolom kanan (Teknikal, Pasar global).
  static const double tinggiBarisA = 540;

  /// Tinggi baris Peta panas, Kondisi pasar, Status data.
  static const double tinggiBarisB = 380;

  /// Tinggi baris Berita pasar dan Analisa swing dan ML.
  static const double tinggiBarisC = 360;

  /// Lebar kolom kanan baris hero.
  static const double lebarKolomKanan = 396;

  /// Tinggi area gambar chart hero (tanpa MACD).
  static const double tinggiChart = 340;

  /// Jarak antarpanel.
  static const double jarak = 6;

  /// Bobot lebar (flex) baris B: Peta panas, Kondisi pasar, Status data.
  static const List<int> bobotBarisB = [614, 419, 379];

  /// Bobot lebar (flex) baris C: Berita pasar, Analisa swing dan ML.
  static const List<int> bobotBarisC = [861, 558];
}

/// Tab IHSG (N8 sampai N10), urutan panel mengikuti kanvas: strip "Hari ini";
/// hero dengan Teknikal dan Pasar global di kanan; Peta panas, Kondisi pasar,
/// Status data; Berita pasar dan Analisa swing dan ML; Pemindai saham.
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
                    children: [
                      PanelTeknikalDetail(kodeTetap: kodeIhsgYahoo),
                      SizedBox(height: UkuranIhsg.jarak),
                      Expanded(child: PanelPasarGlobal()),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: UkuranIhsg.jarak),
          _Baris(
            tinggi: UkuranIhsg.tinggiBarisB,
            bobot: UkuranIhsg.bobotBarisB,
            anak: [PanelPetaPanas(), PanelKondisiPasar(), PanelStatusData()],
          ),
          SizedBox(height: UkuranIhsg.jarak),
          _Baris(
            tinggi: UkuranIhsg.tinggiBarisC,
            bobot: UkuranIhsg.bobotBarisC,
            anak: [PanelBeritaPasar(), PanelSwingMlIhsg()],
          ),
          SizedBox(height: UkuranIhsg.jarak),
          _PemindaiBisaDiminta(),
        ],
      ),
    );
  }
}

/// Pemindai yang menggulir dirinya ke layar saat diminta (DD47).
class _PemindaiBisaDiminta extends ConsumerWidget {
  const _PemindaiBisaDiminta();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(mintaPemindaiProvider, (_, _) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 200),
      );
    });
    return const PanelPemindai();
  }
}

/// Satu baris panel setinggi [tinggi], lebar tiap panel sebanding [bobot].
class _Baris extends StatelessWidget {
  const _Baris({required this.tinggi, required this.bobot, required this.anak});

  final double tinggi;
  final List<int> bobot;
  final List<Widget> anak;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: tinggi,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < anak.length; i++) ...[
          if (i > 0) const SizedBox(width: UkuranIhsg.jarak),
          Expanded(flex: bobot[i], child: anak[i]),
        ],
      ],
    ),
  );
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
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Text('HARI INI', style: ZyText.panelJudul),
          ),
          // JB19: strip tidak boleh overflow; bila sempit, isinya mengecil.
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Butir(
                    judul: 'Tren IHSG',
                    nilai: tren == null
                        ? teksKosong
                        : '${tren.simbol} ${tren.label}',
                  ),
                  _Butir(
                    judul: 'Stoch RSI %K',
                    nilai: k == null
                        ? teksKosong
                        : '${formatDesimal(k, 1)} · ${zona!.kata}',
                  ),
                  _Butir(judul: 'Naik / turun / tetap', nilai: teksArah),
                  _Butir(judul: 'Perlu perhatian', nilai: teksPerhatian),
                  _ButirJenuh(ringkas: ringkasJenuh(daftar ?? const [])),
                ],
              ),
            ),
          ),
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

/// JB19. "Jenuh bawah" dengan jumlah yang selalu berkata (di strip ini "◆ n"
/// juga berarti "tetap"). Klik mengaktifkan filter Pemindai dan mengosongkan
/// pencarian. Tanpa data: "-".
class _ButirJenuh extends ConsumerWidget {
  const _ButirJenuh({required this.ringkas});

  final RingkasJenuh ringkas;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final butir = [
      (KondisiJenuh.berbalik, ringkas.berbalik),
      (KondisiJenuh.pantau, ringkas.pantau),
      (KondisiJenuh.batal, ringkas.batal),
    ];
    final ucap = ringkas.ada
        ? [for (final (k, n) in butir) '$n ${k.kata.toLowerCase()}'].join(', ')
        : teksKosong;
    return ZyFocusable(
      key: const ValueKey('strip-jenuh'),
      radius: 3,
      semanticLabel: 'Jenuh bawah: $ucap. Buka daftarnya di Pemindai saham',
      onTap: () {
        ref.read(filterPemindaiProvider.notifier).pilih(FilterPemindai.jenuh);
        ref.read(cariKodeProvider.notifier).isi('');
      },
      builder: (context, hover, fokus) => Container(
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: hover ? ZyColors.rowSel : null,
          border: Border.all(color: ZyColors.lineControl),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Jenuh bawah', style: ZyText.catatan),
            if (!ringkas.ada) ...const [
              SizedBox(width: 9),
              Text(teksKosong, style: ZyText.isiTabelAngka),
            ] else
              for (final (k, n) in butir) ...[
                const SizedBox(width: 9),
                Text(
                  '${k.simbol} ${formatInt(n)} ${k.kata.toLowerCase()}',
                  style: ZyText.isiTabelAngka.copyWith(color: k.warna),
                ),
              ],
          ],
        ),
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
        padding: const EdgeInsets.only(right: 24),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(judul, style: ZyText.catatan),
            const SizedBox(width: 8),
            Text(nilai, style: ZyText.isiTabelAngka),
          ],
        ),
      ),
    );
  }
}
