/// Tampilan analisa saham naik tinggi di halaman Analisa swing (17 Des 2026).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/swing/analisa_b/analisa_naik_notifier.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_naik.dart';
import 'package:zystock/features/swing/analisa_b/tampilan_analisa_naik.dart';
import 'package:zystock/features/swing/layar_swing.dart';
import 'package:zystock/features/swing/panel_hasil_analisa.dart';

import 'fake_analisa_b.dart';

const _sample = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  modeMentah: 'sample',
);

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

const _bigAkum = [
  AlasanPerhatian(JenisAlasan.big, 'BIG ▲', arah: ArahKategori.akumulasi),
];

BarisPemindai _b(String kode, {int skor = 5, bool memenuhi = true}) =>
    BarisPemindai(
      kode: kode,
      tanggal: tanggalAcuanUji,
      tutup: 5700,
      sinyal: memenuhi
          ? SinyalSaham(label: LabelSinyal.naik, skor: skor, maks: 6)
          : const SinyalSaham(label: LabelSinyal.netral, skor: 0, maks: 6),
      alasanServer: memenuhi ? _bigAkum : const [],
    );

Future<(ProviderContainer, PerlengkapanUji)> _pasang(
  WidgetTester tester,
  List<BarisPemindai> baris, {
  Size ukuran = const Size(1440, 900),
  String kode = 'BBCA',
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final p = PerlengkapanUji(
    penjalan: PenjalanClaudeContoh.urut([
      for (var i = 0; i < 5; i++) hasilSukses(),
    ]),
  );
  final k = p.kontainer([
    appConfigProvider.overrideWithValue(_sample),
    watchlistRepositoryProvider.overrideWithValue(WatchlistRepositoryContoh()),
    sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
    barisPemindaiProvider.overrideWith((ref) async => baris),
  ]);
  addTearDown(k.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: k,
      child: const MaterialApp(home: Scaffold(body: LayarSwing())),
    ),
  );
  await tester.pumpAndSettle();
  return (k, p);
}

final _tombol = find.text('Analisa naik tinggi');

