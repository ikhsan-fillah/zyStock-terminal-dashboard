import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/core/swing/rencana_level.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/swing_repository.dart';
import 'package:zystock/features/seluler/data_analisa_hp.dart';
import 'package:zystock/features/seluler/komponen_analisa_hp.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/layar_rincian_hp.dart';
import 'package:zystock/features/seluler/router_seluler.dart';
import 'package:zystock/features/seluler/tangga_level_hp.dart';
import 'package:zystock/features/swing/data_swing.dart';

import 'pasang_seluler.dart';

final _bar = buatBarContoh('BBCA');

/// Tanggal [n] bar sebelum bar terakhir data contoh.
DateTime _hari(int n) => _bar[_bar.length - 1 - n].tanggal;

SwingAnalisa _analisa(
  String id,
  String kode,
  int umur, {
  String? menggantikanId,
  ArahSwing? arah = ArahSwing.naik,
  double? levelBatal,
}) {
  final bar = buatBarContoh(kode);
  final tutup = bar[bar.length - 1 - umur].close;
  double kali(double x) => (tutup * x).roundToDouble();
  return SwingAnalisa(
    id: id,
    ticker: kode,
    tanggal: _hari(umur),
    arah: arah,
    levelBatal: levelBatal,
    menggantikanId: menggantikanId,
    zonaBawah: kali(0.98),
    zonaAtas: kali(1.0),
    sl: kali(0.94),
    tp1: kali(1.06),
    tp2: kali(1.12),
    keyakinan: 3,
    argumen: [ArgumenSwing(SumberArgumen.teknikal, 'Argumen $id')],
    syaratBatal: 'Syarat batal $id',
  );
}

SwingStatus _status(
  SwingAnalisa a,
  StatusSentuh s, {
  bool mendekati = false,
  DateTime? batalTanggal,
  DateTime? gapTanggal,
  String? gapKeterangan,
  String? catatan,
}) => SwingStatus(
  swingId: a.id!,
  ticker: a.ticker,
  tanggalAcuan: a.tanggal,
  status: s,
  entryTanggal: s == StatusSentuh.entryTersentuh ? _hari(1) : null,
  batalTanggal: batalTanggal,
  gapTanggal: gapTanggal,
  gapKeterangan: gapKeterangan,
  catatan: catatan,
  mendekatiLevel: mendekati,
  dievaluasiPada: DateTime.utc(2026, 11, 17, 14, 30),
);

final _bbca = _analisa('a1', 'BBCA', 7);
final _bbcaLama = _analisa('a0', 'BBCA', 30, arah: ArahSwing.turun);
final _cuan = _analisa('c1', 'CUAN', 6, arah: ArahSwing.turun, levelBatal: 330);
final _dooh = _analisa('d1', 'DOOH', 5, arah: null);
final _mmixLama = _analisa('m0', 'MMIX', 20);
final _mmix = _analisa('m1', 'MMIX', 4, menggantikanId: 'm0');

final _semua = [_mmix, _dooh, _cuan, _bbca, _mmixLama, _bbcaLama];

final _statusSemua = [
  _status(
    _bbca,
    StatusSentuh.entryTersentuh,
    mendekati: true,
    gapTanggal: _hari(2),
    gapKeterangan: SwingStatus.gapBukaDiAtasTp1,
    catatan: 'Catatan server contoh',
  ),
  _status(_bbcaLama, StatusSentuh.kedaluwarsa),
  _status(_cuan, StatusSentuh.batalSebelumEntry, batalTanggal: _hari(2)),
  _status(_mmix, StatusSentuh.menungguEntry),
  _status(_mmixLama, StatusSentuh.terlewat),
];

class _Swing implements SwingRepository {
  _Swing({this.galatStatus = false, this.analisa});

  final bool galatStatus;
  final List<SwingAnalisa>? analisa;

  @override
  Future<List<SwingAnalisa>> semua({int batas = 200}) async =>
      analisa ?? _semua;

  @override
  Future<List<SwingStatus>> statusSemua() async =>
      galatStatus ? throw StateError('status') : _statusSemua;
}

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

