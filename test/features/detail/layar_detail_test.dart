import 'dart:ui' show SemanticsRole, Tristate;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsData;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/komponen/zy_button.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/ml_prediction.dart';
import 'package:zystock/data/repositories/ml_repository.dart';
import 'package:zystock/data/repositories/ml_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/broker/panel_net_per_hari.dart';
import 'package:zystock/features/swing/panel_swing_ringkas.dart';
import 'package:zystock/features/detail/broker/panel_broker_summary.dart';
import 'package:zystock/features/detail/layar_detail.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/features/detail/broker/panel_big_ritel.dart';
import 'package:zystock/features/utama/panel_chart.dart';
import 'package:zystock/features/watchlist/data_universe.dart';
import 'package:zystock/features/detail/panel_ml_riwayat.dart';
import 'package:zystock/features/ml_kalibrasi/panel_kalibrasi.dart';
import 'package:zystock/core/broker/cakupan_hari.dart';
import 'package:zystock/core/indikator/sr_fibo.dart';
import 'package:zystock/features/detail/broker/rentang_broker.dart';
import 'package:zystock/features/utama/teknikal/format_teknikal.dart';
import 'package:zystock/features/detail/panel_watchlist_detail.dart';
import 'package:zystock/features/detail/panel_teknikal_detail.dart';
import 'package:zystock/features/detail/pemilih_keadaan_broker.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/utama/teknikal/panel_teknikal.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';

import '../shell/fake_harga.dart';

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

/// Repositori ML contoh yang belum punya satu pun prediksi per saham.
class _TanpaPrediksi extends MlRepositoryContoh {
  const _TanpaPrediksi();

  @override
  Future<List<MlPrediction>> prediksi(
    String ticker, {
    int batas = 30,
    String? modelVersion,
  }) async => const [];
}

/// Membuka Detail. Bawaan memilih BBCA: IHSG indeks, bukan saham, jadi tidak
/// punya Detail (21 Nov 2026). [kode] = IHSG dipakai untuk menguji penjelasannya.
Future<void> _bukaDetail(
  WidgetTester tester, {
  Size ukuran = const Size(1440, 1500),
  String kode = 'BBCA',
  MlRepository? ml,
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(const AppConfig(
        supabaseUrl: '',
        supabasePublishableKey: '',
        modeMentah: 'sample',
      )),
      hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
      sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
      if (ml != null) mlRepositoryProvider.overrideWithValue(ml),
    ],
    child: const ZyStockApp(),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Detail saham'));
  await tester.pumpAndSettle();
}

/// Widget Semantics berlabel [label] (tanpa menyalakan pohon semantik).
Finder _semantik(String label) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == label,
    );

/// Membuka tab bawah [label] lewat bilah tab Detail (bukan tab halaman).
Future<void> _bukaTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
    of: find.byType(BilahTabDetail),
    matching: find.text(label),
  ));
  await tester.pumpAndSettle();
}

TabDetail _tabAktif(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(LayarDetail)),
    ).read(tabDetailProvider);

Size _ukuran(WidgetTester tester, Finder f) => tester.getSize(f);

Finder _panel(String judulKapital) => find.ancestor(
      of: find.text(judulKapital),
      matching: find.byType(ZyPanel),
    );

Finder _kunci(String k) => find.byKey(ValueKey(k));

/// Membuka tab Broker summary panel kanan (DD65).
Future<void> _bukaBrokerSummary(WidgetTester tester) async {
  await tester.tap(_kunci('dd-tab-kanan-broker'));
  await tester.pumpAndSettle();
}

