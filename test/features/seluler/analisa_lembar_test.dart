/// SA5: kartu ringkas tab Analisa yang bisa diketuk, lembar daftarnya, batas
/// tiga saham per daftar, dan dua kartu Berjalan.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/swing_repository.dart';
import 'package:zystock/features/seluler/data_analisa_hp.dart';
import 'package:zystock/features/seluler/layar_rincian_hp.dart';
import 'package:zystock/features/seluler/lembar_analisa_hp.dart';
import 'package:zystock/features/seluler/router_seluler.dart';
import 'package:zystock/features/swing/data_swing.dart';
import 'package:zystock/ui/tema_seluler/ikon_seluler.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';

DateTime _tanggal(int hari) => DateTime.utc(2026, 11, hari);

/// Analisa berlevel tetap: zona 90–100, SL 80, TP1 120, TP2 140.
SwingAnalisa _analisa(String kode, {String? id, int hari = 2}) => SwingAnalisa(
  id: id ?? kode,
  ticker: kode,
  tanggal: _tanggal(hari),
  arah: ArahSwing.naik,
  zonaBawah: 90,
  zonaAtas: 100,
  sl: 80,
  tp1: 120,
  tp2: 140,
  keyakinan: 3,
  argumen: const [ArgumenSwing(SumberArgumen.teknikal, 'Argumen')],
  syaratBatal: 'Syarat batal',
);

SwingStatus _status(
  SwingAnalisa a,
  StatusSentuh s, {
  bool mendekati = false,
  DateTime? entry,
  DateTime? tp1,
  DateTime? tp2,
  DateTime? sl,
  DateTime? batal,
  DateTime? barTerakhir,
}) => SwingStatus(
  swingId: a.id!,
  ticker: a.ticker,
  tanggalAcuan: a.tanggal,
  status: s,
  mendekatiLevel: mendekati,
  entryTanggal: entry,
  tp1Tanggal: tp1,
  tp2Tanggal: tp2,
  slTanggal: sl,
  batalTanggal: batal,
  barTerakhir: barTerakhir,
);

BarisAnalisaHp _baris(
  String kode, {
  StatusSentuh status = StatusSentuh.entryTersentuh,
  DateTime? tp1,
  DateTime? barTerakhir,
}) {
  final a = _analisa(kode);
  return BarisAnalisaHp(
    analisa: a,
    status: StatusSwingAda(
      _status(a, status, tp1: tp1, barTerakhir: barTerakhir),
    ),
  );
}

List<String> _kode(List<BarisAnalisaHp> daftar) => [
  for (final b in daftar) b.analisa.ticker,
];

/// Isi tab: [perlu] kedaluwarsa, [berjalan] entry, [lain] tanpa status.
/// [dekat] ditandai server mendekati level.
({List<SwingAnalisa> analisa, List<SwingStatus> status}) _isi({
  List<String> perlu = const [],
  List<String> berjalan = const [],
  List<String> lain = const [],
  Set<String> dekat = const {},
}) {
  final analisa = <SwingAnalisa>[];
  final status = <SwingStatus>[];
  for (final (kodeKode, s) in [
    (perlu, StatusSentuh.kedaluwarsa),
    (berjalan, StatusSentuh.entryTersentuh),
    (lain, null),
  ]) {
    for (final k in kodeKode) {
      final a = _analisa(k);
      analisa.add(a);
      if (s != null) {
        status.add(_status(a, s, mendekati: dekat.contains(k)));
      }
    }
  }
  return (analisa: analisa, status: status);
}

const _perlu4 = ['AALI', 'ADRO', 'ANTM', 'ASII'];
const _jalan3 = ['BBCA', 'BBRI', 'BMRI'];
const _lain4 = ['CUAN', 'DOOH', 'MMIX', 'TLKM'];

final _banyak = _isi(
  perlu: _perlu4,
  berjalan: _jalan3,
  lain: _lain4,
  dekat: {'AALI', 'BBCA'},
);

class _Swing implements SwingRepository {
  _Swing(this.isi, {this.galatStatus = false});

  final ({List<SwingAnalisa> analisa, List<SwingStatus> status}) isi;
  final bool galatStatus;

  @override
  Future<List<SwingAnalisa>> semua({int batas = 200}) async => isi.analisa;

  @override
  Future<List<SwingStatus>> statusSemua() async =>
      galatStatus ? throw StateError('status') : isi.status;
}

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

Future<void> _buka(
  WidgetTester tester, {
  ({List<SwingAnalisa> analisa, List<SwingStatus> status})? isi,
  bool galatStatus = false,
  Size ukuran = const Size(412, 6000),
  double skala = 1,
}) async {
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: [
      swingRepositoryProvider.overrideWithValue(
        _Swing(isi ?? _banyak, galatStatus: galatStatus),
      ),
    ],
  );
  _wadah(tester).read(routerSelulerProvider).go('/analisa');
  await tester.pumpAndSettle();
}

