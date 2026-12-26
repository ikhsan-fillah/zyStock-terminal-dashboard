// H5: chip saring, layar daftar, dan baris Watchlist saya (HJ9 sampai HJ13,
// HJ15).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/teks_jenuh.dart';
import 'package:zystock/core/seluler/saring.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/kondisi_jenuh_harian.dart';
import 'package:zystock/data/repositories/harian_saham_repository.dart';
import 'package:zystock/data/repositories/kondisi_jenuh_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/jenuh_bawah/data_jenuh_bawah.dart';
import 'package:zystock/features/seluler/layar_saring.dart';
import 'package:zystock/features/seluler/panel_saring_ihsg.dart';
import 'package:zystock/features/seluler/panel_watchlist_ihsg.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';
import 'package:zystock/features/seluler/lembar_seluler.dart';

import 'pasang_seluler.dart';

/// Sama dengan acuan IHSG data contoh, jadi statusnya segar.
final _hari = tanggalAkhirContoh;

typedef _Saham = ({
  String kode,
  double tutup,
  double support,
  KondisiJenuh? kondisi,
  int umur,
  String syarat,
  double nilai,
});

const List<_Saham> _isi = [
  (
    kode: 'ADRO',
    tutup: 2370,
    support: 2280,
    kondisi: KondisiJenuh.berbalik,
    umur: 3,
    syarat: 'mhv',
    nilai: 9e9,
  ),
  (
    kode: 'BBCA',
    tutup: 5950,
    support: 5800,
    kondisi: KondisiJenuh.pantau,
    umur: 4,
    syarat: '',
    nilai: 9e9,
  ),
  (
    kode: 'BNGA',
    tutup: 1465,
    support: 1420,
    kondisi: KondisiJenuh.pantau,
    umur: 1,
    syarat: 'mh',
    nilai: 9e9,
  ),
  (
    kode: 'BTPS',
    tutup: 1090,
    support: 1050,
    kondisi: KondisiJenuh.berbalik,
    umur: 0,
    syarat: 'mhv',
    nilai: 1e9,
  ),
  (
    kode: 'GOTO',
    tutup: 80,
    support: 50,
    kondisi: KondisiJenuh.pantau,
    umur: 2,
    syarat: 'm',
    nilai: 9e9,
  ),
  (
    kode: 'INTP',
    tutup: 5900,
    support: 5900,
    kondisi: KondisiJenuh.pantau,
    umur: 0,
    syarat: '',
    nilai: 9e9,
  ),
  (
    kode: 'SMGR',
    tutup: 1395,
    support: 1400,
    kondisi: KondisiJenuh.batal,
    umur: 0,
    syarat: '',
    nilai: 9e9,
  ),
  (
    kode: 'TLKM',
    tutup: 2180,
    support: 0,
    kondisi: null,
    umur: 0,
    syarat: '',
    nilai: 9e9,
  ),
];

class _Harian implements HarianSahamRepository {
  const _Harian(this.kode, [this.tanggal]);

  final List<String> kode;
  final DateTime? tanggal;

  @override
  Future<List<BarisPemindai>> semua() async => [
    for (final k in kode)
      BarisPemindai(
        kode: k,
        tanggal: tanggal ?? _hari,
        tutup: _isi.where((s) => s.kode == k).firstOrNull?.tutup ?? 100,
        ubahPct: 1.4,
      ),
  ];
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

List<KondisiJenuhHarian> _kondisi({
  bool tanpaKondisi = false,
  DateTime? tanggal,
}) => [
  for (final s in _isi)
    KondisiJenuhHarian(
      kode: s.kode,
      tanggal: tanggal ?? _hari,
      terhitung: true,
      kondisi: tanpaKondisi ? null : s.kondisi,
      mulai: _hari,
      umurBar: s.umur,
      support: s.support,
      syaratBerbalik: SyaratBerbalik(
        momentum: s.syarat.contains('m'),
        harga: s.syarat.contains('h'),
        volume: s.syarat.contains('v'),
      ),
      nilaiRata20: s.nilai,
    ),
];

List<Override> _data({
  KondisiJenuhRepository? kondisi,
  List<String>? harian,
  DateTime? tanggalHarian,
}) => [
  harianSahamRepositoryProvider.overrideWithValue(
    _Harian(harian ?? [for (final s in _isi) s.kode], tanggalHarian),
  ),
  kondisiJenuhRepositoryProvider.overrideWithValue(
    kondisi ?? _Kondisi(_kondisi()),
  ),
];

Finder get _gulir => find.byType(Scrollable).first;

Future<void> _keSaring(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byType(BagianSaring),
    200,
    scrollable: _gulir,
    maxScrolls: 100,
  );
  await tester.pumpAndSettle();
}

