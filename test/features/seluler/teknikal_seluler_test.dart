import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/seluler/detail_saham.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/seluler/data_teknikal_hp.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/panel_broker_summary_hp.dart';
import 'package:zystock/features/seluler/panel_ml_hp.dart';
import 'package:zystock/features/seluler/panel_teknikal_ringkas_hp.dart';
import 'package:zystock/features/seluler/panel_teknikal_saham_hp.dart';
import 'package:zystock/features/seluler/teks_teknikal_hp.dart';
import 'package:zystock/features/teknikal_saham/data_teknikal_saham.dart';
import 'package:zystock/features/teknikal_saham/domain/hitung_teknikal_saham.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';
import 'package:zystock/features/teknikal_saham/teks/teks_teknikal.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';

const _uptrend = KondisiTerdeteksi(
  jenis: JenisKondisi.uptrend,
  arah: ArahKondisi.naik,
  keyakinan: KeyakinanPola.tinggi,
  syarat: [
    Syarat(KunciSyarat.puncakNaik, terpenuhi: true, inti: true),
    Syarat(KunciSyarat.lembahNaik, terpenuhi: true, inti: true),
  ],
);

/// Campuran: 1 naik, 1 turun, 1 netral, 2 data kurang (satu galat), 4 tidak ada.
HasilTeknikalSaham _campuran({
  FreshnessStatus status = FreshnessStatus.sebagian,
}) {
  Cocok cocok(KategoriTeknikal k, JenisKondisi j, ArahKondisi a) => Cocok(
    k,
    kondisi: [KondisiTerdeteksi(jenis: j, arah: a)],
    arahKategori: a,
  );
  final isi = <HasilKategori>[
    Cocok(
      KategoriTeknikal.bentukHarga,
      kondisi: const [_uptrend],
      arahKategori: ArahKondisi.naik,
    ),
    cocok(
      KategoriTeknikal.macd,
      JenisKondisi.macdDiBawahSinyal,
      ArahKondisi.turun,
    ),
    cocok(
      KategoriTeknikal.bollinger,
      JenisKondisi.bbDekatTengah,
      ArahKondisi.netral,
    ),
    const DataKurang(KategoriTeknikal.ma, butuh: 50, punya: 30),
    const Galat(KategoriTeknikal.fibo, pesan: 'x'),
  ];
  return HasilTeknikalSaham(
    kode: 'BBCA',
    tanggalBarTerakhir: DateTime.utc(2026, 11, 17),
    status: status,
    hasil: {
      for (final k in KategoriTeknikal.values) k: TidakAda(k),
      for (final h in isi) h.kategori: h,
    },
    bar: const [],
  );
}

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  String kode = 'BBCA',
  Size ukuran = const Size(412, 915),
  double skala = 1,
  HasilTeknikalSaham? hasil,
  List<Override> overrides = const [],
}) async {
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: [
      if (hasil != null)
        hasilTeknikalHpProvider('BBCA').overrideWith((ref) async => hasil),
      ...overrides,
    ],
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  final wadah = ProviderScope.containerOf(
    tester.element(find.byType(LayarDetailSeluler)),
  );
  wadah.read(sahamTerpilihProvider.notifier).pilih(kode);
  await tester.pumpAndSettle();
  return wadah;
}

Future<void> _tampilkan(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    250,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 250,
  );
  await Scrollable.ensureVisible(tester.element(f), alignment: 0.1);
  await tester.pumpAndSettle();
}

/// Membuka Teknikal saham lewat tombol kartu ringkas.
Future<void> _lihat(WidgetTester tester) async {
  final tombol = find.text('Lihat 9 kategori di Teknikal saham');
  await _tampilkan(tester, tombol);
  await tester.tap(tombol);
  await tester.pumpAndSettle();
}

List<String> _semuaTeks(WidgetTester tester, Type akar) => [
  for (final t in tester.widgetList<Text>(
    find.descendant(of: find.byType(akar), matching: find.byType(Text)),
  ))
    t.data ?? '',
];