void main() {
  // BS6. Klik mouse sungguhan: kursor diam dulu, tombol ditahan beberapa bingkai,
  // tangan bergeser sedikit. Halaman yang bisa digulir tidak boleh merebutnya.
  testWidgets('BS6: klik mouse pada tanda di chart membuka kartu', (t) async {
    await _bukaDetail(t, ukuran: const Size(1440, 900));
    final tanda = find
        .byWidgetPredicate(
          (w) => switch (w.key) {
            ValueKey<String>(:final value) => value.startsWith('bs-tanda-'),
            _ => false,
          },
        )
        .last;
    final m = await t.createGesture(kind: PointerDeviceKind.mouse);
    await m.addPointer(location: Offset.zero);
    for (final geser in [0.0, 6.0]) {
      final titik = t.getCenter(tanda);
      await m.moveTo(titik);
      await t.pump(const Duration(seconds: 1));
      await m.down(titik);
      await t.pump(const Duration(milliseconds: 120));
      if (geser > 0) await m.moveTo(titik + Offset(geser, 0));
      await t.pump();
      await m.up();
      await t.pumpAndSettle();
      final tutup = find.byKey(const Key('bs-kartu-tutup'));
      expect(tutup, findsOneWidget, reason: 'geser $geser');
      await t.tap(tutup);
      await t.pumpAndSettle();
    }
    await m.removePointer();
  });

  _tabBawah();
  _n5();
  group('halaman Detail', () {
    testWidgets('semua panel tampil untuk saham terpilih, per tab',
        (tester) async {
      await _bukaDetail(tester);
      expect(find.byType(LayarDetail), findsOneWidget);
      void ada(List<String> judul) {
        for (final j in judul) {
          expect(find.text(j), findsOneWidget, reason: j);
        }
      }

      ada(['Teknikal', 'Broker summary', 'Indikator']);
      // Bawaan: tab Broker.
      ada([
        'Big player vs ritel',
        'Broker · net per hari',
        'Broker flow · net kumulatif',
      ]);
      expect(find.text('Berita · BBCA'), findsNothing);
      await _bukaTab(tester, 'Analisa');
      ada(['Berita · BBCA', 'ML · riwayat prediksi · BBCA']);
      expect(find.byType(PanelSwingRingkas), findsOneWidget);
      // Hanya satu isi tab yang dibangun.
      expect(find.byType(PanelBigRitel), findsNothing);
      expect(find.byType(PanelNetPerHari), findsNothing);
      await _bukaTab(tester, 'Fundamental');
      ada(['Fundamental · ringkas']);
      expect(find.byType(PanelMlRiwayat), findsNothing);
    });

    testWidgets('tinggi area: tiap tab setinggi isinya sendiri, panel sebaris sama',
        (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      final tinggi = <String, double>{};
      for (final t in ['Broker', 'Analisa', 'Fundamental', 'Teknikal saham']) {
        await _bukaTab(tester, t);
        tinggi[t] = _ukuran(tester, find.byType(AreaTabDetail)).height;
        expect(tinggi[t], greaterThan(0), reason: t);
      }
      // Tidak ada satu tinggi untuk semua tab, dan Teknikal saham (sembilan
      // kartu 272, DD72) tumbuh jauh melewati tinggi terkecil.
      expect(tinggi.values.toSet().length, greaterThan(1));
      expect(tinggi['Teknikal saham'], greaterThan(46 + 3 * (6 + 272)));
      await _bukaTab(tester, 'Analisa');
      final area = _ukuran(tester, find.byType(PanelSwingRingkas)).height;
      for (final j in ['ML · riwayat prediksi · BBCA', 'Berita · BBCA']) {
        expect(_ukuran(tester, _panel(j)).height, area, reason: j);
      }
    });

    // Ukuran baris 1 terhadap kanvas diperiksa di test/desain/detail_test.dart.
    testWidgets('tata letak 1440: bilah tab 38, area selebar isi, jarak 6', (
      tester,
    ) async {
      // Cukup tinggi supaya halaman tidak bergulir (tanpa ruang bilah).
      await _bukaDetail(tester, ukuran: const Size(1440, 2600));
      expect(_ukuran(tester, find.byType(BilahTabDetail)).height, 38);
      expect(_ukuran(tester, find.byType(AreaTabDetail)).width, 1428);
      final bawahChart = tester.getRect(_kunci('dd-panel-chart')).bottom;
      final bilah = tester.getRect(find.byType(BilahTabDetail));
      expect(bilah.top - bawahChart, 6);
      expect(tester.getRect(find.byType(AreaTabDetail)).top - bilah.bottom, 6);
    });

    testWidgets('TB1: dua baris; 1280, 1440, 1920, watchlist buka dan tutup', (
      tester,
    ) async {
      for (final lebar in [1280.0, 1440.0, 1920.0]) {
        await tester.pumpWidget(const SizedBox());
        await _bukaDetail(tester, ukuran: Size(lebar, 900));
        for (final watchlist in [true, false]) {
          final alasan = '$lebar watchlist $watchlist';
          if (!watchlist) {
            await tester.tap(_kunci('dd-tombol-panel-saham'));
            await tester.pumpAndSettle();
          }
          final area = tester.getRect(find.byType(AreaTabDetail));
          final big = tester.getRect(_panel('Big player vs ritel'));
          final flow = tester.getRect(_panel('Broker flow · net kumulatif'));
          final net = tester.getRect(_panel('Broker · net per hari'));
          expect(big.width, 500, reason: alasan);
          expect(big.left, area.left, reason: alasan);
          expect(flow.left - big.right, 6, reason: alasan);
          expect(flow.right, area.right, reason: alasan);
          expect(flow.top, big.top, reason: alasan);
          expect(flow.height, big.height, reason: alasan);
          expect(net.width, area.width, reason: alasan);
          expect(net.top - big.bottom, 6, reason: alasan);
          // TB2: tidak ada area gulir di dalam panel net per hari.
          expect(
            find.descendant(
              of: _panel('Broker · net per hari'),
              matching: find.byType(Scrollable),
            ),
            findsNothing,
            reason: alasan,
          );
          expect(tester.takeException(), isNull, reason: alasan);
        }
        await tester.tap(_kunci('dd-tombol-panel-saham'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('TB8: pilihan Broker flow bertahan saat lebar berubah', (
      tester,
    ) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      final flow = _panel('Broker flow · net kumulatif');
      Finder harga() => find.descendant(
        of: flow,
        matching: find.widgetWithText(ZyButton, 'Harga'),
      );
      final awal = tester.widget<ZyButton>(harga()).selected;
      await tester.ensureVisible(harga());
      await tester.tap(harga());
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1920, 2000);
      await tester.pumpAndSettle();
      await tester.tap(find.text('7D').first);
      await tester.pumpAndSettle();
      expect(awal, isNotNull);
      expect(tester.widget<ZyButton>(harga()).selected, isNot(awal));
    });

    testWidgets('lebar kolom tab Analisa 480 / 420 / fleksibel',
        (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      await _bukaTab(tester, 'Analisa');
      // Tinggi baris tiga panel; panel kalibrasi ML ada di baris sendiri di
      // bawahnya, jadi tinggi area tab tidak lagi sama dengan tinggi baris.
      final t = _ukuran(tester, find.byType(PanelSwingRingkas)).height;
      expect(_ukuran(tester, find.byType(AreaTabDetail)).height, greaterThan(t));
      expect(_ukuran(tester, find.byType(PanelSwingRingkas)), Size(480, t));
      expect(_ukuran(tester, _panel('ML · riwayat prediksi · BBCA')),
          Size(420, t));
      // Kolom fleksibel.
      expect(_ukuran(tester, _panel('Berita · BBCA')), Size(516, t));
    });

    testWidgets('panel kalibrasi ML: di bawah riwayat prediksi, selebar kolom ML',
        (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2400));
      await _bukaTab(tester, 'Analisa');
      final riwayat = tester.getRect(find.byType(PanelMlRiwayat));
      final kalibrasi = tester.getRect(find.byType(PanelKalibrasiMl));
      expect(kalibrasi.left, riwayat.left);
      expect(kalibrasi.width, riwayat.width);
      expect(kalibrasi.top - riwayat.bottom, 6);
      expect(find.textContaining('Semua saham · model'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PanelKalibrasiMl),
          matching: find.textContaining('CONTOH'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('tidak overflow pada ukuran minimum 1280x700 (K9)', (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1280, 700));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('BBCA').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final t in ['Analisa', 'Fundamental', 'Broker']) {
        await tester.ensureVisible(find.byType(BilahTabDetail));
        await tester.pumpAndSettle();
        await _bukaTab(tester, t);
        expect(tester.takeException(), isNull, reason: t);
      }
      // TB1: pada 1280 Big player tetap 500 dan Net per hari selebar area.
      expect(_ukuran(tester, _panel('Big player vs ritel')).width, 500);
      expect(
        _ukuran(tester, _panel('Broker · net per hari')).width,
        _ukuran(tester, find.byType(AreaTabDetail)).width,
      );
    });

    testWidgets('Bollinger tersedia di Detail, tidak di Orbit (Utama sementara)', (tester) async {
      await _bukaDetail(tester);
      expect(find.text('Bollinger'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^BB [0-9-]')), findsOneWidget);
      await tester.tap(find.text('Orbit'));
      await tester.pumpAndSettle();
      expect(find.text('Bollinger'), findsNothing);
      expect(find.textContaining(RegExp(r'^BB [0-9-]')), findsNothing);
    });

    testWidgets('tombol BB menyalakan dan mematikan pita', (tester) async {
      await _bukaDetail(tester);
      expect(find.textContaining(RegExp(r'^BB [0-9-]')), findsOneWidget);
      await tester.tap(find.text('Bollinger'));
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'^BB [0-9-]')), findsNothing);
      await tester.tap(find.text('Bollinger'));
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'^BB [0-9-]')), findsOneWidget);
    });

    testWidgets('panel Teknikal punya baris sesuai revisi (Stoch RSI dan S/R pivot, tanpa RSI 14)', (tester) async {
      await _bukaDetail(tester);
      final baris = find.descendant(
        of: find.byType(PanelTeknikalDetail),
        matching: find.byType(BarisTeknikal),
      );
      expect(baris, findsNWidgets(10));
      for (final l in [
        'Tutup vs MA20',
        'MA20 / MA50',
        'Stoch RSI %K / %D',
        'MACD / sinyal',
        'Histogram',
        'Bollinger %B',
        'ATR 14',
        'Volume vs rata-rata 20 hari',
        'Support terdekat (pivot)',
        'Resist terdekat (pivot)',
      ]) {
        expect(
          find.descendant(of: find.byType(PanelTeknikalDetail), matching: find.text(l)),
          findsOneWidget,
          reason: l,
        );
      }
    });

    testWidgets('Sinyal: tag di atas indikator, skor dari angka harian contoh',
        (tester) async {
      await _bukaDetail(tester);
      final tag = find.descendant(
        of: find.byType(PanelTeknikalDetail),
        matching: find.textContaining(
          RegExp(r'^[↗→↘] (NAIK|NETRAL|TURUN) [+−]?\d/\d$'),
        ),
      );
      expect(tag, findsOneWidget);
      expect(
        tester.getTopLeft(tag).dy,
        lessThan(tester.getTopLeft(find.text('Tutup vs MA20')).dy),
      );
      // LB8: keterangan Sinyal jadi tanggal penutupan; "belum di-backtest"
      // pindah ke tooltip.
      expect(find.textContaining('dari penutupan'), findsWidgets);
      expect(
        find.byTooltip('Aturan sinyal belum di-backtest.'),
        findsOneWidget,
      );
    });

    testWidgets('Berita: mode sample menampilkan berita contoh (tag JUDUL CONTOH)',
        (tester) async {
      await _bukaDetail(tester);
      await _bukaTab(tester, 'Analisa');
      expect(find.text('FASE BERIKUTNYA'), findsNothing);
      expect(find.text('JUDUL CONTOH'), findsOneWidget);
      expect(find.text('Lihat semua →'), findsOneWidget);
    });

    testWidgets('dibuka dengan IHSG terpilih: saham teratas watchlist dipilih',
        (tester) async {
      await _bukaDetail(tester, kode: '^JKSE');
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(LayarDetail)),
      );
      final teratas = (await wadah.read(daftarUniverseProvider.future)).first.kode;
      expect(wadah.read(sahamTerpilihProvider), teratas);
      expect(find.text('Detail hanya untuk saham'), findsNothing);
      expect(find.byType(BilahTabDetail), findsOneWidget);
    });

    testWidgets('saham yang sudah terpilih tidak diganti saat Detail dibuka',
        (tester) async {
      await _bukaDetail(tester, kode: 'BBCA');
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(LayarDetail)),
      );
      expect(wadah.read(sahamTerpilihProvider), 'BBCA');
    });

    testWidgets('IHSG tidak pernah bertahan di Detail: saham terakhir dipakai '
        '(DD41)', (tester) async {
      await _bukaDetail(tester);
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(LayarDetail)),
      );
      wadah.read(sahamTerpilihProvider.notifier).pilih('^JKSE');
      await tester.pumpAndSettle();
      expect(wadah.read(sahamTerpilihProvider), 'BBCA');
      expect(find.byType(BilahTabDetail), findsOneWidget);
    });
  });

  group('watchlist Detail (N4)', () {
    testWidgets('watchlist ada di Detail; IHSG tidak ada',
        (tester) async {
      await _bukaDetail(tester);
      expect(find.byType(PanelWatchlistDetail), findsOneWidget);
      expect(
        find.descendant(
            of: find.byType(PanelWatchlistDetail), matching: find.text('IHSG')),
        findsNothing,
      );
    });

    testWidgets('urutan abjad; chip Semua, Watchlist, Broker',
        (tester) async {
      await _bukaDetail(tester);
      expect(find.text('Semua 13'), findsOneWidget);
      expect(find.text('Watchlist 0'), findsOneWidget);
      expect(find.text('Broker 0/10'), findsOneWidget);
      final y = [
        for (final k in ['AALI', 'ADRO', 'BBCA', 'UNVR'])
          tester
              .getTopLeft(
                find
                    .descendant(
                      of: find.byType(PanelWatchlistDetail),
                      matching: find.text(k),
                    )
                    .first,
              )
              .dy,
      ];
      expect(y, [...y]..sort());
    });

    testWidgets('klik B memberi B; urutan tetap abjad (WL10); chip Broker 1',
        (tester) async {
      await _bukaDetail(tester);
      await tester.tap(_semantik('Beri penanda broker UNVR'));
      await tester.pumpAndSettle();
      expect(find.text('Broker 1/10'), findsOneWidget);
      final unvr = tester.getTopLeft(find.text('UNVR').first).dy;
      final aali = tester.getTopLeft(find.text('AALI').first).dy;
      expect(aali, lessThan(unvr));
    });

    testWidgets('B ke-11 ditolak dengan pesan batas 10', (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2400));
      for (final k in ['AALI', 'ADRO', 'ANTM', 'ASII', 'BBCA', 'BBRI', 'BMRI', 'CUAN', 'DOOH', 'GOTO']) {
        await tester.tap(_semantik('Beri penanda broker $k'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Broker 10/10'), findsOneWidget);
      await tester.tap(_semantik('Beri penanda broker MMIX'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Batas B 10 sudah tercapai'), findsOneWidget);
      expect(find.text('Broker 10/10'), findsOneWidget);
    });

    testWidgets('satu tombol panel saham; menutup melebarkan chart (DD66)',
        (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2600));
      expect(_kunci('dd-tombol-panel-saham'), findsOneWidget);
      expect(_ukuran(tester, _kunci('dd-panel-chart')).width, 766);
      await tester.tap(_kunci('dd-tombol-panel-saham'));
      await tester.pumpAndSettle();
      expect(find.byType(PanelWatchlistDetail), findsNothing);
      expect(_ukuran(tester, _kunci('dd-panel-chart')).width, 1052);
    });

    testWidgets('watchlist terbuka: ukuran candle tetap, hari terlihat berkurang',
        (tester) async {
      await _bukaDetail(tester);
      String terlihat() => tester
          .widget<Text>(find.byKey(const ValueKey('teks-hari-terlihat')))
          .data!;
      final buka = int.parse(terlihat().split(' ').first);
      await tester.tap(_kunci('dd-tombol-panel-saham'));
      await tester.pumpAndSettle();
      final tutup = int.parse(terlihat().split(' ').first);
      expect(tutup, 90);
      expect(buka, lessThan(tutup));
      expect(buka, closeTo(90 * 766 / 1052, 8));
    });

    testWidgets('kode tanpa data diterima dan langsung dipilih', (tester) async {
      await _bukaDetail(tester);
      await tester.tap(find.text('+ Tambah'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
            of: find.byType(PanelWatchlistDetail),
            matching: find.byType(TextField)),
        'zzzz',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(LayarDetail)),
      );
      expect(wadah.read(sahamTerpilihProvider), 'ZZZZ');
      expect(find.textContaining('belum ada datanya'), findsNothing);
      // 0 bar: semua tab dan panel tetap tampil tanpa galat.
      for (final t in TabDetail.values) {
        await _bukaTab(tester, t.label);
        expect(tester.takeException(), isNull, reason: t.label);
      }
      expect(find.text('TIDAK ADA DATA DI YAHOO'), findsWidgets);
    });
  });

  group('pemilih keadaan broker (debug, sample)', () {
    testWidgets('lima tombol keadaan tampil di mode sample', (tester) async {
      await _bukaDetail(tester);
      expect(find.byType(PemilihKeadaanBroker), findsOneWidget);
      for (final t in ['Lengkap', 'Sebagian', 'Basi', 'Kosong', 'Bukan WL']) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
    });

    testWidgets('memilih keadaan mengubah panel Broker summary', (tester) async {
      await _bukaDetail(tester);
      await _bukaBrokerSummary(tester);
      expect(find.textContaining('LENGKAP'), findsOneWidget);

      for (final (tombol, tag) in [
        ('Sebagian', 'SEBAGIAN'),
        ('Basi', 'BASI'),
        ('Kosong', 'BELUM ADA DATA'),
        ('Bukan WL', 'BUKAN WATCHLIST BROKER'),
      ]) {
        await tester.ensureVisible(find.text(tombol));
        await tester.pumpAndSettle();
        await tester.tap(find.text(tombol));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
              of: find.byType(PanelBrokerSummary), matching: find.textContaining(tag)),
          findsOneWidget,
          reason: '$tombol: ringkasan',
        );
      }
    });
  });

  group('ML riwayat prediksi (Detail)', () {
    testWidgets('riwayat cukup tanpa prediksi: tunggu proses 20.00 WIB',
        (tester) async {
      await _bukaDetail(tester, ml: const _TanpaPrediksi());
      await _bukaTab(tester, 'Analisa');
      expect(
        find.descendant(
          of: find.byType(PanelMlRiwayat),
          matching: find.textContaining(
            'Prediksi muncul setelah proses harian pukul 20.00 WIB',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('BBCA: tabel 6 baris dengan skor, base rate, dan Hasil 10H',
        (tester) async {
      await _bukaDetail(tester);
      await tester.tap(find.text('BBCA').first);
      await tester.pumpAndSettle();
      await _bukaTab(tester, 'Analisa');
      final panel = find.byType(PanelMlRiwayat);
      for (final h in ['Tanggal', 'Skor / base', 'Arah', 'Hasil 10H']) {
        expect(find.descendant(of: panel, matching: find.text(h)), findsOneWidget,
            reason: h);
      }
      expect(
        find.descendant(of: panel, matching: find.textContaining('vs base')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.textContaining('Rekam jejak live:')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.text('Bukan saran investasi.')),
        findsOneWidget,
      );
    });
  });
}

void _tabBawah() {
  group('bilah tab Detail (D1)', () {
    testWidgets('lima tab, bawaan Broker, petunjuk ikut berubah',
        (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      expect(_tabAktif(tester), TabDetail.broker);
      for (final t in TabDetail.values) {
        await _bukaTab(tester, t.label);
        expect(_tabAktif(tester), t);
        final petunjuk = tester.widget<Text>(
          find.byKey(const ValueKey('petunjuk-tab-detail')),
        );
        expect(petunjuk.data, t.petunjuk);
      }
    });

    testWidgets('berpindah tab tidak membangun ulang chart harga',
        (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      final sebelum = tester.widget(find.byType(PanelChart));
      await _bukaTab(tester, 'Analisa');
      await _bukaTab(tester, 'Fundamental');
      expect(identical(tester.widget(find.byType(PanelChart)), sebelum), isTrue);
    });

    testWidgets('mengganti saham mempertahankan tab', (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      await _bukaTab(tester, 'Analisa');
      ProviderScope.containerOf(tester.element(find.byType(LayarDetail)))
          .read(sahamTerpilihProvider.notifier)
          .pilih('CUAN');
      await tester.pumpAndSettle();
      expect(_tabAktif(tester), TabDetail.analisa);
      expect(find.text('Berita · CUAN'), findsOneWidget);
    });

    testWidgets('panah kiri dan kanan berpindah tab dan berputar',
        (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      await _bukaTab(tester, 'Broker');
      Future<void> tekan(LogicalKeyboardKey k) async {
        await tester.sendKeyEvent(k);
        await tester.pumpAndSettle();
      }

      await tekan(LogicalKeyboardKey.arrowRight);
      expect(_tabAktif(tester), TabDetail.analisa);
      await tekan(LogicalKeyboardKey.arrowRight);
      expect(_tabAktif(tester), TabDetail.fundamental);
      await tekan(LogicalKeyboardKey.arrowRight);
      expect(_tabAktif(tester), TabDetail.teknikalSaham);
      await tekan(LogicalKeyboardKey.arrowRight);
      expect(_tabAktif(tester), TabDetail.jenuhBawah);
      await tekan(LogicalKeyboardKey.arrowRight);
      expect(_tabAktif(tester), TabDetail.buySell); // LB10
      await tekan(LogicalKeyboardKey.arrowRight);
      expect(_tabAktif(tester), TabDetail.broker);
      await tekan(LogicalKeyboardKey.arrowLeft);
      expect(_tabAktif(tester), TabDetail.buySell); // LB10
      await tekan(LogicalKeyboardKey.arrowLeft);
      expect(_tabAktif(tester), TabDetail.jenuhBawah);
    });

    testWidgets('semantik: peran tab dan status terpilih', (tester) async {
      final pegangan = tester.ensureSemantics();
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      // Data gabungan: yang dibaca pembaca layar.
      SemanticsData simpul(String label) => tester
          .getSemantics(find.descendant(
            of: find.byType(BilahTabDetail),
            matching: find.text(label),
          ))
          .getSemanticsData();
      expect(simpul('Broker').role, SemanticsRole.tab);
      expect(simpul('Broker').label, 'Broker');
      expect(simpul('Broker').flagsCollection.isSelected, Tristate.isTrue);
      expect(simpul('Analisa').flagsCollection.isSelected, Tristate.isFalse);
      await _bukaTab(tester, 'Analisa');
      expect(simpul('Analisa').flagsCollection.isSelected, Tristate.isTrue);
      expect(tester.takeException(), isNull);
      pegangan.dispose();
    });
  });
}

void _n5() {
  group('N5: rentang bersama dan Big player vs ritel', () {
    testWidgets('rentang dibagi dua panel; 7D menulis "7D · -", bukan 0',
        (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      await _bukaBrokerSummary(tester);
      expect(find.text('7D · -'), findsNothing);
      final d7 = find.text('7D');
      expect(d7, findsNWidgets(2));
      await tester.tap(d7.first);
      await tester.pumpAndSettle();
      // Satu state: kedua panel menampilkan keterangan.
      expect(find.text('7D · -'), findsNWidgets(2));
      await tester.tap(find.text('Latest').first);
      await tester.pumpAndSettle();
      expect(find.text('7D · -'), findsNothing);
    });

    testWidgets('tabel BIG dan RITEL terisi; rentang tanpa data kosong; N6', (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      expect(_semantik('BIG: -'), findsNothing);
      expect(_semantik('RITEL: -'), findsNothing);
      expect(find.byKey(const ValueKey('baris-big')), findsOneWidget);
      expect(find.byKey(const ValueKey('baris-ritel')), findsOneWidget);
      // N6: panel net per hari dan bar top 5 sudah ada (mode contoh).
      expect(find.text('Menunggu definisi net (Q5)'), findsNothing);
      expect(find.text('Net semua broker'), findsOneWidget);
      expect(find.byKey(const ValueKey('total-top5')), findsOneWidget);
      await tester.tap(find.text('7D').first);
      await tester.pumpAndSettle();
      // Tanpa data: keadaan kosong saja, tanpa tabel dan tanpa angka 0.
      expect(find.byKey(const ValueKey('baris-big')), findsNothing);
      expect(find.byKey(const ValueKey('total-top5')), findsNothing);
      expect(find.text('Belum ada data broker'), findsOneWidget);
    });

    test('keteranganRentang', () {
      expect(keteranganRentang(RentangBroker.latest), isNull);
      expect(keteranganRentang(RentangBroker.m1), '1M · -');
      expect(
        keteranganRentang(
          RentangBroker.m1,
          cakupan: const CakupanHari(terisi: 11, total: 21),
        ),
        '1M · 11 dari 21 hari bursa terisi',
      );
    });
  });

  group('N5: baris teknikal baru', () {
    test('Stoch RSI: kata menyertai warna', () {
      expect(selStochRsi(85, 80).kata, 'jenuh beli');
      expect(selStochRsi(15, 20).kata, 'jenuh jual');
      expect(selStochRsi(50, 55).kata, 'netral');
      expect(selStochRsi(null, 50).kosong, isTrue);
      expect(selStochRsi(85.25, 80.5).teks, '85,3 / 80,5');
    });

    test('S/R terdekat: sisi kosong ditulis "-"', () {
      expect(selSrTerdekat('BBCA', null).kosong, isTrue);
      final sel = selSrTerdekat(
        'BBCA',
        const HasilSr(support: [LevelSr(9000, 2)], resist: []),
      );
      expect(sel.teks, '9.000 / -');
    });
  });
}