Future<void> _tekan(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

List<BarisPemindai> _tujuh() => [
  _b('AAAA', skor: 6),
  _b('BBBB'),
  _b('CCCC', skor: 4),
  _b('DDDD', skor: 3),
  _b('EEEE', skor: 2),
  _b('FFFF', skor: 1),
  _b('GGGG', skor: 1),
];

void main() {
  for (final ukuran in const [Size(1440, 900), Size(1080, 700)]) {
    group('lebar ${ukuran.width.toInt()}', () {
      testWidgets('kartu tetap: tombol ada walau IHSG terpilih, header tanpa '
          'Salin permintaan', (tester) async {
        await _pasang(tester, _tujuh(), ukuran: ukuran, kode: '^JKSE');
        expect(find.text('Analisa swing hanya untuk saham'), findsOneWidget);
        expect(
          find.descendant(of: find.byType(KartuAnalisaNaik), matching: _tombol),
          findsOneWidget,
        );
        final panel = find.byType(PanelAnalisa);
        expect(
          find.descendant(of: panel, matching: find.text('Salin permintaan')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('tombol hanya menampilkan 5 kandidat, belum menganalisa', (
        tester,
      ) async {
        final (k, p) = await _pasang(tester, _tujuh(), ukuran: ukuran);
        await _tekan(tester, _tombol);

        expect(
          find.text('Analisa naik tinggi · Pilih yang dianalisa'),
          findsOneWidget,
        );
        for (final kode in ['AAAA', 'BBBB', 'CCCC', 'DDDD', 'EEEE']) {
          expect(find.text(kode), findsOneWidget);
        }
        expect(find.text('FFFF'), findsNothing);
        expect(find.text('☐'), findsNWidgets(5));
        expect(find.text('☑'), findsNothing);
        // Tidak ada tag status karena belum ada yang dianalisa.
        expect(find.textContaining('ANTRE'), findsNothing);
        expect(find.text('Analisa yang dipilih'), findsOneWidget);
        expect(p.penjalan.permintaanDiterima, isEmpty);
        expect(k.read(analisaNaikProvider), isA<NaikPilih>());

        // Tombol analisa mati tanpa centang: mengetuk tidak menjalankan apa pun.
        await _tekan(tester, find.text('Analisa yang dipilih'));
        expect(p.penjalan.permintaanDiterima, isEmpty);
        expect(tester.takeException(), isNull);
      });

      testWidgets('tutup tanpa menganalisa: tidak ada yang dijalankan', (
        tester,
      ) async {
        final (k, p) = await _pasang(tester, _tujuh(), ukuran: ukuran);
        await _tekan(tester, _tombol);
        await _tekan(tester, find.text('BBBB'));
        await _tekan(tester, find.text('Tutup tanpa menganalisa'));

        expect(k.read(analisaNaikProvider), isA<NaikSiap>());
        expect(p.penjalan.permintaanDiterima, isEmpty);
        expect(p.toko.disimpan, isEmpty);
      });

      testWidgets('alur penuh: pilih 2 untuk dianalisa, pilih 1, simpan 1', (
        tester,
      ) async {
        final (k, p) = await _pasang(tester, _tujuh(), ukuran: ukuran);
        await _tekan(tester, _tombol);
        await _tekan(tester, find.text('BBBB'));
        await _tekan(tester, find.text('DDDD'));
        expect(find.text('☑'), findsNWidgets(2));
        await _tekan(tester, find.text('Analisa 2 terpilih'));

        expect(
          find.text('Analisa naik tinggi · Pilih yang disimpan'),
          findsOneWidget,
        );
        expect(p.penjalan.permintaanDiterima, hasLength(2));
        expect(find.textContaining('LOLOS'), findsNWidgets(2));
        expect(find.textContaining('Zona 5.650'), findsNWidgets(2));
        expect(p.toko.disimpan, isEmpty);
        // Tombol simpan mati tanpa centang; tutup = 0 dipilih.
        expect(find.text('Simpan yang dipilih'), findsOneWidget);
        expect(find.text('Tutup tanpa menyimpan (0)'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _tekan(tester, find.text('BBBB'));
        expect(find.text('Simpan 1 terpilih'), findsOneWidget);
        expect(find.text('☑'), findsOneWidget);

        await _tekan(tester, find.text('Simpan 1 terpilih'));
        expect(find.text('Analisa naik tinggi · Selesai'), findsOneWidget);
        expect(
          find.text('Tersimpan dan terbaca ulang dari database.'),
          findsOneWidget,
        );
        expect([for (final a in p.toko.disimpan) a.ticker], ['BBBB']);

        await _tekan(tester, find.text('Selesai'));
        expect(k.read(analisaNaikProvider), isA<NaikSiap>());
        expect(find.textContaining('Analisa naik tinggi ·'), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('tutup tanpa menyimpan (0): tidak ada yang tersimpan', (
        tester,
      ) async {
        final (k, p) = await _pasang(tester, _tujuh(), ukuran: ukuran);
        await _tekan(tester, _tombol);
        await _tekan(tester, find.text('AAAA'));
        await _tekan(tester, find.text('Analisa 1 terpilih'));
        await _tekan(tester, find.text('Tutup tanpa menyimpan (0)'));

        expect(k.read(analisaNaikProvider), isA<NaikSiap>());
        expect(p.toko.disimpan, isEmpty);
      });

      testWidgets('tidak ada kandidat: tertulis jelas dengan alasannya', (
        tester,
      ) async {
        final (_, p) = await _pasang(tester, [
          _b('AAAA', memenuhi: false),
        ], ukuran: ukuran);
        await _tekan(tester, _tombol);

        expect(
          find.text('Analisa naik tinggi · Tidak ada kandidat'),
          findsOneWidget,
        );
        expect(
          find.textContaining('0 saham Big akum. atau bersinyal NAIK'),
          findsOne,
        );
        expect(p.penjalan.permintaanDiterima, isEmpty);
        await _tekan(tester, find.text('Tutup'));
        expect(find.textContaining('Tidak ada kandidat'), findsNothing);
      });
    });
  }
}
