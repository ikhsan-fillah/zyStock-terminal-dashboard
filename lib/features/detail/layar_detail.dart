import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../bersama/saham_terpilih.dart';
import '../utama/panel_chart.dart';
import '../watchlist/data_universe.dart';
import 'buy_sell/baris_tanda.dart';
import 'buy_sell/data_buy_sell.dart';
import 'buy_sell/lapisan_tanda.dart';
import 'panel_watchlist_detail.dart';
import 'jenuh_bawah/tag_jenuh_harga.dart';
import 'panel_kanan_detail.dart';
import 'pemilih_keadaan_broker.dart';
import 'tab_detail.dart';
import 'tombol_chart.dart';

/// Ukuran tata letak Detail (kanvas 06), dalam piksel logis.
abstract final class UkuranDetail {
  /// DD60, DD61. Tinggi baris 1: panel saham | chart | panel kanan.
  static const double tinggiBaris1 = 592;

  /// DD61. Tambahan tinggi baris 1 saat chart diperbesar.
  static const double tambahPerbesar = 190;

  /// Lebar kolom kanan baris 1.
  static const double lebarKolomKanan = 370;

  /// Jarak antarpanel.
  static const double jarak = UkuranTabDetail.jarak;
}

/// Halaman Detail saham untuk saham terpilih (bukan IHSG: indeks hanya dilihat
/// di tab IHSG): chart dengan Bollinger, panel kanan bertab Teknikal dan
/// Broker summary, lalu bilah tab Broker, Analisa, dan
/// Fundamental ([BilahTabDetail], [AreaTabDetail]). Kode dan pemilih saham ada
/// di bar saham di atasnya (DD30).
///
/// Rute `/detail` memakai saham terpilih (global, sama dengan Utama dan bar
/// perintah), bukan `/detail/:kode`, supaya semua halaman tetap mengikuti satu
/// saham terpilih (PUTUSAN P6).
///
/// DD41. Bar saham mengganti IHSG dengan saham terakhir atau pertama saat
/// halaman saham dibuka; penjelasan di bawah hanya tampil selama daftar saham
/// belum terbaca.
class LayarDetail extends ConsumerWidget {
  /// Membuat layar Detail.
  const LayarDetail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final sample = ref.watch(appConfigProvider).mode == ModeData.sample;
    final terbuka = ref.watch(watchlistTerbukaProvider);
    const j = UkuranDetail.jarak;
    if (isIndeks(kode)) {
      return const Padding(
        padding: EdgeInsets.all(j),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ZyEmptyState(
              judul: 'Detail hanya untuk saham',
              penjelasan: pesanDetailHanyaSaham,
              status: FreshnessStatus.kosong,
            ),
          ],
        ),
      );
    }
    // DD61. Perbesar menambah tinggi, bukan lebar.
    final tambah = ref.watch(chartBesarProvider)
        ? UkuranDetail.tambahPerbesar
        : 0.0;
    final tanda = ref.watch(pilihanTandaProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(j),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, batas) => SizedBox(
              // LB3. Baris "Label" menambah tinggi baris 1, bukan mengecilkan
              // chart.
              height:
                  UkuranDetail.tinggiBaris1 +
                  tambah +
                  (tanda != PilihanTanda.terkuat
                      ? 0
                      : tinggiBarisLabel(
                          batas.maxWidth -
                              (terbuka ? lebarWatchlistDetail + j : 0) -
                              UkuranDetail.lebarKolomKanan -
                              j,
                          MediaQuery.textScalerOf(context),
                        )),
              child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (terbuka) ...const [
                  SizedBox(
                    key: ValueKey('dd-panel-saham'),
                    width: lebarWatchlistDetail,
                    child: PanelWatchlistDetail(),
                  ),
                  SizedBox(width: j),
                ],
                Expanded(
                  key: const ValueKey('dd-panel-chart'),
                  child: PanelChart(
                    tinggiChart: tinggiChartDetail + tambah,
                    denganBollinger: true,
                    denganZoom: true,
                    denganJenuh: true, // JB14
                    denganSiang: true, // SG10
                    barisTanda: const BarisTanda(), // LB3
                    lapisan: (kode, scene) =>
                        LapisanTanda(kode: kode, scene: scene),
                    tagHarga: tagJenuhHarga, // JB15
                    // Panel saham terbuka tidak mengecilkan candle: plot
                    // menyempit, jadi hari yang terlihat berkurang (4d).
                    selisihLebarPenuh: terbuka ? lebarWatchlistDetail + j : 0,
                    tombolAwal: const TombolPanelSaham(),
                    tombolAkhir: const TombolPerbesar(),
                  ),
                ),
                const SizedBox(width: j),
                const SizedBox(
                  key: ValueKey('dd-panel-kanan'),
                  width: UkuranDetail.lebarKolomKanan,
                  child: _KananBisaDiminta(),
                ),
              ],
            ),
            ),
          ),
          const SizedBox(height: j),
          const BilahTabDetail(),
          const SizedBox(height: j),
          const AreaTabDetail(),
          if (kDebugMode && sample) ...const [
            SizedBox(height: 8),
            // Di kiri: pojok kanan bawah dipakai tombol chat.
            Align(
              alignment: Alignment.centerLeft,
              child: PemilihKeadaanBroker(),
            ),
          ],
        ],
      ),
    );
  }
}

/// DD35. Panel kanan yang menggulirkan dirinya ke layar saat tab Teknikal
/// diminta.
class _KananBisaDiminta extends ConsumerWidget {
  const _KananBisaDiminta();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(mintaTeknikalProvider, (_, _) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 200),
      );
    });
    return const PanelKananDetail();
  }
}
