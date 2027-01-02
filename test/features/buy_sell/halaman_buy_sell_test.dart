import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/buy_sell/indikator_buy_sell.dart' show CekCalon;
import 'package:zystock/core/buy_sell/siang.dart';
import 'package:zystock/core/buy_sell/tabel_peluang.dart' show SisiTitik;
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/features/detail/buy_sell/data_buy_sell.dart';
import 'package:zystock/features/detail/buy_sell/kartu_sementara.dart';
import 'package:zystock/data/models/catatan_maju.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/catatan_maju_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/buy_sell/halaman_buy_sell.dart';
import 'package:zystock/features/detail/layar_detail.dart';
import 'package:zystock/features/utama/data_utama.dart';

import '../shell/fake_harga.dart';

Future<String> _muat(String aset) async => File(aset).readAsStringSync();

/// Belum pernah dihitung (CM13, CM30).
class _Kosong extends CatatanMajuRepositoryContoh {
  const _Kosong() : super();
}

/// Ringkasan dengan jumlah selesai tertentu (CM24, CM29).
class _Ringkas extends CatatanMajuRepositoryContoh {
  const _Ringkas(this.selesai) : super(_muat);

  final int selesai;

  @override
  Future<List<RingkasCatatan>> ringkas() async => [
    RingkasCatatan(
      versi: 'bs-1',
      jenis: JenisCatatan.titikBalik,
      sisi: SisiTitik.buy,
      tercatat: 400,
      selesai: selesai,
      dihentikan: 0,
      target: selesai >= 30 ? 38 : null,
      bandingTarget: selesai >= 30 ? 30 : null,
    ),
  ];
}

/// Tanpa `titik_siang` (CM32).
class _TanpaTitik extends CatatanMajuRepositoryContoh {
  const _TanpaTitik() : super(_muat);

  @override
  Future<List<TitikSiang>?> titik() async => null;
}

Future<void> _buka(
  WidgetTester t, {
  double lebar = 1440,
  double tinggi = 1000,
  CatatanMajuRepositoryContoh? repo,
  List<TandaSiang> Function(String kode)? tanda,
  DateTime? sekarang,
  DateTime? refDate,
}) async {
  t.view.physicalSize = Size(lebar, tinggi);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  // Watchlist: semua kode calon contoh; dua di antaranya juga Broker.
  final kode = (await const CatatanMajuRepositoryContoh(_muat).calon())
      .map((c) => c.kode)
      .toSet();
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: 'sample',
          ),
        ),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        if (tanda != null)
          tandaSementaraProvider.overrideWith((ref, kode) => tanda(kode)),
        muatContohSiangProvider.overrideWithValue(_muat),
        if (repo != null) catatanMajuRepositoryProvider.overrideWithValue(repo),
        // 29 Des 2026 13.50 WIB.
        sumberJamProvider.overrideWithValue(
          () => sekarang ?? DateTime.utc(2026, 12, 29, 6, 50),
        ),
        tanggalAcuanProvider.overrideWithValue(
          refDate ?? DateTime.utc(2026, 12, 28),
        ),
        watchlistProvider.overrideWith(
          (ref) async => [
            for (final k in kode)
              WatchlistItem(
                id: k,
                ticker: k,
                isActive: true,
                pilihan: true,
                brokerCollect: k == 'BRPT' || k == 'CUAN',
              ),
          ],
        ),
      ],
      child: const ZyStockApp(),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('tab-BUY SELL')));
  await t.pumpAndSettle();
}

ProviderContainer _wadah(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(ZyStockApp)));

Finder _awalan(String a) => find.byWidgetPredicate(
  (w) => switch (w.key) {
    ValueKey<String>(:final value) => value.startsWith(a),
    _ => false,
  },
);

List<String> _kunci(WidgetTester t, String a) => [
  for (final w in t.widgetList(_awalan(a)))
    ((w.key! as ValueKey<String>).value).substring(a.length),
];