void main() {
  test('urutan aktif: naik, turun, netral; lencana keyakinan', () {
    final h = _campuran();
    expect(
      [for (final c in aktifUrutArah(h)) c.arahKategori],
      [ArahKondisi.naik, ArahKondisi.turun, ArahKondisi.netral],
    );
    expect(
      teksKondisiAktif(aktifUrutArah(h).first),
      'Uptrend, keyakinan tinggi',
    );
    expect(lencanaKeyakinan(_uptrend), 'Keyakinan tinggi · 2/2');
  });

  testWidgets('ringkas: lima hitungan dan hanya kondisi yang cocok', (
    tester,
  ) async {
    await _buka(tester, hasil: _campuran());
    await _tampilkan(tester, find.byType(TeknikalRingkasHp));
    for (final t in [
      'Naik 1',
      'Turun 1',
      'Netral 1',
      'Data kurang 2',
      'Tidak ada 4',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Uptrend, keyakinan tinggi'), findsOneWidget);
    expect(find.text('MACD di bawah sinyal'), findsOneWidget);
    // Kategori tanpa kondisi tidak muncul di daftar.
    for (final k in [KategoriTeknikal.stochRsi, KategoriTeknikal.ma]) {
      expect(
        find.descendant(
          of: find.byType(DaftarKondisiHp),
          matching: find.text(judulKategori(k)),
        ),
        findsNothing,
      );
    }
    expect(find.bySemanticsLabel(RegExp('^naik')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('^turun')), findsWidgets);
  });

  testWidgets('pilih Teknikal saham: ubin, kartu, penjelasan, tanpa broker', (
    tester,
  ) async {
    await _buka(tester, hasil: _campuran());
    expect(find.byType(TeknikalSahamHp), findsNothing);
    await _lihat(tester);
    expect(find.byType(TeknikalSahamHp), findsOneWidget);
    expect(find.byType(BrokerSummaryHp), findsNothing);

    await _tampilkan(tester, find.text('Tidak ada tanda yang cocok'));
    expect(find.text(penjelasanHitunganHp), findsOneWidget);
    expect(find.text('Bentuk harga · arah naik'), findsOneWidget);
    expect(find.text('MACD 12·26·9 · arah turun'), findsOneWidget);
    expect(find.text('Keyakinan tinggi · 2/2'), findsOneWidget);
    expect(find.text('Data kurang: 30 dari 50 bar.'), findsOneWidget);
    expect(
      find.text(kalimatTidakAda(KategoriTeknikal.stochRsi)),
      findsOneWidget,
    );
    expect(find.text('Gagal dihitung'), findsOneWidget);

    // Penjelasan tertutup dulu.
    final kaki = find.text(catatanKaki(KategoriTeknikal.bentukHarga));
    expect(kaki, findsNothing);
    final buka = find.bySemanticsLabel('Penjelasan Bentuk harga');
    await _tampilkan(tester, buka);
    await tester.tap(buka);
    await tester.pumpAndSettle();
    expect(kaki, findsOneWidget);
    expect(find.textContaining('Terpenuhi: '), findsNWidgets(2));

    await _tampilkan(tester, find.byType(SinyalMlHp));
  });

  testWidgets('tanpa kata beli atau jual, tanpa bagus atau buruk', (
    tester,
  ) async {
    await _buka(tester);
    await _lihat(tester);
    final teks = [
      ..._semuaTeks(tester, TeknikalSahamHp),
      ..._semuaTeks(tester, TeknikalRingkasHp),
    ].join('\n').toLowerCase();
    for (final kata in ['beli', 'jual', 'bagus', 'buruk', 'target']) {
      expect(RegExp('\\b$kata\\b').hasMatch(teks), isFalse, reason: kata);
    }
    expect(teks, isNot(contains('▲')));
    expect(teks, isNot(contains('▼')));
  });

  testWidgets('hasil HP sama dengan penyedia desktop untuk dua saham', (
    tester,
  ) async {
    final wadah = await _buka(tester);
    for (final kode in ['BBCA', 'BBRI']) {
      wadah.read(sahamTerpilihProvider.notifier).pilih(kode);
      await tester.pumpAndSettle();
      final hp = await wadah.read(hasilTeknikalHpProvider(kode).future);
      final desktop = await wadah.read(hasilTeknikalSahamProvider(kode).future);
      await tester.pumpAndSettle();
      expect(hp.ringkasan, desktop.ringkasan, reason: kode);
      expect(hp.tanggalBarTerakhir, desktop.tanggalBarTerakhir);
      expect(hp.status, desktop.status);
      expect(
        kumpulkanTeks(hp),
        kumpulkanTeks(desktop),
        reason: '$kode: angka di kartu',
      );
    }
  });

  test('250 bar (HP) dan 1.300 bar (desktop) memberi teks yang sama', () {
    final hariBursa = DateTime.utc(2026, 11, 17);
    for (final benih in [1, 7, 23, 91, 404, 1234]) {
      final acak = Random(benih);
      var harga = 4000.0;
      final bar = <PriceBar>[];
      for (var i = 0; i < 1300; i++) {
        final buka = harga;
        harga = max(500, harga * (1 + (acak.nextDouble() - 0.49) * 0.05));
        bar.add(
          PriceBar(
            ticker: 'BBCA',
            tradeDate: hariBursa.subtract(Duration(days: 1299 - i)),
            open: buka.roundToDouble(),
            high: (max(buka, harga) * (1 + acak.nextDouble() * 0.02))
                .roundToDouble(),
            low: (min(buka, harga) * (1 - acak.nextDouble() * 0.02))
                .roundToDouble(),
            close: harga.roundToDouble(),
            volume: 100000 + acak.nextInt(900000),
          ),
        );
      }
      final penuh = hitungTeknikalSaham('BBCA', bar, hariBursa);
      final pendek = hitungTeknikalSaham(
        'BBCA',
        bar.sublist(bar.length - barAwalDetail),
        hariBursa,
      );
      expect(pendek.ringkasan, penuh.ringkasan, reason: 'benih $benih');
      expect(
        kumpulkanTeks(pendek),
        kumpulkanTeks(penuh),
        reason: 'benih $benih',
      );
    }
  });

  testWidgets('lima status', (tester) async {
    for (final status in [
      FreshnessStatus.segar,
      FreshnessStatus.sebagian,
      FreshnessStatus.basi,
      FreshnessStatus.kosong,
    ]) {
      await _buka(tester, hasil: _campuran(status: status));
      await _lihat(tester);
      expect(
        find.descendant(
          of: find.byType(TeknikalSahamHp),
          matching: find.byWidgetPredicate(
            (w) => w is TagStatus && w.status == status,
          ),
        ),
        findsOneWidget,
        reason: '$status',
      );
      expect(
        find.textContaining('Dihitung dari bar 17 Nov'),
        status == FreshnessStatus.basi ? findsNWidgets(9) : findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }

    final wadah = await _buka(
      tester,
      overrides: [teknikalSahamDimatikanProvider.overrideWithValue(true)],
    );
    wadah.read(bagianDetailProvider.notifier).pilih(BagianDetail.teknikal);
    await tester.pumpAndSettle();
    await _tampilkan(tester, find.text('Teknikal saham dimatikan'));
    expect(find.text('Lihat 9 kategori di Teknikal saham'), findsNothing);
  });

  testWidgets('IHSG tidak punya teknikal per saham', (tester) async {
    await _buka(tester, kode: '^JKSE');
    expect(find.byType(TeknikalRingkasHp), findsNothing);
    expect(find.byType(TeknikalSahamHp), findsNothing);
  });

  testWidgets('teks sampai 2,0 tanpa potongan, semua kartu dibuka', (
    tester,
  ) async {
    for (final ukuran in const [Size(360, 800), Size(412, 915)]) {
      for (final skala in const [1.0, 1.3, 2.0]) {
        for (final hasil in [null, _campuran()]) {
          final wadah = await _buka(
            tester,
            ukuran: ukuran,
            skala: skala,
            hasil: hasil,
          );
          wadah
              .read(bagianDetailProvider.notifier)
              .pilih(BagianDetail.teknikal);
          await tester.pumpAndSettle();
          await _tampilkan(tester, find.byType(TeknikalSahamHp));
          for (final e
              in tester
                  .widgetList<TextButton>(
                    find.descendant(
                      of: find.byType(TeknikalSahamHp),
                      matching: find.byType(TextButton),
                    ),
                  )
                  .toList()) {
            e.onPressed!();
          }
          await tester.pumpAndSettle();
          await _tampilkan(tester, find.byType(SinyalMlHp));
          expect(
            tester.takeException(),
            isNull,
            reason: '$ukuran x$skala ${hasil == null ? 'contoh' : 'campuran'}',
          );
          await tester.pumpWidget(const SizedBox());
        }
      }
    }
  });
}
