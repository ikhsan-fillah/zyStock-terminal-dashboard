// H3: bagian Jenuh bawah di Detail HP (HU1, HU3, HJ1 sampai HJ8).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/seluler/lapisan_cache.dart';
import 'package:zystock/features/detail/jenuh_bawah/data_jenuh_bawah.dart';
import 'package:zystock/features/seluler/grafik_jenuh_hp.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/panel_jenuh_hp.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import '../detail/jenuh_bawah/bantu_jenuh.dart';
import 'pasang_seluler.dart';

/// Rabu 23 Des 2026 21.00 WIB: sama dengan bar terakhir contoh ADRO.
final _kini = DateTime.utc(2026, 12, 23, 14);

const _kode = 'ADRO';

/// Mencatat panjang bar yang diminta tiap kode.
class _HargaCatat extends HargaJenuh {
  _HargaCatat(super.isi, {super.gagal});

  final Map<String, List<int>> diminta = {};

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) {
    (diminta[ticker] ??= []).add(jumlah);
    return super.bar(ticker, jumlah: jumlah);
  }
}

Finder get _bagian => find.byType(JenuhBawahHp);
Finder _di(Finder f) => find.descendant(of: _bagian, matching: f);
Finder get _gulir => find
    .descendant(
      of: find.byType(LayarDetailSeluler),
      matching: find.byType(Scrollable),
    )
    .first;

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)));