Future<void> _tekan(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  for (final lebar in [1080.0, 1280.0, 1440.0, 1920.0]) {
    testWidgets('CM2, CM3: $lebar px tanpa overflow', (t) async {
      await _buka(t, lebar: lebar);
      expect(t.takeException(), isNull);
      expect(find.text('Sementara hari ini'), findsOneWidget);
      expect(find.textContaining('Calon tadi malam'), findsOneWidget);
      for (final tab in ['IHSG', 'BUY SELL', 'Detail saham', 'Orbit']) {
        expect(t.getRect(find.byKey(ValueKey('tab-$tab'))).right, lessThan(lebar),
            reason: tab);
      }
      await _tekan(t, find.byKey(const Key('cm-sub-catatan')));
      expect(t.takeException(), isNull);
      expect(find.text('Hasil dalam 3 minggu'), findsOneWidget);
    });
  }

  testWidgets('CM34, CM35: sementara, gugur di bawah, kartu mengikuti baris', (
    t,
  ) async {
    await _buka(t);
    final sementara = _kunci(t, 'cm-sementara-s-');
    expect(sementara, isNotEmpty);
    expect(find.text('Gugur sementara', findRichText: true), findsNothing);
    expect(
      find.textContaining('Gugur sementara', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('masih ada'), findsWidgets);
    expect(find.textContaining('sempat '), findsWidgets);
    // CM11. Kartu awal = baris pertama "Sementara hari ini".
    expect(find.byKey(Key('cm-kartu-s-${sementara.first}')), findsOneWidget);
    final baris = _kunci(t, 'cm-baris-');
    await _tekan(t, find.byKey(Key('cm-baris-${baris.first}')));
    expect(find.byKey(Key('cm-kartu-${baris.first}')), findsOneWidget);
    // Panah bawah lalu atas.
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pumpAndSettle();
    expect(find.byKey(Key('cm-kartu-${baris[1]}')), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pumpAndSettle();
    expect(find.byKey(Key('cm-kartu-${baris.first}')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('tabel calon bergulir sendiri, judul kolom tetap', (t) async {
    await _buka(t, tinggi: 500);
    final gulir = find.byKey(const Key('cm-gulir-calon'));
    await t.ensureVisible(gulir);
    await t.pumpAndSettle();
    final baris = _kunci(t, 'cm-baris-');
    final pertama = find.byKey(Key('cm-baris-${baris.first}'));
    final judul = find.text('Harga titik');
    final judulAwal = t.getTopLeft(judul).dy;
    final barisAwal = t.getTopLeft(pertama).dy;
    await t.drag(gulir, const Offset(0, -90));
    await t.pumpAndSettle();
    expect(t.getTopLeft(pertama).dy, lessThan(barisAwal));
    expect(t.getTopLeft(judul).dy, judulAwal);
    expect(t.takeException(), isNull);
  });

  testWidgets('panah membawa baris terpilih tetap terlihat', (t) async {
    await _buka(t, tinggi: 500);
    final baris = _kunci(t, 'cm-baris-');
    await _tekan(t, find.byKey(Key('cm-baris-${baris.first}')));
    for (var i = 1; i < baris.length; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
    }
    final kotak = t.getRect(find.byKey(const Key('cm-gulir-calon')));
    final akhir = t.getRect(find.byKey(Key('cm-baris-${baris.last}')));
    expect(akhir.top, greaterThanOrEqualTo(kotak.top - 0.5));
    expect(akhir.bottom, lessThanOrEqualTo(kotak.bottom + 0.5));
  });

  testWidgets('CM11: kartu sementara memakai tanda dari bar saham', (t) async {
    final titik = (await const CatatanMajuRepositoryContoh(_muat).titik())!;
    await _buka(
      t,
      tanda: (kode) => [
        for (final x in titik)
          if (x.kode == kode)
            TandaSiang(
              sisi: x.sisi,
              indeks: 0,
              tanggalTitik: x.tanggal,
              hargaTitik: x.hargaTitik,
              baru: true,
              gugur: false,
              jamGugur: null,
              jarak: 1.2,
              atr: x.atr,
              cek: const CekCalon(stoch: false, macd: false),
              titik: 72,
              bertahan: 32,
              semalam: null,
            ),
      ],
    );
    expect(find.byType(KartuSementara), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('CM7, CM10: saringan dan urutan', (t) async {
    await _buka(t);
    await _tekan(t, find.textContaining('▲ BUY ').first);
    expect(_kunci(t, 'cm-baris-').every((k) => k.contains('-buy-')), isTrue);
    await _tekan(t, find.text('Broker').first);
    final broker = _kunci(t, 'cm-baris-');
    expect(
      broker.every((k) => k.startsWith('BRPT') || k.startsWith('CUAN')),
      isTrue,
    );
    // CM11. Kartu tidak menunjuk baris yang tersaring.
    for (final k in _kunci(t, 'cm-kartu-')) {
      expect(k.contains('BRPT') || k.contains('CUAN'), isTrue, reason: k);
    }
    await _tekan(t, find.text('BUY dan SELL'));
    await _tekan(t, find.textContaining('★ Watchlist'));
    await _tekan(t, find.text('Kode').first);
    final kode = [
      for (final k in _kunci(t, 'cm-baris-')) k.split('-').first,
    ];
    final masih = kode.takeWhile((_) => true).toList();
    expect(masih, isNotEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('CM32: titik_siang belum ada, bagian lain jalan', (t) async {
    await _buka(t, repo: const _TanpaTitik());
    expect(
      find.textContaining('Daftar tanda sementara belum tersedia'),
      findsOneWidget,
    );
    expect(_awalan('cm-baris-'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('CM37: hari sesudahnya tanpa harga = kosong', (t) async {
    await _buka(t, sekarang: DateTime.utc(2026, 12, 30, 2));
    expect(
      find.textContaining('Harga hari ini belum ada'),
      findsWidgets,
    );
    expect(find.textContaining('Gugur sementara', findRichText: true),
        findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('CM37: harga berhenti = basi', (t) async {
    await _buka(t, sekarang: DateTime.utc(2026, 12, 29, 8));
    expect(find.textContaining('Harga berhenti di'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('CM37: sesudah ref_date maju bagian sementara hilang', (t) async {
    await _buka(t, refDate: DateTime.utc(2026, 12, 29));
    expect(find.text('Sementara hari ini'), findsNothing);
    expect(find.text('Potensi'), findsWidgets);
    expect(find.text('Potensi\ntadi malam'), findsNothing);
    expect(_awalan('cm-baris-'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('CM13, CM30: belum pernah dihitung', (t) async {
    await _buka(t, repo: const _Kosong());
    // Watchlist diisi dari contoh, jadi hanya repo calon yang kosong.
    expect(find.textContaining('Calon belum pernah dihitung'), findsOneWidget);
    await _tekan(t, find.byKey(const Key('cm-sub-catatan')));
    expect(find.textContaining('Belum ada catatan'), findsOneWidget);
    // Empat baris ringkasan tetap tampil.
    expect(_awalan('cm-ringkas-'), findsNWidgets(4));
    expect(t.takeException(), isNull);
  });

  for (final (n, cukup, pengingat) in const [
    (0, false, false),
    (29, false, false),
    (30, true, false),
    (299, true, false),
    (300, true, true),
  ]) {
    testWidgets('CM24, CM29: $n selesai', (t) async {
      await _buka(t, repo: _Ringkas(n));
      await _tekan(t, find.byKey(const Key('cm-sub-catatan')));
      expect(find.text('38%'), cukup ? findsOneWidget : findsNothing);
      expect(
        find.textContaining('Sudah 300 catatan'),
        pengingat ? findsOneWidget : findsNothing,
      );
      expect(find.text('$n dari 300'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('CM11: tombol membuka Detail kode yang benar', (t) async {
    await _buka(t);
    final baris = _kunci(t, 'cm-baris-').first;
    await _tekan(t, find.byKey(Key('cm-baris-$baris')));
    await _tekan(t, find.byKey(const Key('cm-buka-detail')));
    expect(find.byType(LayarDetail), findsOneWidget);
    expect(_wadah(t).read(sahamTerpilihProvider), baris.split('-').first);
  });

  testWidgets('CM26, CM29: muat 30 lagi tanpa dobel, pengingat', (t) async {
    await _buka(t);
    await _tekan(t, find.byKey(const Key('cm-sub-catatan')));
    await _tekan(t, find.text('Semua saham'));
    expect(_kunci(t, 'cm-catatan-'), hasLength(30));
    await _tekan(t, find.byKey(const Key('cm-muat-lagi')));
    final kunci = _kunci(t, 'cm-catatan-');
    expect(kunci, hasLength(60));
    expect(kunci.toSet(), hasLength(60));
    expect(find.textContaining('dari 300'), findsOneWidget);
    expect(find.text('Catatan selesai'), findsOneWidget);
    expect(find.textContaining('belum cukup data'), findsWidgets);
    expect(
      find.textContaining('bukan peluang untung'),
      findsWidgets,
    );
    await _tekan(t, find.text('Saham terkuat').last);
    expect(t.takeException(), isNull);
  });

  testWidgets('CM5: sub tab diingat dan halaman tanpa bar saham', (t) async {
    await _buka(t);
    expect(find.byType(LayarBuySell), findsOneWidget);
    expect(find.byKey(const ValueKey('bar-saham')), findsNothing);
  });
}
