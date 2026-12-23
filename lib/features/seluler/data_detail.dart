/// Data tab Detail HP: bar dan indikator saham terpilih (dimuat bertahap),
/// jendela dan indikator chart, serta analisa swing saham itu.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/chart/rentang_chart.dart';
import '../../core/seluler/detail_saham.dart';
import '../../core/seluler/ringkasan_malam.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/repositories/providers.dart';
import '../swing/data_swing.dart';
import '../utama/chart/data_chart.dart';

/// Bar satu saham beserta indikatornya, dan berapa yang diminta.
typedef DataDetail = ({DataChart data, int diterima, int diminta});

/// Banyak bar yang diminta untuk [kode].
int jumlahBarDetail(Map<String, int> peta, String kode) =>
    peta[kode] ?? barAwalDetail;

/// Banyak bar per saham; bertambah saat chart digulir ke ujung kiri.
class JumlahBarDetailNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  /// Meminta bar yang lebih lama untuk [kode].
  void tambah(String kode) {
    final baru = (jumlahBarDetail(state, kode) + tambahBarDetail).clamp(
      barAwalDetail,
      barMaksDetail,
    );
    if (baru != state[kode]) state = {...state, kode: baru};
  }
}

/// Banyak bar yang diminta per saham.
final jumlahBarDetailProvider =
    NotifierProvider<JumlahBarDetailNotifier, Map<String, int>>(
      JumlahBarDetailNotifier.new,
    );

/// Bar dan indikator [kode]. Saat bar ditambah, data lama tetap tampil.
final dataDetailProvider = FutureProvider.family<DataDetail, String>((
  ref,
  kode,
) async {
  final diminta = ref.watch(
    jumlahBarDetailProvider.select((m) => jumlahBarDetail(m, kode)),
  );
  final bar = await ref
      .watch(hargaRepositoryProvider)
      .bar(kode, jumlah: diminta);
  return (
    data: DataChart.dari(kode, bar),
    diterima: bar.length,
    diminta: diminta,
  );
}, retry: (_, _) => null);

/// Jendela chart (kartu dan layar penuh memakai yang sama). Kembali ke awal
/// saat saham diganti.
class JendelaDetailNotifier extends Notifier<JendelaChart> {
  @override
  JendelaChart build() {
    ref.watch(sahamTerpilihProvider);
    return const JendelaChart();
  }

  /// Memasang jendela hasil gerakan.
  void atur(JendelaChart jendela) => state = jendela;

  /// Kembali ke tampilan awal.
  void awal() => state = const JendelaChart();
}

/// Jendela chart Detail.
final jendelaDetailProvider =
    NotifierProvider<JendelaDetailNotifier, JendelaChart>(
      JendelaDetailNotifier.new,
    );

/// Indikator awal di HP: MA20 dan MA50 saja (artboard 3).
const KonfigChart konfigAwalHp = KonfigChart(
  volume: false,
  rsi: false,
  macd: false,
);

/// Indikator yang menyala.
class KonfigDetailNotifier extends Notifier<KonfigChart> {
  @override
  KonfigChart build() => konfigAwalHp;

  /// Memasang indikator.
  void atur(KonfigChart konfig) => state = konfig;
}

/// Indikator chart Detail.
final konfigDetailProvider =
    NotifierProvider<KonfigDetailNotifier, KonfigChart>(
      KonfigDetailNotifier.new,
    );

/// Analisa swing terbaru satu saham dan status sentuhnya.
typedef SwingDetail = ({SwingAnalisa analisa, LihatStatusSwing status});

/// Analisa swing saham [kode]; null bila belum ada atau belum terbaca.
final swingDetailProvider = Provider.family<SwingDetail?, String>((ref, kode) {
  final a = ref.watch(swingTerbaruProvider(kode)).value;
  if (a == null) return null;
  return (analisa: a, status: ref.watch(statusAnalisaSwingProvider(a.id)));
});

/// Bahan hitungan jarak level untuk strip swing.
AnalisaPantau pantauDetail(SwingDetail s, double? tutup) {
  final a = s.analisa;
  final baris = switch (s.status) {
    StatusSwingAda(:final status) => status,
    _ => null,
  };
  return AnalisaPantau(
    id: a.id ?? a.kunci,
    kode: a.ticker,
    status: baris?.status,
    tutup: tutup,
    zonaBawah: a.zonaBawah,
    zonaAtas: a.zonaAtas,
    sl: a.sl,
    tp1: a.tp1,
    tp2: a.tp2,
    tp1SudahTersentuh: baris?.tp1Tanggal != null,
    keluarAntrean: baris?.keluarAntrean ?? false,
  );
}
