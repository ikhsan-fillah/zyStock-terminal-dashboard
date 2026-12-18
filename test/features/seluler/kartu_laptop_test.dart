/// Kartu "analisa di laptop" di HP (PUTUSAN Ikhsan 18 Des 2026): antrean versi
/// B dan naik tinggi, status, batal, dan "-" untuk nilai yang tidak ada.
library;

import 'package:flutter/material.dart';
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
    baris.insert(0, _p(jenis, StatusLaptop.antre, ticker: ticker, id: 'baru'));
    return 'baru';
  }

  @override
  Future<bool> batalkan(String id) async {
    dibatalkan.add(id);
    baris = [
      for (final p in baris)
        p.id == id
            ? _p(p.jenis, StatusLaptop.batal, ticker: p.ticker, id: id)
            : p,
    ];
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
  JenisLaptop jenis,
  StatusLaptop status, {
  String? ticker,
  String id = 'a',
  TahapLaptop? tahap,
  String? kemajuan,
  String? alasan,
  int? lolos,
  int? simpan,
}) => PermintaanLaptop(
  id: id,
  jenis: jenis,
  status: status,
  dibuat: DateTime.now(),
  ticker: ticker,
  tahap: tahap,
  kemajuan: kemajuan,
  alasan: alasan,
  jumlahLolos: lolos,
  jumlahTersimpan: simpan,
);

Future<void> _pasang(
  WidgetTester tester,
  _Antrean? antrean,
  KartuLaptopHp kartu,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        permintaanLaptopRepositoryProvider.overrideWithValue(antrean),
      ],
      child: MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: kartu)),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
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

  testWidgets('tanpa repositori (mode contoh) kartu tidak tampil', (
    tester,
  ) async {
    await _pasang(
      tester,
      null,
      const KartuLaptopHp(jenis: JenisLaptop.b, kode: 'BBCA'),
    );
    expect(find.textContaining('laptop'), findsNothing);
  });

  testWidgets('versi B: antrekan lalu batalkan', (tester) async {
    final a = _Antrean();
    await _pasang(
      tester,
      a,
      const KartuLaptopHp(jenis: JenisLaptop.b, kode: 'BBCA'),
    );
    expect(find.text('Analisa versi B di laptop'), findsOneWidget);
    await tester.tap(find.text('Antrekan ke laptop'));
    await tester.pump();
    await tester.pump();
    expect(a.dikirim, [(JenisLaptop.b, 'BBCA')]);
    expect(find.text('Antre di laptop'), findsOneWidget);

    await tester.tap(find.text('Batalkan'));
    await tester.pump();
    await tester.pump();
    expect(a.dibatalkan, ['baru']);
    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.text('Antrekan lagi'), findsOneWidget);
  });

  testWidgets('galat server tampil apa adanya dan tidak ada yang antre', (
    tester,
  ) async {
    final a = _Antrean()
      ..galat = const KirimLaptopGagal('Batas harian sudah tercapai.');
    await _pasang(tester, a, const KartuLaptopHp(jenis: JenisLaptop.naik));
    await tester.tap(find.text('Antrekan ke laptop'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Batas harian sudah tercapai.'), findsOneWidget);
    expect(a.baris, isEmpty);
  });

  testWidgets('berjalan tanpa tahap dan kemajuan: "-", tombol nonaktif', (
    tester,
  ) async {
    final a = _Antrean([
      _p(JenisLaptop.b, StatusLaptop.berjalan, ticker: 'BBCA'),
    ]);
    await _pasang(
      tester,
      a,
      const KartuLaptopHp(jenis: JenisLaptop.b, kode: 'BBCA'),
    );
    expect(find.text('Berjalan di laptop'), findsOneWidget);
    expect(find.textContaining('Tahap: -. Kemajuan: -.'), findsOneWidget);
    expect(find.text('Batalkan'), findsNothing);
    expect(find.text('Sedang berjalan di laptop'), findsOneWidget);
  });

  testWidgets('naik menunggu pilihan: jumlah belum ada tampil "-"', (
    tester,
  ) async {
    final a = _Antrean([_p(JenisLaptop.naik, StatusLaptop.menungguPilihan)]);
    await _pasang(tester, a, const KartuLaptopHp(jenis: JenisLaptop.naik));
    expect(find.text('Menunggu pilihan di laptop'), findsOneWidget);
    expect(find.textContaining('Hasil lolos: -.'), findsOneWidget);
    expect(find.text('Batalkan'), findsOneWidget);
  });

  testWidgets('naik selesai: 0 sungguhan ditulis 0, bukan "-"', (tester) async {
    final a = _Antrean([
      _p(JenisLaptop.naik, StatusLaptop.selesai, lolos: 3, simpan: 0),
    ]);
    await _pasang(tester, a, const KartuLaptopHp(jenis: JenisLaptop.naik));
    expect(find.text('Hasil lolos: 3, disimpan: 0.'), findsOneWidget);
  });

  testWidgets('permintaan saham lain tidak muncul di kartu versi B', (
    tester,
  ) async {
    final a = _Antrean([
      _p(JenisLaptop.b, StatusLaptop.berjalan, ticker: 'TLKM'),
    ]);
    await _pasang(
      tester,
      a,
      const KartuLaptopHp(jenis: JenisLaptop.b, kode: 'BBCA'),
    );
    expect(find.text('Berjalan di laptop'), findsNothing);
    expect(find.text('Antrekan ke laptop'), findsOneWidget);
  });
}