Future<void> _ketuk(WidgetTester tester, Finder sasaran) async {
  await tester.ensureVisible(sasaran);
  await tester.pumpAndSettle();
  await tester.tap(sasaran);
  await tester.pumpAndSettle();
}

Future<void> _tutupLembar(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(LembarAnalisa))).pop();
  await tester.pumpAndSettle();
}

Finder _diLembar(Finder f) =>
    find.descendant(of: find.byType(LembarAnalisa), matching: f);

/// Satu chevron per baris lembar.
Finder get _barisLembar => _diLembar(
  find.byWidgetPredicate(
    (w) => w is IkonSeluler && w.jenis == JenisIkon.lanjut,
  ),
);

bool _terpilih(WidgetTester tester, String chip) =>
    tester.widget<ChipPil>(find.widgetWithText(ChipPil, chip)).terpilih;

Finder _kartuPerlu(int n) =>
    find.bySemanticsLabel('$n perlu keputusan, lihat daftar');
Finder _kartuAktif(int n) =>
    find.bySemanticsLabel('$n analisa aktif, lihat daftar');
Finder _kartuDekat(int n) =>
    find.bySemanticsLabel('$n mendekati level, 2% atau kurang, lihat daftar');
Finder _lihatSemua(String judul, int n) =>
    find.bySemanticsLabel('Lihat semua $judul, $n saham');

