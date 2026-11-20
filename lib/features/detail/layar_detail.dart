import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../shell/saham_terpilih.dart';
import '../utama/panel_chart.dart';
import 'bar_cari_kode.dart';
import 'broker/panel_broker_net10.dart';
import 'broker/panel_broker_summary.dart';
import 'panel_ml_riwayat.dart';
import 'panel_teknikal_detail.dart';
import 'pemilih_keadaan_broker.dart';

/// Ukuran tata letak Detail (kanvas), dalam piksel logis.
abstract final class UkuranDetail {
  /// Tinggi baris 1 (chart | teknikal + broker summary).
  static const double tinggiBaris1 = 860;

  /// Tinggi baris 2 (berita | ML riwayat | broker net 10 hari).
  static const double tinggiBaris2 = 330;

  /// Lebar kolom kanan baris 1.
  static const double lebarKolomKanan = 396;

  /// Lebar panel ML riwayat dan Broker net 10 hari.
  static const double lebarPanelBawah = 420;

  /// Jarak antarpanel.
  static const double jarak = 6;

  /// Tinggi area gambar chart besar (baris 1 dikurangi header panel, judul
  /// harga, toolbar, dan legenda).
  static const double tinggiChart = 700;
}

/// Halaman Detail saham untuk saham terpilih (juga IHSG): kolom "Cari kode"
/// dan tab cepat, chart besar dengan Bollinger, panel Teknikal (10 baris),
/// Broker summary (Semua/Asing), lalu baris kedua: Berita, ML riwayat
/// prediksi, dan Broker net 10 hari.
///
/// Rute `/detail` memakai saham terpilih (global, sama dengan Utama dan bar
/// perintah), bukan `/detail/:kode`, supaya semua halaman tetap mengikuti satu
/// saham terpilih (PUTUSAN P6).
class LayarDetail extends ConsumerWidget {
  /// Membuat layar Detail.
  const LayarDetail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final nama = labelKode(kode);
    final sample = ref.watch(appConfigProvider).mode == ModeData.sample;
    const j = UkuranDetail.jarak;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(j),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(child: BarCariKode()),
              if (kDebugMode && sample) ...[
                const SizedBox(width: 12),
                const PemilihKeadaanBroker(),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const SizedBox(
            height: UkuranDetail.tinggiBaris1,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: PanelChart(
                    tinggiChart: UkuranDetail.tinggiChart,
                    denganBollinger: true,
                  ),
                ),
                SizedBox(width: j),
                SizedBox(
                  width: UkuranDetail.lebarKolomKanan,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: tinggiPanelTeknikalDetail,
                        child: PanelTeknikalDetail(),
                      ),
                      SizedBox(height: j),
                      Expanded(child: PanelBrokerSummary()),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: j),
          SizedBox(
            height: UkuranDetail.tinggiBaris2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _PanelBerita(nama: nama)),
                const SizedBox(width: j),
                const SizedBox(
                  width: UkuranDetail.lebarPanelBawah,
                  child: PanelMlRiwayat(),
                ),
                const SizedBox(width: j),
                const SizedBox(
                  width: UkuranDetail.lebarPanelBawah,
                  child: PanelBrokerNet10(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Panel Berita Detail: dikerjakan di P13, sampai itu status kosong dengan
/// tag FASE BERIKUTNYA.
class _PanelBerita extends StatelessWidget {
  const _PanelBerita({required this.nama});

  final String nama;

  @override
  Widget build(BuildContext context) => ZyPanel(
        judul: 'Berita · $nama',
        child: const ZyEmptyState(
          judul: 'Pengambilan berita dimatikan',
          penjelasan: 'Pengambilan berita dimatikan (market-ml v7), jadi tabel '
              'berita kosong. Panel diisi di P13.',
          status: FreshnessStatus.kosong,
          tag: ZyTag(ZyTagVarian.faseBerikutnya),
        ),
      );
}
