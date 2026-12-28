import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/tampilan/tombol_tanya.dart';
import '../../core/config/app_config.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../bersama/saham_terpilih.dart';
import '../utama/panel_chart.dart';
import '../../ui/komponen/zy_button.dart';
import '../watchlist/data_universe.dart';
import 'panel_watchlist_detail.dart';
import 'broker/panel_broker_summary.dart';
import 'jenuh_bawah/tag_jenuh_harga.dart';
import 'panel_teknikal_detail.dart';
import 'pemilih_keadaan_broker.dart';
import 'tab_detail.dart';

/// Ukuran tata letak Detail (kanvas), dalam piksel logis.
abstract final class UkuranDetail {
  /// Tinggi baris 1 (chart | teknikal + broker summary). Di bawahnya bilah tab
  /// dan area tab ([UkuranTabDetail]).
  static const double tinggiBaris1 = 830;

  /// Lebar kolom kanan baris 1.
  static const double lebarKolomKanan = 396;

  /// Jarak antarpanel.
  static const double jarak = UkuranTabDetail.jarak;

  /// Tinggi area gambar chart besar (baris 1 dikurangi header panel, judul
  /// harga, toolbar, dan legenda).
  static const double tinggiChart = 670;
}

/// Halaman Detail saham untuk saham terpilih (bukan IHSG: indeks hanya dilihat
/// di tab IHSG): chart besar dengan Bollinger, panel Teknikal (10 baris),
/// Broker summary (Semua/Asing), lalu bilah tab Broker, Analisa, dan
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(j),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (kDebugMode && sample) ...const [
            Align(
              alignment: Alignment.centerRight,
              child: PemilihKeadaanBroker(),
            ),
            SizedBox(height: 8),
          ],
          SizedBox(
            height: UkuranDetail.tinggiBaris1,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (terbuka) ...const [
                  SizedBox(
                    width: lebarWatchlistDetail,
                    child: PanelWatchlistDetail(),
                  ),
                  SizedBox(width: j),
                ],
                Expanded(
                  child: PanelChart(
                    tinggiChart: UkuranDetail.tinggiChart,
                    denganBollinger: true,
                    denganZoom: true,
                    denganJenuh: true, // JB14
                    aksi: const TombolTanyaSaham(),
                    tagHarga: tagJenuhHarga, // JB15
                    // Watchlist terbuka tidak mengecilkan candle: plot
                    // menyempit, jadi hari yang terlihat berkurang (4d).
                    selisihLebarPenuh:
                        terbuka ? lebarWatchlistDetail + j : 0,
                    tombolAwalJudul: ZyButton(
                      label: terbuka ? '< Watchlist' : '> Watchlist',
                      besar: true,
                      semanticLabel: terbuka
                          ? 'Sembunyikan watchlist'
                          : 'Tampilkan watchlist',
                      onPressed: () => ref
                          .read(watchlistTerbukaProvider.notifier)
                          .balik(),
                    ),
                  ),
                ),
                const SizedBox(width: j),
                const SizedBox(
                  width: UkuranDetail.lebarKolomKanan,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TeknikalBisaDiminta(),
                      SizedBox(height: j),
                      Expanded(child: PanelBrokerSummary()),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: j),
          const BilahTabDetail(),
          const SizedBox(height: j),
          const AreaTabDetail(),
        ],
      ),
    );
  }
}

/// DD35. Panel Teknikal yang menggulirkan dirinya ke layar saat diminta.
class _TeknikalBisaDiminta extends ConsumerWidget {
  const _TeknikalBisaDiminta();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(mintaTeknikalProvider, (_, _) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 200),
      );
    });
    return const PanelTeknikalDetail();
  }
}