Future<void> _pasang(
  WidgetTester tester, {
  bool galatStatus = false,
  Size ukuran = const Size(412, 6000),
  double skala = 1,
  List<SwingAnalisa>? analisa,
}) => pasangSeluler(
  tester,
  ukuran: ukuran,
  skalaTeks: skala,
  overrides: [
    swingRepositoryProvider.overrideWithValue(
      _Swing(galatStatus: galatStatus, analisa: analisa),
    ),
  ],
);

Future<void> _ke(WidgetTester tester, String lokasi) async {
  _wadah(tester).read(routerSelulerProvider).go(lokasi);
  await tester.pumpAndSettle();
}

void _tanpaKontrolUbah() {
  expect(find.byType(TextField), findsNothing);
  expect(find.byType(EditableText), findsNothing);
  expect(find.byType(Slider), findsNothing);
  expect(find.textContaining('Salin'), findsNothing);
  expect(find.textContaining('Minta analisa'), findsNothing);
}

void main() {
  test('sembilan status punya teks tag berbeda; tak dikenal jadi "-"', () {
    final teks = [
      for (final s in StatusSentuh.values)
        if (s != StatusSentuh.tidakDikenal)
          teksTagStatus(StatusSwingAda(_status(_bbca, s))),
    ];
    expect(teks, hasLength(9));
    expect(teks.toSet(), hasLength(9));
    expect(teks, isNot(contains('-')));
    for (final db in [null, 'status_baru']) {
      expect(
        teksTagStatus(
          StatusSwingAda(_status(_bbca, StatusSentuh.dariTeks(db))),
        ),
        '-',
      );
    }
    expect(teksTagStatus(const StatusSwingBelum()), 'Belum dievaluasi');
    expect(teksTagStatus(const StatusSwingGalat()), isNot('Belum dievaluasi'));
  });

  test('sebab batal ikut di tag bila diminta', () {
    final s = _status(
      _cuan,
      StatusSentuh.batalSebelumEntry,
      batalTanggal: _hari(2),
    );
    expect(teksTagStatus(StatusSwingAda(s), levelBatal: 330), 'Batal · < 330');
  });

  group('susunDaftarAnalisa', () {
    final urut = urutkanSwing(_semua);

    test('antrean menyingkirkan analisa yang sudah punya pengganti', () {
      final d = susunDaftarAnalisa(urut, status: _statusSemua);
      expect([for (final b in d.perlu) b.analisa.id], ['c1', 'a0']);
      expect(d.perlu.last.terbaru, isFalse);
      expect([for (final b in d.berjalan) b.analisa.id], ['m1', 'a1']);
      expect([for (final b in d.lainnya) b.analisa.id], ['d1']);
      expect(d.saham, 4);
      // Hanya dari kolom server, bukan dihitung dari harga.
      expect(d.mendekati, 1);
    });

    test('status belum atau gagal dibaca: jumlah null, bukan 0', () {
      for (final d in [
        susunDaftarAnalisa(urut, status: null),
        susunDaftarAnalisa(urut, status: null, galat: true),
      ]) {
        expect(d.statusTerbaca, isFalse);
        expect(d.mendekati, isNull);
        expect(d.perlu, isEmpty);
        expect(d.berjalan, isEmpty);
        expect(d.lainnya, hasLength(4));
      }
    });
  });

  test('tangga level menjaga urutan harga dan level yang berdekatan', () {
    const l = RencanaLevel(
      zonaBawah: 100,
      zonaAtas: 101,
      sl: 99,
      tp1: 102,
      tp2: 150,
    );
    for (final harga in [90.0, 99.5, 101.5, 102.0, 120.0, 170.0]) {
      final p = posisiTangga(l, harga: harga, tinggi: 380, jarak: 52);
      final [tp2, tp1, zona, sl] = p.baris;
      expect(tp1 - tp2, greaterThanOrEqualTo(51.9));
      expect(zona - tp1, greaterThanOrEqualTo(51.9));
      expect(sl - zona, greaterThanOrEqualTo(51.9));
      if (harga > 150) expect(p.harga, lessThan(tp2));
      if (harga > 102 && harga < 150) {
        expect(p.harga, allOf(greaterThan(tp2), lessThan(tp1)));
      }
      if (harga < 99) expect(p.harga, greaterThan(sl));
    }
  });

  testWidgets('daftar: bagian, tag, dan tanpa tombol salin', (tester) async {
    await _pasang(tester);
    await _ke(tester, '/analisa');

    expect(find.text('Perlu keputusan'), findsNWidgets(2));
    expect(find.text('Berjalan'), findsOneWidget);
    expect(find.text('Belum dievaluasi'), findsWidgets);
    expect(find.text('Batal'), findsOneWidget);
    expect(find.text('Kedaluwarsa'), findsOneWidget);
    expect(find.text('Entry'), findsWidgets);
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text('Terlewat'), findsNothing);
    expect(find.textContaining('Tutup di bawah 330'), findsNothing);
    expect(find.textContaining('Penutupan di bawah 330'), findsOneWidget);
    expect(find.textContaining('bukan yang terbaru'), findsOneWidget);
    expect(find.textContaining('% lagi ke'), findsOneWidget);
    expect(find.textContaining('Dievaluasi'), findsOneWidget);
    expect(find.bySemanticsLabel('Segmen Jurnal'), findsOneWidget);
    _tanpaKontrolUbah();
  });

  testWidgets('ketuk baris membuka Rincian saham itu, saham dipakai bersama', (
    tester,
  ) async {
    await _pasang(tester);
    await _ke(tester, '/analisa');
    await tester.tap(find.text('CUAN'));
    await tester.pumpAndSettle();

    expect(find.byType(LayarRincianHp), findsOneWidget);
    expect(find.text('Argumen c1'), findsOneWidget);
    expect(find.text('Syarat batal c1'), findsOneWidget);
    expect(_wadah(tester).read(sahamTerpilihProvider), 'CUAN');
  });

  testWidgets('?kode= membuka saham yang benar; Rincian hanya baca', (
    tester,
  ) async {
    await _pasang(tester);
    await _ke(tester, '/analisa?kode=BBCA');

    expect(find.text('Argumen a1'), findsOneWidget);
    expect(find.text('Keputusan Claude'), findsOneWidget);
    expect(find.text('Up trend'), findsWidgets);
    expect(find.text('3/5'), findsOneWidget);
    expect(find.textContaining('menilai rencana'), findsOneWidget);
    expect(find.text('7 hari bursa'), findsOneWidget);
    expect(find.textContaining('sejak analisa ('), findsOneWidget);
    expect(find.text('Baca saja'), findsOneWidget);
    expect(find.text('R : R ke TP1'), findsOneWidget);
    expect(find.textContaining('Mendekati '), findsOneWidget);
    expect(find.textContaining('buka di atas TP1'), findsOneWidget);
    expect(find.text('Catatan: Catatan server contoh'), findsOneWidget);
    expect(find.text('Chart swing'), findsOneWidget);
    expect(find.text('Dasar argumen'), findsOneWidget);
    expect(find.text('Batal bila'), findsOneWidget);
    expect(find.text('Pemeriksaan data'), findsOneWidget);
    expect(find.textContaining('tidak bisa disalin'), findsNothing);
    expect(find.text('Hasil dan riwayat BBCA'), findsOneWidget);
    // Hasil belum tercatat: tidak ada yang dihitung sebagai selesai.
    expect(find.text('Belum ada hasil selesai.'), findsOneWidget);
    expect(find.text('Kedaluwarsa'), findsOneWidget);
    _tanpaKontrolUbah();
  });

  testWidgets('Rincian: keterangan hasil v2 menyebut berita', (tester) async {
    await _pasang(
      tester,
      analisa: [
        SwingAnalisa(
          id: 'v2',
          ticker: 'BBCA',
          tanggal: _hari(7),
          syaratBatal: 'Syarat batal v2',
          ruleVersion: 'swing-claude-cli-v2',
        ),
      ],
    );
    await _ke(tester, '/analisa?kode=BBCA');

    expect(find.textContaining('berita hanya sebagai konteks'), findsOneWidget);
    expect(find.textContaining('berita tidak dipakai'), findsNothing);
  });

  testWidgets('pemeriksaan data bisa ditutup dan dibuka', (tester) async {
    await _pasang(tester);
    await _ke(tester, '/analisa?kode=BBCA');
    expect(find.textContaining('Status swing:'), findsOneWidget);
    await tester.tap(find.text('Pemeriksaan data'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Status swing:'), findsNothing);
  });

  testWidgets('pemeriksaan data HP: berita dari data nyata, fundamental '
      'tidak dipakai', (tester) async {
    await _pasang(tester);
    await _ke(tester, '/analisa?kode=BBCA');

    expect(find.textContaining('Berita'), findsWidgets);
    expect(find.textContaining('dimatikan · dilewati'), findsNothing);
    expect(find.textContaining('ditunda'), findsNothing);
    expect(find.textContaining('tidak dipakai'), findsWidgets);
  });

  testWidgets('status gagal dibaca tampil sebagai galat', (tester) async {
    await _pasang(tester, galatStatus: true);
    await _ke(tester, '/analisa');
    expect(find.text('Status gagal dibaca'), findsWidgets);
    expect(find.text('Belum dievaluasi'), findsNothing);

    await _ke(tester, '/analisa?kode=BBCA');
    expect(
      find.text('Status sentuhan tidak bisa dibaca saat ini.'),
      findsOneWidget,
    );
    expect(find.text('Belum dievaluasi'), findsNothing);
  });

  testWidgets('tanpa baris status: "Belum dievaluasi" dan arah "-"', (
    tester,
  ) async {
    await _pasang(tester);
    await _ke(tester, '/analisa?kode=DOOH');
    expect(find.text('Belum dievaluasi.'), findsOneWidget);
    expect(find.text('Arah -'), findsWidgets);
  });

  testWidgets('saham tanpa analisa dan IHSG punya keadaan sendiri', (
    tester,
  ) async {
    await _pasang(tester);
    await _ke(tester, '/analisa?kode=BBRI');
    expect(find.text('Belum ada analisa'), findsOneWidget);

    _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('^JKSE');
    await tester.pumpAndSettle();
    expect(find.text('Hanya untuk saham'), findsOneWidget);
  });

  testWidgets('kembali dari Rincian ke daftar, lalu ke IHSG', (tester) async {
    await _pasang(tester);
    await _ke(tester, '/analisa?kode=BBCA');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LayarRincianHp), findsNothing);
    expect(find.text('Berjalan'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      _wadah(tester)
          .read(routerSelulerProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path,
      '/ihsg',
    );
  });

  testWidgets('tombol kembali di kepala Rincian ke daftar', (tester) async {
    await _pasang(tester);
    await _ke(tester, '/analisa?kode=BBCA');
    await tester.tap(find.bySemanticsLabel('Kembali ke Analisa'));
    await tester.pumpAndSettle();
    expect(find.text('Berjalan'), findsOneWidget);
  });

  testWidgets('strip swing di Detail membuka Rincian, juga sesudah ganti', (
    tester,
  ) async {
    await _pasang(tester);
    // Rincian BBCA pernah dibuka, lalu saham diganti di Detail.
    await _ke(tester, '/analisa?kode=BBCA');
    await _ke(tester, '/detail');
    _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('CUAN');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(StripSwing));
    await tester.pumpAndSettle();
    expect(find.text('Argumen c1'), findsOneWidget);

    await _ke(tester, '/detail');
    _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('BBCA');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(StripSwing));
    await tester.pumpAndSettle();
    expect(find.text('Argumen a1'), findsOneWidget);
  });

  for (final skala in [1.0, 2.0]) {
    testWidgets('daftar dan Rincian muat di 360 dp, teks ${skala}x', (
      tester,
    ) async {
      await _pasang(tester, ukuran: const Size(360, 9000), skala: skala);
      await _ke(tester, '/analisa');
      expect(tester.takeException(), isNull);
      await _ke(tester, '/analisa?kode=BBCA');
      expect(tester.takeException(), isNull);
    });
  }
}