Future<void> _tekan(WidgetTester tester, Finder f) async {
  await Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Finder _chip(String angka) =>
    find.bySemanticsLabel('Jenuh bawah, $angka saham');
Finder get _chipApaPun =>
    find.bySemanticsLabel(RegExp(r'^Jenuh bawah, .* saham$'));

Future<void> _pasang(
  WidgetTester tester, {
  List<Override>? lain,
  Size ukuran = const Size(412, 915),
  double skala = 1,
}) async {
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: lain ?? _data(),
  );
  await _keSaring(tester);
}

/// Memilih chip Jenuh bawah lalu (bila [penuh]) membuka layar lengkap.
Future<void> _pilih(WidgetTester tester, {bool penuh = false}) async {
  await _tekan(tester, _chipApaPun);
  if (!penuh) return;
  final semua = find.bySemanticsLabel(RegExp(r'^(Lihat semua|Buka saring)'));
  await tester.scrollUntilVisible(semua, 200, scrollable: _gulir);
  await _tekan(tester, semua);
  expect(find.byType(LayarSaring), findsOneWidget);
}

double _atas(WidgetTester tester, String kode) =>
    tester.getTopLeft(find.byKey(ValueKey('jenuh-baris-$kode'))).dy;

/// Kode baris menurut urutan tampil.
List<String> _urutan(WidgetTester tester) {
  final ada = [
    for (final s in _isi)
      if (find.byKey(ValueKey('jenuh-baris-${s.kode}')).evaluate().isNotEmpty)
        s.kode,
  ];
  return ada..sort((a, b) => _atas(tester, a).compareTo(_atas(tester, b)));
}

Finder _diBaris(String kode, String teks) => find.descendant(
  of: find.byKey(ValueKey('jenuh-baris-$kode')),
  matching: find.text(teks),
);

