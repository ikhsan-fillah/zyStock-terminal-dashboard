/// G13 (AL6, AL8 sampai AL10): kartu "Analisa naik tinggi" di tab Analisa.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/permintaan_laptop.dart';
import 'package:zystock/data/repositories/permintaan_laptop_repository.dart';
import 'package:zystock/features/seluler/data_laptop_hp.dart';
import 'package:zystock/features/seluler/kartu_laptop_hp.dart';

class _Antrean implements PermintaanLaptopRepository {
  _Antrean([List<PermintaanLaptop>? awal]) : baris = [...?awal];

  List<PermintaanLaptop> baris;
  final List<(JenisLaptop, String?)> dikirim = [];
  final List<String> dibatalkan = [];
  KirimLaptopGagal? galat;

  @override
  Future<List<PermintaanLaptop>> terbaru(DateTime sejak) async => [...baris];

  @override
  Future<String> kirim(JenisLaptop jenis, {String? ticker}) async {
    final g = galat;
    if (g != null) throw g;
    dikirim.add((jenis, ticker));
    baris = [_p(StatusLaptop.antre, id: 'baru'), ...baris];
    return 'baru';
  }

  @override
  Future<bool> batalkan(String id) async {
    dibatalkan.add(id);
    baris = [_p(StatusLaptop.batal, id: id)];
    return true;
  }

  @override
  Future<bool> ambil(String id) async => true;

  @override
  Future<void> lapor(String id, {TahapLaptop? tahap, String? kemajuan}) async {}

  @override
  Future<void> tutup(
    String id,
    StatusLaptop status, {
    String? alasan,
    int? jumlahLolos,
    int? jumlahTersimpan,
  }) async {}
}

PermintaanLaptop _p(
  StatusLaptop status, {
  String id = 'a',
  TahapLaptop? tahap,
  String? kemajuan,
  String? alasan,
  int? lolos,
  int? simpan,
  Duration umur = Duration.zero,
}) => PermintaanLaptop(
  id: id,
  jenis: JenisLaptop.naik,
  status: status,
  dibuat: DateTime.now().subtract(umur),
  tahap: tahap,
  kemajuan: kemajuan,
  alasan: alasan,
  jumlahLolos: lolos,
  jumlahTersimpan: simpan,
);

