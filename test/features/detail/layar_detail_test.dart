import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/bar_cari_kode.dart';
import 'package:zystock/features/detail/broker/panel_broker_net10.dart';
import 'package:zystock/features/detail/broker/panel_broker_summary.dart';
import 'package:zystock/features/detail/layar_detail.dart';
import 'package:zystock/features/detail/panel_ml_riwayat.dart';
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

Future<void> _cari(WidgetTester tester, String kode) async {
  final kolom = find.descendant(
    of: find.byType(BarCariKode),
    matching: find.byType(TextField),
  );
  await tester.enterText(kolom, kode);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

Size _ukuran(WidgetTester tester, Finder f) => tester.getSize(f);

Finder _panel(String judulKapital) => find.ancestor(
      of: find.text(judulKapital),
      matching: find.byType(ZyPanel),
    );

void main() {
  group('halaman Detail', () {
    testWidgets('semua panel tampil untuk saham terpilih (IHSG awalnya)',
        (tester) async {
      await _bukaDetail(tester);
      expect(find.byType(LayarDetail), findsOneWidget);
      for (final j in [
        'CHART · BBCA',
        'TEKNIKAL · BBCA',
        'BROKER SUMMARY · STOCKBIT',
        'BERITA · BBCA',
        'ML · RIWAYAT PREDIKSI · BBCA',
        'BROKER · NET 10 HARI',
      ]) {
        expect(find.text(j), findsOneWidget, reason: j);
      }
    });

    testWidgets('tata letak kanvas: baris 1 tinggi 860, kolom kanan 396 '
        '(teknikal 268), baris 2 tinggi 330 dengan ML 420 dan net 10 hari 420',
        (tester) async {
      await _bukaDetail(tester);
      expect(_ukuran(tester, _panel('CHART · BBCA')).height, 860);
      final teknikal = _ukuran(tester, _panel('TEKNIKAL · BBCA'));
      expect(teknikal, const Size(396, 268));
      final broker = _ukuran(tester, _panel('BROKER SUMMARY · STOCKBIT'));
      expect(broker.width, 396);
      expect(broker.height, 860 - 268 - 6);
      expect(_ukuran(tester, _panel('BERITA · BBCA')).height, 330);
      expect(_ukuran(tester, _panel('ML · RIWAYAT PREDIKSI · BBCA')),
          const Size(420, 330));
      expect(_ukuran(tester, _panel('BROKER · NET 10 HARI')), const Size(420, 330));
      // 1440 - 12 (padding) - 396 - 6 = 1026 untuk chart.
      expect(_ukuran(tester, _panel('CHART · BBCA')).width, 1026);
    });

    testWidgets('tidak overflow pada ukuran minimum 1100x700', (tester) async {
      await _bukaDetail(tester, ukuran: const Size(1100, 700));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('BBCA').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Bollinger tersedia di Detail, tidak di Utama', (tester) async {
      await _bukaDetail(tester);
      expect(find.text('BB'), findsOneWidget);
      expect(find.textContaining('BB 20,2'), findsOneWidget);
      await tester.tap(find.text('Utama'));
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

    testWidgets('panel Teknikal punya 10 baris sesuai kanvas', (tester) async {
      await _bukaDetail(tester);
      final baris = find.descendant(
        of: find.byType(PanelTeknikalDetail),
        matching: find.byType(BarisTeknikal),
      );
      expect(baris, findsNWidgets(10));
      for (final l in [
        'Tutup vs MA20',
        'MA20 / MA50',
        'RSI 14',
        'MACD / sinyal',
        'Histogram',
        'Bollinger %B',
        'ATR 14',
        'Volume vs rata² 20h',
        'Support 20h',
        'Resist 20h',
      ]) {
        expect(
          find.descendant(of: find.byType(PanelTeknikalDetail), matching: find.text(l)),
          findsOneWidget,
          reason: l,
        );
      }
    });

    testWidgets('Berita: mode sample menampilkan berita contoh (tag JUDUL CONTOH)',
        (tester) async {
      await _bukaDetail(tester);
      expect(find.text('FASE BERIKUTNYA'), findsNothing);
      expect(find.text('JUDUL CONTOH'), findsOneWidget);
      expect(find.text('Lihat semua →'), findsOneWidget);
    });

    testWidgets('IHSG terpilih: penjelasan, bukan Detail (indeks hanya di Utama)',
        (tester) async {
      await _bukaDetail(tester, kode: '^JKSE');
      expect(find.text('Detail hanya untuk saham'), findsOneWidget);
      expect(find.text(pesanDetailHanyaSaham), findsOneWidget);
      expect(find.byType(PanelMlRiwayat), findsNothing);
      expect(find.byType(PanelBrokerNet10), findsNothing);
      // Kolom "Cari kode" tetap ada supaya bisa langsung memilih saham.
      expect(find.byType(BarCariKode), findsOneWidget);
    });
  });

  group('Cari kode', () {
    testWidgets('kolom "Cari kode", tombol "Buka", dan tab cepat watchlist tanpa IHSG',
        (tester) async {
      await _bukaDetail(tester);
      expect(find.text('Cari kode'), findsOneWidget);
      expect(find.text('Buka'), findsOneWidget);
      for (final k in ['BBCA', 'CUAN', 'DOOH', 'MMIX']) {
        expect(
          find.descendant(of: find.byType(BarCariKode), matching: find.text(k)),
          findsOneWidget,
          reason: k,
        );
      }
      expect(
        find.descendant(of: find.byType(BarCariKode), matching: find.text('IHSG')),
        findsNothing,
      );
    });

    testWidgets('kode bukan 4 huruf ditolak: "Kode IDX harus 4 huruf."',
        (tester) async {
      await _bukaDetail(tester);
      await _cari(tester, 'abc');
      expect(find.textContaining('Kode IDX harus 4 huruf.'), findsOneWidget);
      expect(find.text('CHART · BBCA'), findsOneWidget);
    });

    testWidgets('kode valid tanpa data harga: pesanTidakAdaData', (tester) async {
      await _bukaDetail(tester);
      await _cari(tester, 'zzzz');
      expect(
        find.textContaining('ZZZZ belum ada datanya di zyStock (harus ada dari Yahoo).'),
        findsOneWidget,
      );
      expect(find.text('CHART · BBCA'), findsOneWidget);
    });

    testWidgets('saham bukan watchlist yang punya data bisa dibuka (PUTUSAN)',
        (tester) async {
      await _bukaDetail(tester);
      await _cari(tester, 'bbri');
      expect(find.text('CHART · BBRI'), findsOneWidget);
      expect(find.text('TEKNIKAL · BBRI'), findsOneWidget);
      // Bukan watchlist broker: tampilan sama, kolom "-", keterangan.
      expect(find.textContaining('tidak ada di watchlist broker'), findsOneWidget);
    });

    testWidgets('tombol Buka bekerja dan kolom dikosongkan setelah berhasil',
        (tester) async {
      await _bukaDetail(tester);
      await tester.enterText(
        find.descendant(of: find.byType(BarCariKode), matching: find.byType(TextField)),
        'TLKM',
      );
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      expect(find.text('CHART · TLKM'), findsOneWidget);
      final kolom = tester.widget<TextField>(find.descendant(
          of: find.byType(BarCariKode), matching: find.byType(TextField)));
      expect(kolom.controller?.text, isEmpty);
    });

    testWidgets('"IHSG" ditolak di Detail dan saham terpilih tidak berubah',
        (tester) async {
      await _bukaDetail(tester);
      await _cari(tester, 'ihsg');
      expect(find.textContaining(pesanDetailHanyaSaham), findsOneWidget);
      expect(find.text('CHART · BBCA'), findsOneWidget);
    });

    testWidgets('tab cepat mengganti saham', (tester) async {
      await _bukaDetail(tester);
      await tester.tap(find.descendant(
          of: find.byType(BarCariKode), matching: find.text('CUAN')));
      await tester.pumpAndSettle();
      expect(find.text('CHART · CUAN'), findsOneWidget);
      expect(find.text('BROKER SUMMARY · STOCKBIT'), findsOneWidget);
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

    testWidgets('memilih keadaan mengubah kedua panel broker', (tester) async {
      await _bukaDetail(tester);
      await tester.tap(find.text('BBCA').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('LENGKAP'), findsNWidgets(2));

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
        expect(
          find.descendant(
              of: find.byType(PanelBrokerNet10), matching: find.textContaining(tag)),
          findsOneWidget,
          reason: '$tombol: net 10 hari',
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
