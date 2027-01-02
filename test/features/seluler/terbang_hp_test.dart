/// G14 (TG1 sampai TG5): sesudah permintaan diterima, keping terbang dari
/// tombol ke tab Analisa.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/data/models/permintaan_analisa.dart';
import 'package:zystock/data/models/permintaan_laptop.dart';
import 'package:zystock/data/repositories/permintaan_analisa_repository.dart';
import 'package:zystock/data/repositories/permintaan_laptop_repository.dart';
import 'package:zystock/features/seluler/data_permintaan_hp.dart';
import 'package:zystock/features/seluler/data_laptop_hp.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/terbang_hp.dart';

import 'pasang_seluler.dart';

class _Server implements PermintaanAnalisaRepository {
  _Server([List<PermintaanAnalisa>? awal]) : baris = [...?awal];

  List<PermintaanAnalisa> baris;
  bool gagal = false;

  @override
  Future<List<PermintaanAnalisa>> terbaru(DateTime sejak) async => [...baris];

  @override
  Future<String> kirim(String ticker) async {
    if (gagal) throw const KirimGagal('Server menolak.');
    baris = [_s(StatusPermintaan.antre, id: 'baru'), ...baris];
    return 'baru';
  }

  @override
  Future<void> batalkan(String id) async {}
}

class _Laptop implements PermintaanLaptopRepository {
  _Laptop([List<PermintaanLaptop>? awal]) : baris = [...?awal];

  List<PermintaanLaptop> baris;
  final List<(JenisLaptop, String?)> dikirim = [];
  int dibaca = 0;
  bool tabelBelumAda = false;

  /// Laptop sudah mengambil lebih dulu: pembatalan mengubah 0 baris.
  bool kalahCepat = false;
  bool gagal = false;

  @override
  Future<List<PermintaanLaptop>> terbaru(DateTime sejak) async {
    dibaca++;
    if (tabelBelumAda) throw Exception('relation does not exist');
    return [...baris];
  }

  @override
  Future<String> kirim(JenisLaptop jenis, {String? ticker}) async {
    if (gagal) throw const KirimLaptopGagal('Laptop menolak.');
    dikirim.add((jenis, ticker));
    baris = [_l(StatusLaptop.antre, id: 'baru'), ...baris];
    return 'baru';
  }

  @override
  Future<bool> batalkan(String id) async {
    if (kalahCepat) {
      baris = [_l(StatusLaptop.berjalan, id: id)];
      return false;
    }
    baris = [_l(StatusLaptop.batal, id: id)];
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

PermintaanLaptop _l(
  StatusLaptop status, {
  String id = 'a',
  TahapLaptop? tahap,
  String? alasan,
}) => PermintaanLaptop(
  id: id,
  jenis: JenisLaptop.b,
  ticker: 'BBCA',
  status: status,
  dibuat: DateTime.now(),
  tahap: tahap,
  alasan: alasan,
);

PermintaanAnalisa _s(StatusPermintaan status, {String id = 's'}) =>
    PermintaanAnalisa(
      id: id,
      ticker: 'BBCA',
      status: status,
      dibuat: DateTime.now(),
    );

const _server = Key('minta-server');
const _laptop = Key('minta-laptop');
final _keping = find.byKey(kunciKeping);

final _getar = <JenisGetar>[];

/// Detail BBCA dengan gerak penuh.
Future<void> _buka(
  WidgetTester tester, {
  _Server? server,
  _Laptop? laptop,
  bool diam = false,
}) async {
  _getar.clear();
  if (diam) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  await pasangSeluler(
    tester,
    overrides: [
      permintaanAnalisaRepositoryProvider.overrideWithValue(server),
      permintaanLaptopRepositoryProvider.overrideWithValue(laptop),
      getarProvider.overrideWithValue(_getar.add),
    ],
  );
  await tester.tap(tombolTab('Detail'));
  await _jalan(tester);
  ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)))
      .read(sahamTerpilihProvider.notifier)
      .pilih('BBCA');
  await _jalan(tester);
}