void main() {
  testWidgets('chip sesudah "Sinyal turun"; bagian IHSG lima saham', (
    tester,
  ) async {
    await _pasang(tester);
    expect(_chip('7'), findsOneWidget);
    final turun = find.bySemanticsLabel(
      RegExp('^${PilihanSaring.sinyalTurun.label}, '),
    );
    expect(
      tester.getTopLeft(_chip('7')).dx,
      greaterThan(tester.getTopLeft(turun).dx),
    );
    await _pilih(tester);
    expect(_urutan(tester), ['BTPS', 'ADRO', 'INTP', 'BNGA', 'GOTO']);
    expect(find.text(kalimatKondisiJenuh), findsOneWidget);
    expect(find.bySemanticsLabel('Lihat semua 7 saham'), findsOneWidget);
    await _tekan(tester, find.bySemanticsLabel('Apa artinya?'));
    expect(find.byKey(kunciBadanLembar), findsOneWidget); // LB1
  });

  testWidgets('tiga blok berjumlah sama dengan chip; ketuk menyaring', (
    tester,
  ) async {
    await _pasang(tester, ukuran: const Size(412, 4000));
    await _pilih(tester, penuh: true);
    for (final label in [
      'Berbalik, 2 saham',
      'Pantau, 4 saham',
      'Batal, 1 saham',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(find.text('Semua kondisi'), findsOneWidget);
    expect(_urutan(tester), hasLength(7));
    await _tekan(tester, find.bySemanticsLabel('Batal, 1 saham'));
    expect(_urutan(tester), ['SMGR']);
    expect(find.text('Semua kondisi'), findsNothing);
    await _tekan(tester, find.bySemanticsLabel('Batal, 1 saham'));
    expect(_urutan(tester), hasLength(7));
  });

  testWidgets('tiga urutan', (tester) async {
    await _pasang(tester, ukuran: const Size(412, 4000));
    await _pilih(tester, penuh: true);
    expect(_urutan(tester), [
      'BTPS',
      'ADRO',
      'INTP',
      'BNGA',
      'GOTO',
      'BBCA',
      'SMGR',
    ]);
    await _tekan(tester, find.bySemanticsLabel('Dekat support'));
    expect(_urutan(tester), [
      'SMGR',
      'INTP',
      'BBCA',
      'BNGA',
      'BTPS',
      'ADRO',
      'GOTO',
    ]);
    await _tekan(tester, find.bySemanticsLabel('Kode'));
    expect(_urutan(tester), [
      'ADRO',
      'BBCA',
      'BNGA',
      'BTPS',
      'GOTO',
      'INTP',
      'SMGR',
    ]);
  });

  testWidgets('isi baris: jarak, support, syarat, dan catatan', (tester) async {
    await _pasang(tester, ukuran: const Size(412, 4000));
    await _pilih(tester, penuh: true);
    expect(_diBaris('BTPS', 'Sepi transaksi'), findsOneWidget);
    expect(_diBaris('BTPS', 'syarat lengkap'), findsOneWidget);
    expect(_diBaris('BTPS', 'Support 1.050'), findsOneWidget);
    expect(_diBaris('INTP', 'belum ada syarat'), findsOneWidget);
    expect(_diBaris('BNGA', 'kurang volume'), findsOneWidget);
    expect(_diBaris('GOTO', 'Harga di bawah 100'), findsOneWidget);
    expect(_diBaris('GOTO', '+60,0%'), findsOneWidget);
    expect(_diBaris('SMGR', '−0,4%'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('jenuh-baris-SMGR')),
        matching: find.textContaining('syarat'),
      ),
      findsNothing,
    );
    // HJ11: jarak besar dipotong di ujung, angkanya tetap di dalam baris.
    expect(
      tester.getBottomRight(_diBaris('GOTO', '+60,0%')).dx,
      lessThanOrEqualTo(
        tester
                .getBottomRight(find.byKey(const ValueKey('jenuh-baris-GOTO')))
                .dx -
            18,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('segar', (tester) async {
    await _pasang(tester, ukuran: const Size(412, 4000));
    await _pilih(tester, penuh: true);
    expect(
      tester.widget<TagStatus>(find.byType(TagStatus).first).status,
      FreshnessStatus.segar,
    );
    expect(find.textContaining('belum masuk'), findsNothing);
  });

  testWidgets('tabel server belum ada: "-" tanpa pesan galat', (tester) async {
    await _pasang(tester, lain: _data(kondisi: const _Kondisi([])));
    expect(_chip('-'), findsOneWidget);
    await _pilih(tester, penuh: true);
    expect(find.textContaining('belum dihitung di server'), findsOneWidget);
    expect(find.textContaining('gagal'), findsNothing);
  });

  testWidgets('galat baca kondisi tidak merusak chip lain', (tester) async {
    await _pasang(tester, lain: _data(kondisi: const _KondisiGagal()));
    expect(_chip('-'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Sinyal naik, \d+ saham$')),
      findsOneWidget,
    );
    await _pilih(tester);
    expect(find.textContaining('gagal dibaca'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('sebagian menyebut jumlah yang belum dihitung', (tester) async {
    await _pasang(
      tester,
      lain: _data(harian: [for (final s in _isi) s.kode, 'UNVR']),
      ukuran: const Size(412, 4000),
    );
    await _pilih(tester, penuh: true);
    expect(
      find.text('1 saham belum masuk, jadi belum dihitung.'),
      findsOneWidget,
    );
  });

  testWidgets('basi: hasil tetap tampil', (tester) async {
    final lama = DateTime.utc(2026, 11, 13);
    await _pasang(
      tester,
      lain: _data(
        kondisi: _Kondisi(_kondisi(tanggal: lama)),
        tanggalHarian: lama,
      ),
      ukuran: const Size(412, 4000),
    );
    expect(_chip('7'), findsOneWidget);
    await _pilih(tester, penuh: true);
    expect(
      tester.widget<TagStatus>(find.byType(TagStatus).first).status,
      FreshnessStatus.basi,
    );
    expect(_urutan(tester), hasLength(7));
  });

  testWidgets('0 saham sungguhan ditulis 0', (tester) async {
    await _pasang(
      tester,
      lain: _data(kondisi: _Kondisi(_kondisi(tanpaKondisi: true))),
      ukuran: const Size(412, 4000),
    );
    expect(_chip('0'), findsOneWidget);
    await _pilih(tester, penuh: true);
    expect(find.text('0 saham dalam kondisi jenuh bawah.'), findsOneWidget);
    expect(find.bySemanticsLabel('Pantau, 0 saham'), findsOneWidget);
  });

  testWidgets('dimatikan', (tester) async {
    await _pasang(
      tester,
      lain: [..._data(), jenuhBawahDimatikanProvider.overrideWithValue(true)],
    );
    expect(_chip('-'), findsOneWidget);
    await _pilih(tester);
    expect(find.textContaining('sedang dimatikan'), findsOneWidget);
  });

  testWidgets('kembali dari Detail menyimpan pilihan chip', (tester) async {
    await _pasang(tester);
    await _pilih(tester);
    await _tekan(tester, find.byKey(const ValueKey('jenuh-baris-ADRO')));
    expect(find.byType(BagianSaring), findsNothing);
    final wadah = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    expect(wadah.read(sahamTerpilihProvider), 'ADRO');
    await tester.tap(tombolTab('IHSG'));
    await tester.pumpAndSettle();
    await _keSaring(tester);
    expect(
      tester.getSemantics(_chip('7')).flagsCollection.isSelected.toBoolOrNull(),
      isTrue,
    );
  });

  testWidgets('Watchlist saya: baris kondisi hanya di kartu yang punya', (
    tester,
  ) async {
    Finder kartu(String k) =>
        find.byWidgetPredicate((w) => w is KartuSahamView && w.kode == k);
    await pasangSeluler(
      tester,
      ukuran: const Size(412, 4000),
      overrides: _data(kondisi: const _Kondisi([])),
    );
    await tester.pumpAndSettle();
    final tinggi = tester.getSize(kartu('DOOH')).height;
    final urutan = tester.getTopLeft(kartu('BBCA'));
    expect(find.byKey(const ValueKey('jenuh-strip-BBCA')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pasangSeluler(
      tester,
      ukuran: const Size(412, 4000),
      overrides: _data(),
    );
    await tester.pumpAndSettle();
    final strip = find.byKey(const ValueKey('jenuh-strip-BBCA'));
    expect(
      find.descendant(of: strip, matching: find.text('Pantau')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: strip, matching: find.text('hari 4')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('jenuh-strip-DOOH')), findsNothing);
    expect(tester.getSize(kartu('DOOH')).height, tinggi);
    expect(tester.getTopLeft(kartu('BBCA')).dx, urutan.dx);
  });

  for (final skala in [1.0, 2.0]) {
    testWidgets('360 px teks ${skala}x tanpa overflow', (tester) async {
      await _pasang(tester, ukuran: const Size(360, 800), skala: skala);
      await _pilih(tester, penuh: true);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('jenuh-baris-SMGR')),
        300,
        scrollable: _gulir,
        maxScrolls: 100,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
