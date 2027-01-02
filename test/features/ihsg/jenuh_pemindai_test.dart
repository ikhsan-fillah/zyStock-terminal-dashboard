import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/data/models/kondisi_jenuh_harian.dart';
import 'package:zystock/data/repositories/harian_saham_repository.dart';
import 'package:zystock/data/repositories/kondisi_jenuh_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/ihsg/layar_ihsg.dart';
import 'package:zystock/features/ihsg/panel_pemindai.dart';
import 'package:zystock/ui/komponen/penanda_jenuh.dart';
import 'package:zystock/ui/tema/zy_scroll_behavior.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

import '../shell/fake_harga.dart';

final _hari = DateTime.utc(2026, 12, 23);

class _Harian implements HarianSahamRepository {
  const _Harian(this.baris);

  final List<BarisPemindai> baris;

  @override
  Future<List<BarisPemindai>> semua() async => baris;
}

class _Kondisi implements KondisiJenuhRepository {
  const _Kondisi(this.baris);

  final List<KondisiJenuhHarian> baris;

  @override
  Future<List<KondisiJenuhHarian>> semua() async => baris;
}

class _KondisiGagal implements KondisiJenuhRepository {
  const _KondisiGagal();

  @override
  Future<List<KondisiJenuhHarian>> semua() async => throw StateError('gagal');
}

BarisPemindai _b(String kode, {double? tutup = 1010, double? ubah = 1.5}) =>
    BarisPemindai(
      kode: kode,
      tanggal: _hari,
      tutup: tutup,
      ubahPct: ubah,
      stochK: 12.3,
    );

KondisiJenuhHarian _j(
  String kode, {
  KondisiJenuh? kondisi,
  int umur = 0,
  double support = 1000,
  bool m = false,
  bool h = false,
  bool v = false,
  DateTime? tanggal,
  bool terhitung = true,
  double nilai = 9e9,
}) => KondisiJenuhHarian(
  kode: kode,
  tanggal: tanggal ?? _hari,
  terhitung: terhitung,
  kondisi: kondisi,
  umurBar: kondisi == null ? null : umur,
  support: kondisi == null ? null : support,
  syaratBerbalik: SyaratBerbalik(momentum: m, harga: h, volume: v),
  nilaiRata20: nilai,
);

final _harian = [_b('AAAA'), _b('BBCA'), _b('BMRI'), _b('CCCC'), _b('DDDD')];

final _kondisi = [
  _j('AAAA', kondisi: KondisiJenuh.pantau, umur: 3, m: true, nilai: 1e9),
  _j(
    'BBCA',
    kondisi: KondisiJenuh.berbalik,
    umur: 1,
    m: true,
    h: true,
    v: true,
  ),
  _j('BMRI', kondisi: KondisiJenuh.batal, support: 1100),
  _j('CCCC', kondisi: KondisiJenuh.pantau),
  _j('DDDD'),
];

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  List<BarisPemindai>? harian,
  KondisiJenuhRepository? kondisi,
  Size ukuran = const Size(1440, 900),
  DateTime? sekarang,
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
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
        // Rabu 23 Des 2026 22.00 WIB, supaya basi tidak bergantung jam laptop.
        sumberJamProvider.overrideWithValue(
          () => sekarang ?? DateTime.utc(2026, 12, 23, 15),
        ),
        harianSahamRepositoryProvider.overrideWithValue(
          _Harian(harian ?? _harian),
        ),
        kondisiJenuhRepositoryProvider.overrideWithValue(
          kondisi ?? _Kondisi(_kondisi),
        ),
      ],
      child: MaterialApp(
        theme: buatTemaZy(),
        scrollBehavior: const ZyScrollBehavior(),
        home: const Scaffold(body: LayarIhsg()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(LayarIhsg)));
}

Finder get _chip => find.textContaining('◇ Jenuh bawah ');

