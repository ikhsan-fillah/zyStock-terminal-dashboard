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
import '../../data/seluler/providers_seluler.dart';
import '../swing/data_swing.dart';
import '../utama/chart/data_chart.dart';
import '../utama/chart/data_chart_siang.dart';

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

/// MC4. Bar untuk chart: riwayat panjang (dan bar hari ini) begitu siap,
/// sebelumnya atau bila gagal memakai bar Detail.
final dataChartHpProvider = Provider.family<AsyncValue<DataDetail>, String>((
  ref,
  kode,
) {
  final awal = ref.watch(dataDetailProvider(kode));
  final panjang = ref.watch(dataChartSiangProvider(kode)).value?.data;
  if (panjang == null ||
      panjang.kosong ||
      panjang.kode != kode ||
      panjang.jumlah < (awal.value?.data.jumlah ?? 0)) {
    return awal;
  }
  // diterima < diminta: tidak ada lagi permintaan bar lama.
  return AsyncValue.data((
    data: panjang,
    diterima: panjang.jumlah,
    diminta: panjang.jumlah + 1,
  ));
});

/// Jendela chart. Kembali ke awal saat saham diganti.
class JendelaDetailNotifier extends Notifier<JendelaChart> {
  /// [lebarAwal] candle saat dibuka.
  JendelaDetailNotifier([this.lebarAwal = lebarJendelaAwal]);

  /// Lebar bawaan.
  final int lebarAwal;

  @override
  JendelaChart build() {
    final kode = ref.watch(sahamTerpilihProvider);
    // MC13: bar hari ini datang saat melihat masa lalu; layar diam.
    ref.listen(dataChartHpProvider(kode), (lama, baru) {
      final a = lama?.value?.data, b = baru.value?.data;
      if (a == null || b == null || a.adaHariIni || !b.adaHariIni) return;
      if (state.geser > 0) {
        state = JendelaChart(lebar: state.lebar, geser: state.geser + 1);
      }
    });
    return JendelaChart(lebar: lebarAwal);
  }

  /// Memasang jendela hasil gerakan.
  void atur(JendelaChart jendela) => state = jendela;

  /// Kembali ke tampilan awal.
  void awal() => state = JendelaChart(lebar: lebarAwal);
}

/// Jendela chart kartu Detail (60H).
final jendelaDetailProvider =
    NotifierProvider<JendelaDetailNotifier, JendelaChart>(
      JendelaDetailNotifier.new,
    );

/// MC3. Jendela chart penuh (bawaan 90H).
final jendelaPenuhProvider =
    NotifierProvider<JendelaDetailNotifier, JendelaChart>(
      () => JendelaDetailNotifier(90),
    );

/// MC2. Bawaan (USULAN): semua menyala kecuali Bollinger dan Fibo.
const KonfigChart konfigAwalHp = KonfigChart(sr: true);

/// Indikator yang menyala, diingat di HP (MC1: kartu dan chart penuh sama).
class KonfigDetailNotifier extends Notifier<KonfigChart> {
  @override
  KonfigChart build() {
    final nama = ref.watch(pengaturanSelulerProvider)?.indikatorChart;
    if (nama == null) return konfigAwalHp;
    final n = nama.toSet();
    return KonfigChart(
      ma20: n.contains('ma20'),
      ma50: n.contains('ma50'),
      bollinger: n.contains('bollinger'),
      sr: n.contains('sr'),
      fibo: n.contains('fibo'),
      volume: n.contains('volume'),
      rsi: n.contains('rsi'),
      macd: n.contains('macd'),
    );
  }

  /// Memasang dan menyimpan indikator.
  void atur(KonfigChart k) {
    state = k;
    ref.read(pengaturanSelulerProvider)?.simpanIndikatorChart([
      if (k.ma20) 'ma20',
      if (k.ma50) 'ma50',
      if (k.bollinger) 'bollinger',
      if (k.sr) 'sr',
      if (k.fibo) 'fibo',
      if (k.volume) 'volume',
      if (k.rsi) 'rsi',
      if (k.macd) 'macd',
    ]);
  }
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
