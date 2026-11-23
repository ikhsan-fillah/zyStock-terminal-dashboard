import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/bar_cari_kode.dart';
import 'package:zystock/features/detail/broker/panel_net_per_hari.dart';
import 'package:zystock/features/swing/panel_swing_ringkas.dart';
import 'package:zystock/features/detail/broker/panel_broker_summary.dart';
import 'package:zystock/features/detail/layar_detail.dart';
import 'package:zystock/features/watchlist/data_universe.dart';
import 'package:zystock/features/detail/panel_ml_riwayat.dart';
import 'package:zystock/core/broker/cakupan_hari.dart';
import 'package:zystock/core/indikator/sr_fibo.dart';
import 'package:zystock/features/detail/broker/rentang_broker.dart';
import 'package:zystock/features/utama/teknikal/format_teknikal.dart';
import 'package:zystock/features/detail/panel_watchlist_detail.dart';
import 'package:zystock/features/detail/panel_teknikal_detail.dart';
import 'package:zystock/features/detail/pemilih_keadaan_broker.dart';
import 'package:zystock/features/shell/saham_terpilih.dart';
import 'package:zystock/features/utama/teknikal/panel_teknikal.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';

import '../shell/fake_harga.dart';

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

/// Membuka Detail. Bawaan memilih BBCA: IHSG indeks, bukan saham, jadi tidak
/// punya Detail (21 Nov 2026). [kode] = IHSG dipakai untuk menguji penjelasannya.
Future<void> _bukaDetail(
  WidgetTester tester, {
  Size ukuran = const Size(1440, 1500),
  String kode = 'BBCA',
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

Size _ukuran(WidgetTester tester, Finder f) => tester.getSize(f);

Finder _panel(String judulKapital) => find.ancestor(
      of: find.text(judulKapital),
      matching: find.byType(ZyPanel),
    );

void main() {
  _n5();
  group('halaman Detail', () {
    testWidgets('semua panel tampil untuk saham terpilih (IHSG awalnya)',
        (tester) async {
      await _bukaDetail(tester);
      expect(find.byType(LayarDetail), findsOneWidget);
      for (final j in [
        'CHART · BBCA',
        'TEKNIKAL · BBCA',
        'BROKER SUMMARY',
        'BERITA · BBCA',
        'ML · RIWAYAT PREDIKSI · BBCA',
        'BIG PLAYER VS RITEL',
        'BROKER · NET PER HARI',
      ]) {
        expect(find.text(j), findsOneWidget, reason: j);
      }
    });

    testWidgets('tata letak kanvas: baris 1 tinggi 900, kolom kanan 396 '
        '(teknikal setinggi isi), baris 2 tinggi 340, baris 3 tinggi 380, net per '
        'hari setinggi dua baris', (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      expect(_ukuran(tester, _panel('CHART · BBCA')).height, 900);
      final teknikal = _ukuran(tester, _panel('TEKNIKAL · BBCA'));
      expect(teknikal.width, 396);
      expect(teknikal.height, lessThan(300));
      final broker = _ukuran(tester, _panel('BROKER SUMMARY'));
      expect(broker.width, 396);
      expect(broker.height, 900 - teknikal.height - 6);
      // Net per hari berdiri di kolom kanan setinggi baris 2 + 6 + baris 3.
      expect(_ukuran(tester, _panel('BROKER · NET PER HARI')),
          const Size(420, 340 + 6 + 380));
      expect(_ukuran(tester, _panel('BIG PLAYER VS RITEL')).height, 340);
      expect(_ukuran(tester, _panel('ML · RIWAYAT PREDIKSI · BBCA')),
          const Size(420, 380));
      expect(_ukuran(tester, _panel('BERITA · BBCA')).height, 380);
      // Teknikal dan swing berdampingan dengan broker net per hari di baris 2.
      expect(find.byType(PanelSwingRingkas), findsOneWidget);
      expect(_ukuran(tester, find.byType(PanelSwingRingkas)).width, 480);
      // 1440 - 12 (padding) - 396 - 6 = 1026; watchlist terbuka (256 + 6)
      // mengambil sebagian: 764 untuk chart.
      expect(_ukuran(tester, _panel('CHART · BBCA')).width, 1026 - 256 - 6);
    });

    testWidgets('tidak overflow pada ukuran minimum 1280x700 (K9)', (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1280, 700));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('BBCA').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Bollinger tersedia di Detail, tidak di Orbit (Utama sementara)', (tester) async {
      await _bukaDetail(tester);
      expect(find.text('BB'), findsOneWidget);
      expect(find.textContaining('BB 20,2'), findsOneWidget);
      await tester.tap(find.text('Orbit'));
      await tester.pumpAndSettle();
      expect(find.text('BB'), findsNothing);
      expect(find.textContaining('BB 20,2'), findsNothing);
    });

    testWidgets('tombol BB menyalakan dan mematikan pita', (tester) async {
      await _bukaDetail(tester);
      expect(find.textContaining('BB 20,2'), findsOneWidget);
      await tester.tap(find.text('BB'));
      await tester.pumpAndSettle();
      expect(find.textContaining('BB 20,2'), findsNothing);
      await tester.tap(find.text('BB'));
      await tester.pumpAndSettle();
      expect(find.textContaining('BB 20,2'), findsOneWidget);
    });

    testWidgets('panel Teknikal punya baris sesuai revisi (Stoch RSI dan S/R pivot, tanpa RSI 14)', (tester) async {
      await _bukaDetail(tester);
      final baris = find.descendant(
        of: find.byType(PanelTeknikalDetail),
        matching: find.byType(BarisTeknikal),
      );
      expect(baris, findsNWidgets(10));
      for (final l in [
        'Sinyal (belum di-backtest)',
        'Tutup vs MA20',
        'MA20 / MA50',
        'Stoch RSI %K / %D',
        'MACD / sinyal',
        'Histogram',
        'Bollinger %B',
        'ATR 14',
        'Volume vs rata² 20h',
        'Support/Resist terdekat (pivot)',
      ]) {
        expect(
          find.descendant(of: find.byType(PanelTeknikalDetail), matching: find.text(l)),
          findsOneWidget,
          reason: l,
        );
      }
    });

    testWidgets('baris Sinyal: baris pertama, skor dari angka harian contoh',
        (tester) async {
      await _bukaDetail(tester);
      final panel = find.byType(PanelTeknikalDetail);
      final pertama = tester.widgetList<BarisTeknikal>(
        find.descendant(of: panel, matching: find.byType(BarisTeknikal)),
      ).first;
      expect(pertama.label, 'Sinyal (belum di-backtest)');
      expect(pertama.sel.teks, matches(RegExp(r'^[↗→↘] (NAIK|NETRAL|TURUN) [+−]?\d/\d$')));
    });

    testWidgets('Berita: mode sample menampilkan berita contoh (tag JUDUL CONTOH)',
        (tester) async {
      await _bukaDetail(tester);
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
      expect(find.byType(PanelMlRiwayat), findsOneWidget);
    });

    testWidgets('saham yang sudah terpilih tidak diganti saat Detail dibuka',
        (tester) async {
      await _bukaDetail(tester, kode: 'BBCA');
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(LayarDetail)),
      );
      expect(wadah.read(sahamTerpilihProvider), 'BBCA');
    });

    testWidgets('IHSG terpilih: penjelasan, bukan Detail (indeks hanya di Utama)',
        (tester) async {
      await _bukaDetail(tester);
      // Dipilih sesudah pilihan awal (mis. dari kolom Cari kode): tidak dibatalkan.
      ProviderScope.containerOf(tester.element(find.byType(LayarDetail)))
          .read(sahamTerpilihProvider.notifier)
          .pilih('^JKSE');
      await tester.pumpAndSettle();
      expect(find.text('Detail hanya untuk saham'), findsOneWidget);
      expect(find.text(pesanDetailHanyaSaham), findsOneWidget);
      expect(find.byType(PanelMlRiwayat), findsNothing);
      expect(find.byType(PanelNetPerHari), findsNothing);
      // Kolom "Cari kode" hanya ada di keadaan ini, supaya bisa keluar dari IHSG.
      expect(find.byType(BarCariKode), findsOneWidget);
    });
  });

  group('watchlist Detail (N4)', () {
    testWidgets('kolom Cari kode dan tab cepat lama dihapus; IHSG tidak ada',
        (tester) async {
      await _bukaDetail(tester);
      expect(find.byType(BarCariKode), findsNothing);
      expect(find.byType(PanelWatchlistDetail), findsOneWidget);
      expect(
        find.descendant(
            of: find.byType(PanelWatchlistDetail), matching: find.text('IHSG')),
        findsNothing,
      );
    });

    testWidgets('urutan: ber-B dulu, lalu abjad; chip Semua n dan B n',
        (tester) async {
      await _bukaDetail(tester);
      // Contoh: tidak ada B (kolom null) -> abjad murni.
      expect(find.text('Semua 13'), findsOneWidget);
      expect(find.text('B 0'), findsOneWidget);
      final y = [
        for (final k in ['AALI', 'ADRO', 'BBCA', 'UNVR'])
          tester.getTopLeft(find.text(k).first).dy,
      ];
      expect(y, [...y]..sort());
    });

    testWidgets('klik B memberi B dan saham naik ke atas; chip B 1',
        (tester) async {
      await _bukaDetail(tester);
      await tester.tap(_semantik('Beri penanda broker UNVR'));
      await tester.pumpAndSettle();
      expect(find.text('B 1'), findsOneWidget);
      expect(find.text('Broker 1/7'), findsOneWidget);
      final unvr = tester.getTopLeft(find.text('UNVR').first).dy;
      final aali = tester.getTopLeft(find.text('AALI').first).dy;
      expect(unvr, lessThan(aali));
    });

    testWidgets('B ke-8 ditolak dengan pesan batas 7', (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2400));
      for (final k in ['AALI', 'ADRO', 'ANTM', 'ASII', 'BBCA', 'BBRI', 'BMRI']) {
        await tester.tap(_semantik('Beri penanda broker $k'));
        await tester.pumpAndSettle();
      }
      expect(find.text('B 7'), findsOneWidget);
      await tester.tap(_semantik('Beri penanda broker CUAN'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Batas B 7 sudah tercapai'), findsOneWidget);
      expect(find.text('B 7'), findsOneWidget);
    });

    testWidgets('satu tombol "< Watchlist"; menutup melebarkan chart',
        (tester) async {
      await _bukaDetail(tester);
      expect(find.text('< Watchlist'), findsOneWidget);
      expect(find.text('> Watchlist'), findsNothing);
      expect(_ukuran(tester, _panel('CHART · BBCA')).width, 1026 - 256 - 6);
      await tester.tap(find.text('< Watchlist'));
      await tester.pumpAndSettle();
      expect(find.byType(PanelWatchlistDetail), findsNothing);
      expect(find.text('> Watchlist'), findsOneWidget);
      expect(_ukuran(tester, _panel('CHART · BBCA')).width, 1026);
    });

    testWidgets('watchlist terbuka: ukuran candle tetap, hari terlihat berkurang',
        (tester) async {
      await _bukaDetail(tester);
      String terlihat() => tester
          .widget<Text>(find.byKey(const ValueKey('teks-hari-terlihat')))
          .data!;
      final buka = int.parse(terlihat().split(' ').first);
      await tester.tap(find.text('< Watchlist'));
      await tester.pumpAndSettle();
      final tutup = int.parse(terlihat().split(' ').first);
      expect(tutup, 90);
      expect(buka, lessThan(tutup));
      expect(buka, closeTo(90 * 764 / 1026, 8));
    });

    testWidgets('tambah ditolak untuk kode tanpa data', (tester) async {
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
      expect(find.textContaining('ZZZZ belum ada datanya'), findsOneWidget);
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
      await tester.tap(find.text('BBCA').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('LENGKAP'), findsOneWidget);

      for (final (tombol, tag) in [
        ('Sebagian', 'SEBAGIAN'),
        ('Basi', 'BASI'),
        ('Kosong', 'BELUM ADA DATA'),
        ('Bukan WL', 'BUKAN WATCHLIST BROKER'),
      ]) {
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
    testWidgets('BBCA: tabel 6 baris dengan skor, base rate, dan Hasil 10H',
        (tester) async {
      await _bukaDetail(tester);
      await tester.tap(find.text('BBCA').first);
      await tester.pumpAndSettle();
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

void _n5() {
  group('N5: rentang bersama dan Big player vs ritel', () {
    testWidgets('rentang dibagi dua panel; 7D menulis "7D · -", bukan 0',
        (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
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

    testWidgets('kategori BIG dan RITEL tanpa data ditulis "-"; N6 ada', (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1440, 2000));
      expect(_semantik('BIG: -'), findsOneWidget);
      expect(_semantik('RITEL: -'), findsOneWidget);
      // N6: panel net per hari dan bar top 5 sudah ada (mode contoh).
      expect(find.text('Menunggu definisi net (Q5)'), findsNothing);
      expect(find.text('NET SEMUA BROKER (LOT)'), findsOneWidget);
      expect(find.byKey(const ValueKey('total-top5')), findsOneWidget);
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