Future<void> _pasang(
  WidgetTester tester,
  _Antrean? antrean, {
  double skala = 1,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = const Size(360, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        permintaanLaptopRepositoryProvider.overrideWithValue(antrean),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(skala)),
          child: child!,
        ),
        home: const Scaffold(body: SingleChildScrollView(child: KartuNaikHp())),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Future<void> _pantau(WidgetTester tester) async {
  await tester.pump(selangPantauLaptop);
  await tester.pump();
}

Future<void> _muatFonta(String keluarga) async {
  final bytes = await File('assets/fonts/seluler/$keluarga-Variable.ttf')
      .readAsBytes();
  await (FontLoader(
    keluarga,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

void main() {
  setUpAll(() async {
    await _muatFonta('PlusJakartaSans');
    await _muatFonta('BricolageGrotesque');
  });

  testWidgets('tanpa repositori (mode contoh) kartu tidak tampil', (
    tester,
  ) async {
    await _pasang(tester, null);
    expect(find.text('Analisa naik tinggi'), findsNothing);
  });

  testWidgets('Mulai mengantrekan; kartu progres menggantikan', (tester) async {
    final a = _Antrean();
    await _pasang(tester, a);
    expect(find.text('Dikerjakan di laptop, sampai 5 saham.'), findsOneWidget);
    await tester.tap(find.text('Mulai'));
    await tester.pump();
    await tester.pump();
    expect(a.dikirim, [(JenisLaptop.naik, null)]);
    expect(find.text('Mulai'), findsNothing);
    expect(find.text('Menunggu laptop'), findsOneWidget);
    expect(find.textContaining('tidak diambil dalam 12 jam'), findsOneWidget);
  });

  testWidgets('tabel AL6; Batalkan hanya di langkah 1 dan 3', (tester) async {
    final a = _Antrean([_p(StatusLaptop.antre)]);
    await _pasang(tester, a);
    expect(find.text('Menunggu laptop'), findsOneWidget);
    expect(find.text('Batalkan'), findsOneWidget);
    for (final (status, tahap, judul, batal) in [
      (
        StatusLaptop.berjalan,
        TahapLaptop.ambilData,
        'Mencari saham naik tinggi',
        false,
      ),
      (
        StatusLaptop.menungguPilihan,
        TahapLaptop.ambilData,
        'Pilih saham di laptop',
        true,
      ),
      (
        StatusLaptop.menungguPilihan,
        TahapLaptop.analisa,
        'Claude sedang menganalisa',
        false,
      ),
      (
        StatusLaptop.menungguPilihan,
        TahapLaptop.periksa,
        'Pilih hasil di laptop',
        false,
      ),
      (
        StatusLaptop.menungguPilihan,
        TahapLaptop.simpan,
        'Pilih hasil di laptop',
        false,
      ),
    ]) {
      a.baris = [_p(status, tahap: tahap)];
      await _pantau(tester);
      // "Pilih saham di laptop" juga nama langkahnya, jadi tampil dua kali
      // saat menjadi judul kartu dan sekali selain itu.
      expect(
        find.text(judul),
        judul == 'Pilih saham di laptop' ? findsNWidgets(2) : findsOneWidget,
        reason: '$status $tahap',
      );
      expect(
        find.text('Batalkan'),
        batal ? findsOneWidget : findsNothing,
        reason: '$status $tahap',
      );
    }
  });

  testWidgets('langkah pilih saham memakai jumlah kandidat dari laptop', (
    tester,
  ) async {
    final a = _Antrean([
      _p(
        StatusLaptop.menungguPilihan,
        kemajuan: '3 kandidat menunggu pilihan di laptop',
      ),
    ]);
    await _pasang(tester, a);
    expect(find.text('3 kandidat menunggu'), findsOneWidget);
    await tester.tap(find.text('Batalkan'));
    await tester.pump();
    await tester.pump();
    expect(a.dibatalkan, ['a']);
    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
  });

  testWidgets('selesai: 0 sungguhan ditulis 0, tanpa angka "-"', (
    tester,
  ) async {
    for (final (lolos, simpan, teks) in [
      (3, 2, '2 analisa baru disimpan, dari 3 yang lolos.'),
      (3, 0, '0 analisa baru disimpan, dari 3 yang lolos.'),
      (0, 0, '0 analisa baru disimpan, dari 0 yang lolos.'),
      (null, null, '- analisa baru disimpan, dari - yang lolos.'),
    ]) {
      await _pasang(
        tester,
        _Antrean([_p(StatusLaptop.selesai, lolos: lolos, simpan: simpan)]),
      );
      expect(find.text(teks), findsOneWidget, reason: teks);
      expect(find.text('Mulai'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('gagal "tidak ada kandidat" dan "Coba lagi"', (tester) async {
    final a = _Antrean([_p(StatusLaptop.gagal, alasan: 'tidak ada kandidat')]);
    await _pasang(tester, a);
    expect(find.text('Tidak ada kandidat'), findsOneWidget);
    expect(
      find.text(
        'Belum ada saham dengan Big akum. atau sinyal naik. '
        'Tidak ada yang disimpan.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    await tester.pump();
    expect(a.dikirim, [(JenisLaptop.naik, null)]);
  });

  testWidgets('gagal lain menampilkan alasan server', (tester) async {
    await _pasang(
      tester,
      _Antrean([_p(StatusLaptop.gagal, alasan: 'data tidak terbaca')]),
    );
    expect(find.text('Laptop tidak menyelesaikan analisa'), findsOneWidget);
    expect(find.text('Alasan: data tidak terbaca.'), findsOneWidget);
  });

  testWidgets('yang berakhir lebih dari sehari tidak tampil', (tester) async {
    await _pasang(
      tester,
      _Antrean([
        _p(StatusLaptop.gagal, alasan: 'x', umur: const Duration(days: 2)),
      ]),
    );
    expect(find.text('Gagal'), findsNothing);
    expect(find.text('Mulai'), findsOneWidget);
  });

  testWidgets('galat kirim tampil apa adanya', (tester) async {
    final a = _Antrean()
      ..galat = const KirimLaptopGagal('Batas harian sudah tercapai.');
    await _pasang(tester, a);
    await tester.tap(find.text('Mulai'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Batas harian sudah tercapai.'), findsOneWidget);
    expect(find.text('Menunggu laptop'), findsNothing);
  });

  testWidgets('teks 200% di 360 dp tanpa luapan', (tester) async {
    await _pasang(tester, _Antrean(), skala: 2);
    expect(tester.takeException(), isNull);
    await _pasang(
      tester,
      _Antrean([_p(StatusLaptop.menungguPilihan)]),
      skala: 2,
    );
    expect(tester.takeException(), isNull);
  });

  test('dariJson: jenis b tanpa saham dan status asing dibuang', () {
    final dasar = {
      'id': 'x',
      'jenis': 'b',
      'ticker': 'BBCA',
      'status': 'menunggu_pilihan',
      'dibuat': '2026-12-18T01:00:00Z',
    };
    expect(
      PermintaanLaptop.dariJson(dasar)?.status,
      StatusLaptop.menungguPilihan,
    );
    expect(PermintaanLaptop.dariJson({...dasar, 'ticker': null}), isNull);
    expect(PermintaanLaptop.dariJson({...dasar, 'status': 'aneh'}), isNull);
    // Kode saham masuk ke prompt Claude: hanya empat huruf besar.
    expect(PermintaanLaptop.dariJson({...dasar, 'ticker': 'bbca'}), isNull);
    expect(PermintaanLaptop.dariJson({...dasar, 'ticker': 'BBCA;x'}), isNull);
    final naik = PermintaanLaptop.dariJson({
      ...dasar,
      'jenis': 'naik',
      'ticker': null,
    });
    expect(naik?.ticker, isNull);
    expect(naik?.jumlahLolos, isNull);
    expect(naik?.aktif, isTrue);
  });
}