void main() {
  group('pilihBerjalanTampil', () {
    test('tanpa saham: kosong', () {
      expect(pilihBerjalanTampil(const [], const {}), isEmpty);
    });

    test('satu saham: satu kartu', () {
      final hasil = pilihBerjalanTampil([_baris('AAA')], const {'AAA': 100});
      expect(_kode(hasil), ['AAA']);
    });

    test('dua saham: dekat TP di atas, dekat SL di bawah', () {
      final hasil = pilihBerjalanTampil(
        [_baris('SLX'), _baris('TPX')],
        const {'SLX': 82, 'TPX': 118},
      );
      expect(_kode(hasil), ['TPX', 'SLX']);
    });

    test('banyak saham: hanya yang paling dekat', () {
      final hasil = pilihBerjalanTampil(
        [_baris('AAA'), _baris('BBB'), _baris('CCC'), _baris('DDD')],
        const {'AAA': 100, 'BBB': 85, 'CCC': 119, 'DDD': 81},
      );
      expect(_kode(hasil), ['CCC', 'DDD']);
    });

    test('paling dekat TP dan SL sama: bawah diisi saham lain', () {
      // SSS berlevel sempit: paling dekat TP1 dan juga paling dekat SL.
      final sempit = SwingAnalisa(
        id: 'S',
        ticker: 'SSS',
        tanggal: _tanggal(2),
        sl: 118,
        tp1: 120,
      );
      final keduanya = BarisAnalisaHp(
        analisa: sempit,
        status: _baris('SSS').status,
      );
      final hasil = pilihBerjalanTampil(
        [keduanya, _baris('AAA'), _baris('BBB')],
        const {'SSS': 119, 'AAA': 90, 'BBB': 84},
      );
      expect(_kode(hasil), ['SSS', 'BBB']);
    });

    test('setelah TP1 jaraknya diukur ke TP2', () {
      final hasil = pilihBerjalanTampil(
        [_baris('SDH', tp1: _tanggal(3)), _baris('BLM')],
        const {'SDH': 119, 'BLM': 112},
      );
      expect(hasil.first.analisa.ticker, 'BLM');
    });

    test('harga tidak ada tidak didahulukan', () {
      final hasil = pilihBerjalanTampil(
        [_baris('KSG'), _baris('AAA'), _baris('BBB')],
        const {'KSG': null, 'AAA': 118, 'BBB': 82},
      );
      expect(_kode(hasil), ['AAA', 'BBB']);
    });

    test('tanpa satu pun harga: dua pertama menurut urutan daftar', () {
      final hasil = pilihBerjalanTampil([
        _baris('AAA'),
        _baris('BBB'),
        _baris('CCC'),
      ], const {});
      expect(_kode(hasil), ['AAA', 'BBB']);
    });
  });

  group('analisa aktif', () {
    test('hanya yang berjalan; analisa baru tetap dihitung', () {
      final lama = _analisa('BBCA', id: 'lama', hari: 1);
      final baru = _analisa('BBCA', id: 'baru', hari: 5);
      final jalan = _analisa('BBRI');
      final perlu = _analisa('ADRO');
      final tanpa = _analisa('CUAN');
      final d = susunDaftarAnalisa(
        [baru, jalan, perlu, tanpa, lama],
        status: [
          _status(lama, StatusSentuh.kedaluwarsa),
          _status(baru, StatusSentuh.menungguEntry),
          _status(jalan, StatusSentuh.entryTersentuh),
          _status(perlu, StatusSentuh.tp1Tersentuh),
        ],
      );
      expect(_kode(d.perlu), ['ADRO', 'BBCA']);
      expect(d.jumlahAktif, 2);
      expect(_kode(d.isi(DaftarLembar.aktif)), ['BBCA', 'BBRI']);
      expect(d.isi(DaftarLembar.aktif), d.berjalan);
      expect(_kode(d.isi(DaftarLembar.tanpaStatus)), ['CUAN']);
    });

    test('status belum terbaca: null, bukan 0', () {
      final d = susunDaftarAnalisa([_analisa('BBCA')], status: null);
      expect(d.jumlahAktif, isNull);
      expect(d.mendekati, isNull);
    });
  });

  group('urutan paling mendesak', () {
    test('perlu keputusan: tanggal status terbaru, tanpa tanggal terakhir', () {
      final daftar = [
        _baris('NUL', status: StatusSentuh.kedaluwarsa),
        _baris(
          'LMA',
          status: StatusSentuh.kedaluwarsa,
          barTerakhir: _tanggal(3),
        ),
        _baris('BRU', status: StatusSentuh.tp1Tersentuh, tp1: _tanggal(9)),
      ];
      expect(_kode(urutMendesak(DaftarLembar.perlu, daftar, const {})), [
        'BRU',
        'LMA',
        'NUL',
      ]);
    });

    test('lainnya: jarak terkecil ke level mana pun, tanpa harga terakhir', () {
      final daftar = [
        _baris('KSG'),
        _baris('JAU'),
        _baris('ZNA', status: StatusSentuh.menungguEntry),
        _baris('SLX'),
      ];
      const tutup = {'JAU': 100.0, 'ZNA': 102.0, 'SLX': 81.0};
      for (final l in [DaftarLembar.aktif, DaftarLembar.mendekati]) {
        expect(_kode(urutMendesak(l, daftar, tutup)), [
          'SLX',
          'ZNA',
          'JAU',
          'KSG',
        ]);
      }
    });

    test('tanggal status mengikuti status', () {
      final a = _analisa('AAA');
      DateTime? untuk(SwingStatus s) => tanggalStatusDari(
        BarisAnalisaHp(analisa: a, status: StatusSwingAda(s)),
      );
      final d = _tanggal(4);
      expect(untuk(_status(a, StatusSentuh.entryTersentuh, entry: d)), d);
      expect(untuk(_status(a, StatusSentuh.tp1Tersentuh, tp1: d)), d);
      expect(untuk(_status(a, StatusSentuh.tp2Tersentuh, tp2: d)), d);
      expect(untuk(_status(a, StatusSentuh.slTersentuh, sl: d)), d);
      expect(untuk(_status(a, StatusSentuh.terlewat, tp2: d)), d);
      expect(untuk(_status(a, StatusSentuh.batalSebelumEntry, batal: d)), d);
      expect(untuk(_status(a, StatusSentuh.ambigu, barTerakhir: d)), d);
      expect(untuk(_status(a, StatusSentuh.menungguEntry)), isNull);
    });
  });

  group('layar', () {
    testWidgets('tiap daftar paling banyak 3, Berjalan 2', (tester) async {
      await _buka(tester);

      int tampil(List<String> kode) =>
          kode.where((k) => find.text(k).evaluate().isNotEmpty).length;
      expect(tampil(_perlu4), 3);
      expect(tampil(_jalan3), 2);
      expect(tampil(_lain4), 3);
      expect(_lihatSemua('Perlu keputusan', 4), findsOneWidget);
      expect(_lihatSemua('Berjalan', 3), findsOneWidget);
      expect(_lihatSemua('Belum dievaluasi', 4), findsOneWidget);
      expect(find.text('4 saham'), findsNothing);
    });

    testWidgets('daftar yang muat: tanpa "Lihat semua", kepala "N saham"', (
      tester,
    ) async {
      await _buka(
        tester,
        isi: _isi(
          perlu: ['AALI', 'ADRO', 'ANTM'],
          berjalan: ['BBCA', 'BBRI'],
          lain: ['CUAN', 'DOOH', 'MMIX'],
        ),
      );

      expect(find.bySemanticsLabel(RegExp('^Lihat semua ')), findsNothing);
      expect(find.text('3 saham'), findsNWidgets(2));
      expect(find.text('2 saham'), findsOneWidget);
    });
  });

  group('lembar', () {
    testWidgets('tiap kartu membuka chipnya; baris sebanyak angka kartu', (
      tester,
    ) async {
      await _buka(tester);
      for (final (kartu, chip, jumlah) in [
        (_kartuPerlu(4), 'Perlu keputusan 4', 4),
        (_kartuAktif(3), 'Aktif 3', 3),
        (_kartuDekat(2), 'Mendekati level 2', 2),
      ]) {
        await _ketuk(tester, kartu);
        expect(_terpilih(tester, chip), isTrue, reason: chip);
        expect(_barisLembar, findsNWidgets(jumlah), reason: chip);
        expect(find.byType(ChipPil), findsNWidgets(3), reason: chip);
        await _tutupLembar(tester);
      }
    });

    testWidgets('"Lihat semua" membuka daftar asalnya', (tester) async {
      await _buka(tester);
      for (final (tombol, chip, jumlah) in [
        (_lihatSemua('Perlu keputusan', 4), 'Perlu keputusan 4', 4),
        (_lihatSemua('Berjalan', 3), 'Aktif 3', 3),
        (_lihatSemua('Belum dievaluasi', 4), 'Tanpa status 4', 4),
      ]) {
        await _ketuk(tester, tombol);
        expect(_terpilih(tester, chip), isTrue, reason: chip);
        expect(_barisLembar, findsNWidgets(jumlah), reason: chip);
        await _tutupLembar(tester);
      }
    });

    testWidgets('chip pindah daftar tanpa menutup lembar', (tester) async {
      await _buka(tester);
      await _ketuk(tester, _kartuPerlu(4));
      expect(_diLembar(find.text('AALI')), findsOneWidget);
      expect(_diLembar(find.text('BBCA')), findsNothing);

      await _ketuk(tester, find.text('Aktif 3'));
      expect(_terpilih(tester, 'Aktif 3'), isTrue);
      expect(_terpilih(tester, 'Perlu keputusan 4'), isFalse);
      expect(_diLembar(find.text('BBCA')), findsOneWidget);
      expect(_diLembar(find.text('AALI')), findsNothing);
    });

    testWidgets('daftar kosong: "Tidak ada saham di sini"', (tester) async {
      await _buka(tester, isi: _isi(berjalan: ['BBCA']));
      await _ketuk(tester, _kartuDekat(0));

      expect(_terpilih(tester, 'Mendekati level 0'), isTrue);
      expect(find.text('Tidak ada saham di sini'), findsOneWidget);
      expect(_barisLembar, findsNothing);
    });

    testWidgets('status gagal dibaca: "-", bukan daftar kosong', (
      tester,
    ) async {
      await _buka(tester, galatStatus: true);
      await _ketuk(
        tester,
        find.bySemanticsLabel(
          'Jumlah analisa aktif belum diketahui, lihat daftar',
        ),
      );

      expect(_terpilih(tester, 'Aktif -'), isTrue);
      expect(find.textContaining('Status belum terbaca'), findsOneWidget);
      expect(find.text('Tidak ada saham di sini'), findsNothing);
    });

    testWidgets('ketuk baris: lembar tertutup, Rincian terbuka', (
      tester,
    ) async {
      await _buka(tester);
      await _ketuk(tester, _kartuAktif(3));
      await _ketuk(tester, _diLembar(find.text('BBRI')));

      expect(find.byType(LembarAnalisa), findsNothing);
      expect(find.byType(LayarRincianHp), findsOneWidget);
      expect(_wadah(tester).read(sahamTerpilihProvider), 'BBRI');
    });

    testWidgets('tekan lama: Intip; "Buka Detail" menutup lembar', (
      tester,
    ) async {
      await _buka(tester);
      await _ketuk(tester, _kartuAktif(3));
      await tester.longPress(_diLembar(find.text('BBRI')));
      await tester.pumpAndSettle();
      expect(find.byType(LembarAnalisa), findsOneWidget);

      await tester.tap(find.text('Buka Detail'));
      await tester.pumpAndSettle();
      expect(find.byType(LembarAnalisa), findsNothing);
      expect(find.text('Buka Detail'), findsNothing);
      expect(_wadah(tester).read(sahamTerpilihProvider), 'BBRI');
    });
  });

  testWidgets('teks 200% di 360 dp: layar dan lembar tanpa overflow', (
    tester,
  ) async {
    await _buka(tester, ukuran: const Size(360, 800), skala: 2);
    for (final sasaran in [
      _kartuPerlu(4),
      _kartuAktif(3),
      _kartuDekat(2),
      _lihatSemua('Perlu keputusan', 4),
      _lihatSemua('Belum dievaluasi', 4),
    ]) {
      await tester.scrollUntilVisible(
        sasaran,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await _ketuk(tester, sasaran);
      expect(find.byType(LembarAnalisa), findsOneWidget);
      final gulirLembar = _diLembar(find.byType(Scrollable)).first;
      await tester.drag(gulirLembar, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _tutupLembar(tester);
    }
  });
}