/// Titik-titik kartu progres beranimasi terus, jadi tidak memakai
/// pumpAndSettle.
Future<void> _jalan(WidgetTester tester, [int kali = 20]) async {
  for (var i = 0; i < kali; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _ketuk(WidgetTester tester, Key kunci) async {
  await tester.scrollUntilVisible(
    find.byKey(kunci),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await Scrollable.ensureVisible(
    tester.element(find.byKey(kunci)),
    alignment: 0.3,
  );
  await _jalan(tester, 5);
  await tester.tap(find.byKey(kunci));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('laptop: keping terbang, lalu kartu dan getar tangkap', (
    tester,
  ) async {
    await _buka(tester, laptop: _Laptop());
    await _ketuk(tester, _laptop);
    expect(_keping, findsOneWidget);
    expect(find.text('Menunggu laptop'), findsNothing);
    expect(_getar, isNot(contains(JenisGetar.tangkap)));
    await _jalan(tester);
    expect(_keping, findsNothing);
    expect(find.text('Menunggu laptop'), findsOneWidget);
    expect(_getar.where((g) => g == JenisGetar.tangkap), hasLength(1));
  });

  testWidgets('kirim gagal tidak menerbangkan apa pun', (tester) async {
    await _buka(tester, laptop: _Laptop()..gagal = true);
    await _ketuk(tester, _laptop);
    expect(_keping, findsNothing);
    await _jalan(tester);
    expect(_keping, findsNothing);
    expect(find.text('Laptop menolak.'), findsOneWidget);
    expect(find.byKey(_laptop), findsOneWidget);
    expect(_getar, isNot(contains(JenisGetar.tangkap)));
  });

  testWidgets('server: terbang sesudah lembar tertutup', (tester) async {
    await _buka(tester, server: _Server());
    await _ketuk(tester, _server);
    await _jalan(tester);
    await tester.ensureVisible(find.text('Kirim permintaan'));
    await _jalan(tester, 3);
    await tester.tap(find.text('Kirim permintaan'));
    var terlihat = false;
    for (var i = 0; i < 40 && !terlihat; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      terlihat = _keping.evaluate().isNotEmpty;
    }
    expect(terlihat, isTrue);
    expect(find.text('Kirim permintaan'), findsNothing);
    await _jalan(tester);
    expect(_keping, findsNothing);
    expect(find.text('Menunggu antrean'), findsOneWidget);
  });

  testWidgets('server: lembar ditutup tanpa kirim, tombol tetap', (
    tester,
  ) async {
    await _buka(tester, server: _Server());
    await _ketuk(tester, _server);
    await _jalan(tester);
    await tester.tapAt(const Offset(10, 10));
    await _jalan(tester);
    expect(_keping, findsNothing);
    expect(find.byKey(_server), findsOneWidget);
  });

  for (final (nama, ganggu) in <(String, Future<void> Function(WidgetTester))>[
    ('pindah tab', (t) async => t.tap(tombolTab('IHSG'))),
    ('putar layar', (t) async => t.view.physicalSize = const Size(900, 420)),
    (
      'app ke latar',
      (t) async =>
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive),
    ),
  ]) {
    testWidgets('$nama di tengah jalan: tidak ada keping tertinggal', (
      tester,
    ) async {
      await _buka(tester, laptop: _Laptop());
      await _ketuk(tester, _laptop);
      expect(_keping, findsOneWidget);
      await ganggu(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_keping, findsNothing);
      // Keadaan akhir langsung tampil.
      expect(find.text('Menunggu laptop', skipOffstage: false), findsWidgets);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  }

  testWidgets('versi diam: tanpa keping, getar tangkap', (tester) async {
    await _buka(tester, laptop: _Laptop(), diam: true);
    await _ketuk(tester, _laptop);
    expect(_keping, findsNothing);
    expect(find.text('Menunggu laptop'), findsOneWidget);
    expect(_getar, contains(JenisGetar.tangkap));
  });

  testWidgets('tab Analisa menampilkan progres ringkas', (tester) async {
    await _buka(
      tester,
      server: _Server([_s(StatusPermintaan.antre)]),
      laptop: _Laptop([_l(StatusLaptop.berjalan, tahap: TahapLaptop.analisa)]),
      diam: true,
    );
    await tester.tap(tombolTab('Analisa'));
    await _jalan(tester);
    expect(find.byKey(const Key('ringkas-s')), findsOneWidget);
    expect(find.byKey(const Key('ringkas-a')), findsOneWidget);
    expect(find.text('Claude sedang menganalisa'), findsOneWidget);
  });

  test('getar sukses satu kali per permintaan', () {
    var n = 0;
    final g = GetarSelesai(() => n++);
    g.serap(aktif: [], selesai: ['lama']);
    expect(n, 0, reason: 'sudah selesai sebelum app dibuka');
    g.serap(aktif: ['a'], selesai: []);
    g.serap(aktif: [], selesai: ['a']);
    g.serap(aktif: [], selesai: ['a']);
    expect(n, 1);
  });

  testWidgets('permintaan yang selesai bergetar sukses sekali', (tester) async {
    final laptop = _Laptop([_l(StatusLaptop.berjalan)]);
    await _buka(tester, laptop: laptop, diam: true);
    laptop.baris = [_l(StatusLaptop.selesai)];
    await tester.pump(selangPantauLaptop);
    await _jalan(tester);
    expect(_getar.where((g) => g == JenisGetar.sukses), hasLength(1));
  });
}