Finder _dalamPanel(Finder f) =>
    find.descendant(of: find.byType(PanelPemindai), matching: f);

Finder _strip(String teks) => find.descendant(
  of: find.byKey(const ValueKey('strip-jenuh')),
  matching: find.text(teks),
);

Future<void> _klikChip(WidgetTester tester) async {
  await tester.ensureVisible(_chip);
  await tester.pumpAndSettle();
  await tester.tap(_chip);
  await tester.pumpAndSettle();
}

double _y(WidgetTester tester, String kode) =>
    tester.getTopLeft(find.byKey(ValueKey('jenuh-$kode'))).dy;

List<String> _urutan(WidgetTester tester) {
  final ada = [
    for (final k in ['AAAA', 'BBCA', 'BMRI', 'CCCC', 'DDDD'])
      if (find.byKey(ValueKey('jenuh-$k')).evaluate().isNotEmpty) k,
  ]..sort((a, b) => _y(tester, a).compareTo(_y(tester, b)));
  return ada;
}

void main() {
  testWidgets('chip dan strip memuat jumlah yang sama', (tester) async {
    await _buka(tester);
    expect(find.text('◇ Jenuh bawah 4'), findsOneWidget);
    expect(_strip('Jenuh bawah'), findsOneWidget);
    expect(_strip('◆ 1 berbalik'), findsOneWidget);
    expect(_strip('◇ 2 pantau'), findsOneWidget);
    expect(_strip('✕ 1 batal'), findsOneWidget);
  });

  testWidgets('klik strip mengaktifkan filter dan mengosongkan pencarian', (
    tester,
  ) async {
    final c = await _buka(tester);
    c.read(cariKodeProvider.notifier).isi('BB');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('strip-jenuh')));
    await tester.pumpAndSettle();
    expect(c.read(filterPemindaiProvider), FilterPemindai.jenuh);
    expect(c.read(cariKodeProvider), '');
    expect(_dalamPanel(find.text('4 dari 5')), findsOneWidget);
  });

  testWidgets('JB18 tabel: kolom, isi sel, IHSG, JB11', (tester) async {
    await _buka(tester);
    await _klikChip(tester);
    for (final judul in [
      'Kode',
      'B',
      'Sejak',
      'Tutup',
      'Ubah',
      'Stoch RSI %K',
      'Support',
      'Jarak',
      'Syarat berbalik',
      'Catatan',
    ]) {
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('kepala-jenuh')),
          matching: find.text(judul),
        ),
        findsOneWidget,
        reason: judul,
      );
    }
    expect(_dalamPanel(find.textContaining('Kondisi')), findsWidgets);
    expect(_dalamPanel(find.text(kalimatKondisiJenuh)), findsOneWidget);
    expect(_dalamPanel(find.textContaining('IHSG ')), findsWidgets);
    // Kolom Pemindai biasa tidak ikut (nama kelompok chip tetap ada).
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('kepala-jenuh')),
        matching: find.text('Big player'),
      ),
      findsNothing,
    );

    Finder diBaris(String kode, String teks) => find.descendant(
      of: find.byKey(ValueKey('jenuh-$kode')),
      matching: find.text(teks),
    );
    expect(diBaris('BBCA', '◆ Berbalik'), findsOneWidget);
    expect(diBaris('BBCA', '1 hari lalu'), findsOneWidget);
    expect(diBaris('BBCA', '3 dari 3'), findsOneWidget);
    expect(diBaris('BBCA', 'lengkap'), findsOneWidget);
    expect(diBaris('BBCA', '1.000'), findsOneWidget); // support
    expect(diBaris('BBCA', '+1,0%'), findsOneWidget); // jarak
    expect(diBaris('BBCA', '12,3'), findsOneWidget);
    expect(diBaris('AAAA', '◇ Pantau'), findsOneWidget);
    expect(diBaris('AAAA', '1 dari 3'), findsOneWidget);
    expect(diBaris('AAAA', 'kurang harga, volume'), findsOneWidget);
    expect(diBaris('AAAA', 'Sepi transaksi'), findsOneWidget);
    expect(diBaris('CCCC', 'Hari ini'), findsOneWidget);
    expect(diBaris('CCCC', 'kurang momentum, harga, volume'), findsOneWidget);
    expect(diBaris('BMRI', '✕ Batal'), findsOneWidget);
    expect(diBaris('BMRI', '−8,2%'), findsOneWidget);
    // Batal: syarat berbalik "-", begitu juga catatan yang tidak ada.
    expect(diBaris('BMRI', '-'), findsNWidgets(2));
    expect(diBaris('BMRI', '0 dari 3'), findsNothing);
  });

  testWidgets('urutan bawaan dan klik tiap judul kolom', (tester) async {
    final c = await _buka(tester);
    await _klikChip(tester);
    expect(_urutan(tester), ['BBCA', 'CCCC', 'AAAA', 'BMRI']);

    for (final judul in [
      'Kode',
      'Kondisi',
      'Sejak',
      'Tutup',
      'Ubah',
      'Stoch RSI %K',
      'Support',
      'Jarak',
      'Syarat berbalik',
      'Catatan',
    ]) {
      final f = find.bySemanticsLabel(
        RegExp('^Urutkan daftar jenuh menurut ${RegExp.escape(judul)}'),
      );
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
      expect(c.read(urutanJenuhProvider).kolom.label, judul);
      expect(tester.takeException(), isNull, reason: judul);
    }
    await tester.tap(
      find.bySemanticsLabel(RegExp('^Urutkan daftar jenuh menurut Kode')),
    );
    await tester.pumpAndSettle();
    expect(_urutan(tester), ['AAAA', 'BBCA', 'BMRI', 'CCCC']);
    // B tidak bisa diurutkan.
    expect(
      find.bySemanticsLabel(RegExp('^Urutkan daftar jenuh menurut B')),
      findsNothing,
    );
  });

  testWidgets('pencarian tanpa hasil menyebut kodenya', (tester) async {
    final c = await _buka(tester);
    await _klikChip(tester);
    c.read(cariKodeProvider.notifier).isi('zz');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada ZZ di daftar jenuh bawah.'), findsOneWidget);
    expect(find.text(kalimatKondisiJenuh), findsOneWidget);
  });

  testWidgets('0 saham dalam kondisi: angka 0, bukan "-"', (tester) async {
    await _buka(
      tester,
      kondisi: _Kondisi([for (final b in _harian) _j(b.kode)]),
    );
    expect(find.text('◇ Jenuh bawah 0'), findsOneWidget);
    expect(_strip('◆ 0 berbalik'), findsOneWidget);
    await _klikChip(tester);
    expect(find.text('0 saham dalam kondisi jenuh bawah.'), findsOneWidget);
    expect(find.textContaining('belum masuk'), findsNothing);
    expect(_dalamPanel(find.text('● SEGAR')), findsOneWidget);
  });

  testWidgets('tabel belum ada: "-" tanpa galat, Pemindai tetap jalan', (
    tester,
  ) async {
    await _buka(tester, kondisi: const _Kondisi([]));
    expect(find.text('◇ Jenuh bawah -'), findsOneWidget);
    expect(_strip('-'), findsOneWidget);
    expect(_dalamPanel(find.text('5 dari 5')), findsOneWidget);
    await _klikChip(tester);
    expect(find.text('Kondisi jenuh bawah belum tersedia'), findsOneWidget);
    expect(find.text('0 saham dalam kondisi jenuh bawah.'), findsNothing);
    expect(find.text(kalimatKondisiJenuh), findsOneWidget);
    expect(_dalamPanel(find.text('○ KOSONG')), findsOneWidget);
    expect(find.textContaining('gagal'), findsNothing);
  });

  testWidgets('galat baca kondisi tidak menggagalkan Pemindai', (tester) async {
    await _buka(tester, kondisi: const _KondisiGagal());
    expect(find.text('Pemindai gagal dibaca'), findsNothing);
    expect(_dalamPanel(find.text('5 dari 5')), findsOneWidget);
    expect(find.text('◇ Jenuh bawah -'), findsOneWidget);
    await _klikChip(tester);
    expect(find.text('Kondisi jenuh bawah gagal dibaca'), findsOneWidget);
    expect(find.text(kalimatKondisiJenuh), findsOneWidget);
  });

  testWidgets('tanggal beda dan terhitung false = belum dihitung', (
    tester,
  ) async {
    await _buka(
      tester,
      kondisi: _Kondisi([
        _j(
          'AAAA',
          kondisi: KondisiJenuh.pantau,
          tanggal: DateTime.utc(2026, 12, 22),
        ),
        _j('BBCA', kondisi: KondisiJenuh.berbalik, terhitung: false),
        _j('BMRI', kondisi: KondisiJenuh.batal),
      ]),
    );
    expect(find.text('◇ Jenuh bawah 1'), findsOneWidget);
    await _klikChip(tester);
    expect(_urutan(tester), ['BMRI']);
    expect(
      find.text('4 saham belum masuk, jadi belum dihitung.'),
      findsOneWidget,
    );
    expect(_dalamPanel(find.text('◐ SEBAGIAN')), findsOneWidget);
  });

  testWidgets('data basi tetap tampil dengan tanggalnya', (tester) async {
    // Acuan IHSG contoh ada sesudah 2 Jan 2025.
    final lama = DateTime.utc(2025, 1, 2);
    await _buka(
      tester,
      harian: [BarisPemindai(kode: 'AAAA', tanggal: lama, tutup: 1010)],
      kondisi: _Kondisi([
        _j('AAAA', kondisi: KondisiJenuh.pantau, tanggal: lama),
      ]),
    );
    await _klikChip(tester);
    expect(_dalamPanel(find.text('◔ BASI')), findsOneWidget);
    expect(find.textContaining('Data per 2 Jan'), findsWidgets);
    expect(_urutan(tester), ['AAAA']);
  });

  testWidgets('ingest tertinggal: BASI dan "Sejak" menulis tanggalnya', (
    tester,
  ) async {
    // Senin 28 Des 22.00 WIB, data masih 23 Des. (24 dan 25 Des libur bursa.)
    await _buka(tester, sekarang: DateTime.utc(2026, 12, 28, 15));
    await _klikChip(tester);
    expect(_dalamPanel(find.text('◔ BASI')), findsOneWidget);
    expect(_dalamPanel(find.text('Hari ini')), findsNothing);
    expect(_dalamPanel(find.text('23 Des')), findsWidgets);
  });

  testWidgets('pada filter lain kondisinya ada di kolom Jenuh bawah', (
    tester,
  ) async {
    await _buka(tester);
    // DD55. Kolom "Jenuh bawah" menggantikan simbol di samping kode.
    final penanda = _dalamPanel(find.byType(TagJenuh));
    expect(penanda, findsNWidgets(4));
    expect(
      _dalamPanel(find.bySemanticsLabel(RegExp('^Berbalik'))),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('1280 px tanpa overflow, strip dan tabel', (tester) async {
    await _buka(tester, ukuran: const Size(1280, 800));
    expect(tester.takeException(), isNull);
    await _klikChip(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tabel menyisihkan ruang bilah gulir seperti daftar lain', (
    tester,
  ) async {
    await _buka(tester);
    await _klikChip(tester);
    final kepala = tester.getRect(find.byKey(const ValueKey('kepala-jenuh')));
    final baris = tester.getRect(find.byKey(const ValueKey('jenuh-BBCA')));
    expect(baris.right, closeTo(kepala.right, 0.5));
  });
}
