import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../shell/saham_terpilih.dart';
import '../berita/panel_berita.dart';
import '../utama/panel_chart.dart';
import '../../ui/komponen/zy_button.dart';
import '../../core/watchlist/universe.dart' show BarisUniverse;
import '../watchlist/data_universe.dart';
import 'bar_cari_kode.dart';
import 'panel_watchlist_detail.dart';
import '../swing/panel_swing_ringkas.dart';
import 'broker/panel_big_ritel.dart';
import 'broker/panel_net_per_hari.dart';
import 'broker/panel_broker_summary.dart';
import 'panel_ml_riwayat.dart';
import 'panel_teknikal_detail.dart';
import 'pemilih_keadaan_broker.dart';

/// Ukuran tata letak Detail (kanvas), dalam piksel logis.
abstract final class UkuranDetail {
  /// Tinggi baris 1 (chart | teknikal + broker summary).
  static const double tinggiBaris1 = 900;

  /// Tinggi baris 2 (swing | big vs ritel), disesuaikan secukupnya.
  static const double tinggiBaris2 = 340;

  /// Tinggi baris 3 (ML | berita). Broker net per hari berdiri di kolom kanan
  /// setinggi baris 2 dan 3 sekaligus.
  static const double tinggiBaris3 = 380;

  /// Lebar kolom kanan baris 1.
  static const double lebarKolomKanan = 396;

  /// Lebar panel Analisa swing (baris 2).
  static const double lebarPanelSwing = 480;

  /// Lebar panel ML riwayat dan Broker net per hari.
  static const double lebarPanelBawah = 420;

  /// Jarak antarpanel.
  static const double jarak = 6;

  /// Tinggi area gambar chart besar (baris 1 dikurangi header panel, judul
  /// harga, toolbar, dan legenda).
  static const double tinggiChart = 740;
}

/// Halaman Detail saham untuk saham terpilih (bukan IHSG: indeks hanya dilihat
/// di Utama, dan bila IHSG terpilih halaman ini menampilkan penjelasan): kolom "Cari kode"
/// dan tab cepat, chart besar dengan Bollinger, panel Teknikal (10 baris),
/// Broker summary (Semua/Asing), lalu baris kedua: Berita, ML riwayat
/// prediksi, dan Broker net 10 hari.
///
/// Rute `/detail` memakai saham terpilih (global, sama dengan Utama dan bar
/// perintah), bukan `/detail/:kode`, supaya semua halaman tetap mengikuti satu
/// saham terpilih (PUTUSAN P6).
///
/// Saham terpilih awal aplikasi adalah IHSG, yang tidak punya Detail. Saat
/// layar ini dibuka dengan IHSG terpilih, saham pertama di watchlist Detail
/// (urutan teratas: ber-B dulu, lalu abjad) dipilih otomatis, SEKALI per
/// pembukaan. Memilih IHSG lagi dari kolom Cari kode tidak dibatalkan.
class LayarDetail extends ConsumerStatefulWidget {
  /// Membuat layar Detail.
  const LayarDetail({super.key});

  @override
  ConsumerState<LayarDetail> createState() => _LayarDetailState();
}

class _LayarDetailState extends ConsumerState<LayarDetail> {
  bool _sudahMemilihAwal = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<List<BarisUniverse>>>(
      daftarUniverseProvider,
      (_, baru) => _pilihAwal(baru),
      fireImmediately: true,
    );
  }

  /// Memilih saham teratas bila IHSG masih terpilih dan daftar sudah terbaca.
  /// Dijalankan setelah frame supaya tidak mengubah state saat membangun.
  void _pilihAwal(AsyncValue<List<BarisUniverse>> daftar) {
    if (_sudahMemilihAwal) return;
    final isi = daftar.value;
    if (isi == null) return; // masih memuat atau gagal: penjelasan tetap tampil
    _sudahMemilihAwal = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (isIndeks(ref.read(sahamTerpilihProvider)) && isi.isNotEmpty) {
        ref.read(sahamTerpilihProvider.notifier).pilih(isi.first.kode);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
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
            BarCariKode(),
            SizedBox(height: 8),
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
                      PanelTeknikalDetail(),
                      SizedBox(height: j),
                      Expanded(child: PanelBrokerSummary()),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: j),
          const SizedBox(
            height:
                UkuranDetail.tinggiBaris2 +
                j +
                UkuranDetail.tinggiBaris3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Kiri: Swing | Big vs ritel, lalu ML | Berita. Kanan: Broker
                // net per hari setinggi dua baris, supaya empat grafiknya
                // tampil tanpa digulir.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: UkuranDetail.tinggiBaris2,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: UkuranDetail.lebarPanelSwing,
                              child: PanelSwingRingkas(),
                            ),
                            SizedBox(width: j),
                            Expanded(child: PanelBigRitel()),
                          ],
                        ),
                      ),
                      SizedBox(height: j),
                      SizedBox(
                        height: UkuranDetail.tinggiBaris3,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: UkuranDetail.lebarPanelBawah,
                              child: PanelMlRiwayat(),
                            ),
                            SizedBox(width: j),
                            Expanded(child: PanelBerita()),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: j),
                SizedBox(
                  width: UkuranDetail.lebarPanelBawah,
                  child: PanelNetPerHari(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
