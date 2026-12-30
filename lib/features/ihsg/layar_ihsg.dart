import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data_pemindai.dart';
import 'panel_chart_ihsg.dart';
import 'panel_kondisi_global.dart';
import 'panel_pemindai.dart';
import 'panel_peta_panas.dart';
import 'panel_status_berita_swing.dart';
import 'panel_teknikal_ihsg.dart';
import 'strip_ihsg.dart';

/// DD49. Ukuran tata letak halaman IHSG (kanvas 05, lebar 1440), piksel logis.
/// Lebar kolom dipakai sebagai bobot, jadi ikut melebar dan menyempit.
abstract final class UkuranIhsg {
  /// Jarak antarpanel dan tepi.
  static const double jarak = 6;

  /// Tinggi baris chart, Kondisi pasar, dan Teknikal IHSG.
  static const double tinggiBarisChart = 304;

  /// Tinggi baris Peta panas dan Pasar global.
  static const double tinggiBarisPeta = 422;

  /// Tinggi baris Berita pasar, Analisa swing, dan Status data.
  static const double tinggiBarisBerita = 304;

  /// Bobot lebar tiap baris.
  static const List<int> bobotBarisChart = [822, 302, 292];

  /// Peta panas, Pasar global.
  static const List<int> bobotBarisPeta = [1082, 340];

  /// Berita pasar, Analisa swing, Status data.
  static const List<int> bobotBarisBerita = [466, 610, 340];
}

/// Halaman IHSG, dari atas: strip; chart, Kondisi pasar, dan Teknikal IHSG;
/// Pemindai saham; Peta panas dan Pasar global; Berita pasar, Analisa swing,
/// dan Status data.
class LayarIhsg extends ConsumerWidget {
  /// Membuat layar.
  const LayarIhsg({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StripIhsg(key: Key('dd-ihsg-strip')),
          Padding(
            padding: EdgeInsets.all(UkuranIhsg.jarak),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Baris(
                  tinggi: UkuranIhsg.tinggiBarisChart,
                  bobot: UkuranIhsg.bobotBarisChart,
                  anak: [
                    PanelChartIhsg(key: Key('dd-ihsg-chart')),
                    PanelKondisiPasar(key: Key('dd-ihsg-kondisi')),
                    PanelTeknikalIhsg(key: Key('dd-ihsg-teknikal')),
                  ],
                ),
                SizedBox(height: UkuranIhsg.jarak),
                _PemindaiBisaDiminta(),
                SizedBox(height: UkuranIhsg.jarak),
                _Baris(
                  tinggi: UkuranIhsg.tinggiBarisPeta,
                  bobot: UkuranIhsg.bobotBarisPeta,
                  anak: [
                    PanelPetaPanas(key: Key('dd-ihsg-peta')),
                    PanelPasarGlobal(key: Key('dd-ihsg-global')),
                  ],
                ),
                SizedBox(height: UkuranIhsg.jarak),
                _Baris(
                  tinggi: UkuranIhsg.tinggiBarisBerita,
                  bobot: UkuranIhsg.bobotBarisBerita,
                  anak: [
                    PanelBeritaPasar(key: Key('dd-ihsg-berita')),
                    PanelSwingMlIhsg(key: Key('dd-ihsg-swing')),
                    PanelStatusData(key: Key('dd-ihsg-status')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pemindai yang menggulir dirinya ke layar saat diminta (DD47, DD51).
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
    return const PanelPemindai(key: Key('dd-ihsg-pemindai'));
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