Future<_HargaCatat> _detail(
  WidgetTester tester, {
  List<PriceBar>? bar,
  _HargaCatat? harga,
  DateTime? kini,
  double lebar = 412,
  double skala = 1,
  double tinggi = 4000,
  List<Override> lain = const [],
}) async {
  final h =
      harga ??
      _HargaCatat({
        _kode: bar ?? barBerakhir(_kode, KondisiJenuh.berbalik),
        kodeIhsgYahoo: barIhsg(),
      });
  await pasangSeluler(
    tester,
    ukuran: Size(lebar, tinggi),
    skalaTeks: skala,
    overrides: [
      hargaRepositoryProvider.overrideWithValue(h),
      waktuSekarangProvider.overrideWith((ref) => kini ?? _kini),
      ...lain,
    ],
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  _wadah(tester).read(sahamTerpilihProvider.notifier).pilih(_kode);
  await tester.pumpAndSettle();
  return h;
}

/// Memilih "Jenuh bawah" di Lebih dalam.
Future<void> _pilih(WidgetTester tester) async {
  final segmen = find.bySemanticsLabel('Jenuh bawah');
  await tester.scrollUntilVisible(
    segmen.last,
    200,
    scrollable: _gulir,
    maxScrolls: 100,
  );
  await Scrollable.ensureVisible(tester.element(segmen.last), alignment: 0.3);
  await tester.pumpAndSettle();
  await tester.tap(segmen.last);
  await tester.pumpAndSettle();
}

PainterLantai painterLantai(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(find.byKey(const ValueKey('jenuh-lantai')))
            .foregroundPainter!
        as PainterLantai;

FreshnessStatus _status(WidgetTester tester) =>
    tester.widget<TagStatus>(_di(find.byType(TagStatus)).first).status;

void main() {
  testWidgets('bar panjang tidak diminta sebelum bagian dipilih', (
    tester,
  ) async {
    final harga = await _detail(tester);
    expect(_bagian, findsNothing);
    // MC4: chart sendiri sudah memakai riwayat panjang, sekali saja; memilih
    // bagian ini tidak menambah unduhan.
    int panjang() =>
        harga.diminta[_kode]!.where((n) => n == barDipakaiJenuh).length;
    expect(panjang(), 1);
    await _pilih(tester);
    expect(_bagian, findsOneWidget);
    expect(panjang(), 1);
  });

  testWidgets('Berbalik: kata, umur, support, syarat, riwayat', (tester) async {
    await _detail(tester);
    await _pilih(tester);
    final hasil = hitungJenuhBawah(barBerakhir(_kode, KondisiJenuh.berbalik));
    final h = hasil.terakhir!;
    expect(_di(find.text('Kondisi sekarang')), findsOneWidget);
    expect(_di(find.text('Berbalik')), findsWidgets);
    expect(_status(tester), FreshnessStatus.segar);
    expect(_di(find.text('Syarat')), findsOneWidget);
    expect(_di(find.text('Pantau')), findsWidgets);
    expect(_di(find.text('StochRSI %K jenuh bawah')), findsOneWidget);
    expect(_di(find.text('Histogram MACD membaik')), findsOneWidget);
    expect(_di(find.text('3 dari 3')), findsNWidgets(2));
    expect(_di(find.text('Riwayat')), findsOneWidget);
    expect(_di(find.text('60 hari bursa')), findsOneWidget);
    expect(_di(find.textContaining('bukan sinyal beli')), findsOneWidget);
    expect(_di(find.textContaining('IHSG')), findsOneWidget);
    expect(h.kondisi, KondisiJenuh.berbalik);
  });

  testWidgets('Pantau, Batal, dan tanpa kondisi', (tester) async {
    for (final (kondisi, kata) in const [
      (KondisiJenuh.pantau, 'Pantau'),
      (KondisiJenuh.batal, 'Batal'),
      (null, 'Tidak ada kondisi'),
    ]) {
      await _detail(tester, bar: barBerakhir(_kode, kondisi));
      await _pilih(tester);
      expect(
        _di(find.byKey(const ValueKey('jenuh-kata'))),
        findsOneWidget,
        reason: kata,
      );
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('jenuh-kata'))).data,
        kata,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('belum dihitung: kurang bar dan lonjakan harga', (tester) async {
    final penuh = barContoh(_kode);
    await _detail(tester, bar: penuh.sublist(penuh.length - 250));
    await _pilih(tester);
    expect(_di(find.text('Belum dihitung')), findsOneWidget);
    expect(
      _di(find.text('Butuh 286 hari data, baru ada 250.')),
      findsOneWidget,
    );
    expect(_status(tester), FreshnessStatus.kosong);
    expect(_di(find.textContaining('bukan sinyal beli')), findsOneWidget);
    expect(_di(find.text('Syarat')), findsNothing);
    await tester.pumpWidget(const SizedBox());

    final b = penuh.last;
    await _detail(
      tester,
      bar: [
        ...penuh.sublist(0, penuh.length - 1),
        PriceBar(
          ticker: _kode,
          tradeDate: b.tradeDate,
          open: b.open! * 2,
          high: b.high! * 2,
          low: b.low! * 2,
          close: b.close! * 2,
          volume: b.volume,
        ),
      ],
    );
    await _pilih(tester);
    expect(_di(find.textContaining('aksi korporasi')), findsOneWidget);
  });

  testWidgets('basi: hasil tetap tampil dengan tanggalnya', (tester) async {
    await _detail(tester, kini: DateTime.utc(2026, 12, 30, 14));
    await _pilih(tester);
    expect(_status(tester), FreshnessStatus.basi);
    expect(_di(find.byKey(const ValueKey('jenuh-kata'))), findsOneWidget);
    expect(_di(find.textContaining('23 Des 2026')), findsWidgets);
  });

  testWidgets('dimatikan: tidak dihitung dan tidak diunduh', (tester) async {
    final harga = await _detail(
      tester,
      lain: [jenuhBawahDimatikanProvider.overrideWithValue(true)],
    );
    await _pilih(tester);
    expect(_status(tester), FreshnessStatus.dimatikan);
    expect(_di(find.textContaining('sedang dimatikan')), findsOneWidget);
    expect(_di(find.textContaining('bukan sinyal beli')), findsOneWidget);
    // MC4: satu unduhan milik chart; bagian ini tidak menambah.
    expect(harga.diminta[_kode]!.where((n) => n == barDipakaiJenuh).length, 1);
  });

  testWidgets('gagal tanpa simpanan: pesan dan Coba lagi', (tester) async {
    final harga = _HargaCatat(
      {
        _kode: barBerakhir(_kode, KondisiJenuh.berbalik),
        kodeIhsgYahoo: barIhsg(),
      },
      gagal: {_kode},
    );
    await _detail(tester, harga: harga);
    await _pilih(tester);
    expect(_di(find.textContaining('tidak bisa dibaca')), findsOneWidget);
    expect(_di(find.byKey(const ValueKey('jenuh-kata'))), findsNothing);
    harga.gagal = {};
    await Scrollable.ensureVisible(
      tester.element(_di(find.text('Coba lagi'))),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(_di(find.text('Coba lagi')));
    await tester.pumpAndSettle();
    expect(_di(find.byKey(const ValueKey('jenuh-kata'))), findsOneWidget);
  });

  testWidgets('riwayat belum terunduh: tidak menyalahkan jumlah data', (
    tester,
  ) async {
    final penuh = barContoh(_kode);
    await _detail(
      tester,
      bar: penuh.sublist(penuh.length - 250),
      lain: [
        riwayatGagalJenuhProvider.overrideWith(
          (ref, kode) => JenisGagal.offline,
        ),
      ],
    );
    await _pilih(tester);
    expect(
      _di(find.textContaining('Tidak ada koneksi, jadi riwayat harga lama')),
      findsOneWidget,
    );
    expect(_di(find.textContaining('Butuh 286')), findsNothing);
    expect(_di(find.text('Coba lagi')), findsOneWidget);
  });

  testWidgets('IHSG tidak punya bagian ini', (tester) async {
    await _detail(tester);
    _wadah(tester).read(sahamTerpilihProvider.notifier).pilih(kodeIhsgYahoo);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Jenuh bawah'), findsNothing);
    expect(find.text('Jenuh bawah'), findsNothing);
  });

  testWidgets('ganti saham tidak menampilkan hasil saham lama', (tester) async {
    final penuh = barContoh('GOTO');
    final harga = _HargaCatat({
      _kode: barBerakhir(_kode, KondisiJenuh.berbalik),
      'GOTO': penuh.sublist(penuh.length - 100),
      kodeIhsgYahoo: barIhsg(),
    });
    await _detail(tester, harga: harga);
    await _pilih(tester);
    _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('GOTO');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      _bagian,
      200,
      scrollable: _gulir,
      maxScrolls: 100,
    );
    expect(_di(find.byKey(const ValueKey('jenuh-kata'))), findsNothing);
    expect(
      _di(find.text('Butuh 286 hari data, baru ada 100.')),
      findsOneWidget,
    );
  });

  testWidgets('chip lompat Jenuh bawah membuka bagiannya', (tester) async {
    await _detail(tester, tinggi: 800);
    final chip = find.bySemanticsLabel('Lompat ke Jenuh bawah');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    // Chip halaman tertutup kepala kecil; yang terlihat chip menempel.
    // Baris menempel punya posisi gulir datarnya sendiri.
    await tester.ensureVisible(chip.last);
    await tester.pumpAndSettle();
    await tester.tap(chip.last);
    await tester.pumpAndSettle();
    expect(_bagian, findsOneWidget);
    final atas = tester.getTopLeft(_bagian).dy;
    expect(atas, inInclusiveRange(0, 400));
  });

  testWidgets(
    'HU3: garis support muncul sekali, tanpa animasi bila dimatikan',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _detail(tester);
      final segmen = find.bySemanticsLabel('Jenuh bawah').last;
      await tester.ensureVisible(segmen);
      await tester.pumpAndSettle();
      await tester.tap(segmen);
      await tester.pumpAndSettle();
      expect(painterLantai(tester).kemajuan, 1);
    },
  );

  for (final skala in const [1.0, 1.3, 2.0]) {
    testWidgets('360 px teks ${skala}x tanpa overflow', (tester) async {
      await _detail(tester, lebar: 360, skala: skala, tinggi: 9000);
      await _pilih(tester);
      expect(tester.takeException(), isNull);
      expect(_di(find.byKey(const ValueKey('jenuh-kata'))), findsOneWidget);
    });
  }
}
