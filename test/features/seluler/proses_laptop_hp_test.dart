/// G12 (AL1 sampai AL5, AL7 sampai AL12): tombol server dan laptop di Detail,
/// kartu progres analisa di laptop.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/data/models/permintaan_analisa.dart';
import 'package:zystock/data/models/permintaan_laptop.dart';
import 'package:zystock/data/repositories/permintaan_analisa_repository.dart';
import 'package:zystock/data/repositories/permintaan_laptop_repository.dart';
import 'package:zystock/features/seluler/data_laptop_hp.dart';
import 'package:zystock/features/seluler/data_permintaan_hp.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';

import 'pasang_seluler.dart';

class _Server implements PermintaanAnalisaRepository {
  _Server([List<PermintaanAnalisa>? awal]) : baris = [...?awal];

  List<PermintaanAnalisa> baris;

  @override
  Future<List<PermintaanAnalisa>> terbaru(DateTime sejak) async => [...baris];

  @override
  Future<String> kirim(String ticker) async => 'baru';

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

  @override
  Future<List<PermintaanLaptop>> terbaru(DateTime sejak) async {
    dibaca++;
    if (tabelBelumAda) throw Exception('relation does not exist');
    return [...baris];
  }

  @override
  Future<String> kirim(JenisLaptop jenis, {String? ticker}) async {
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

/// Detail BBCA. Gerak dimatikan supaya animasi berulang tidak menahan
/// pumpAndSettle.
Future<void> _buka(
  WidgetTester tester, {
  _Server? server,
  _Laptop? laptop,
  Size ukuran = const Size(412, 915),
  double skala = 1,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: [
      permintaanAnalisaRepositoryProvider.overrideWithValue(server),
      permintaanLaptopRepositoryProvider.overrideWithValue(laptop),
    ],
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)))
      .read(sahamTerpilihProvider.notifier)
      .pilih('BBCA');
  await tester.pumpAndSettle();
}

Future<void> _gulirKe(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await Scrollable.ensureVisible(tester.element(f), alignment: 0.3);
  await tester.pumpAndSettle();
}

/// Satu putaran pantau.
Future<void> _pantau(WidgetTester tester) async {
  await tester.pump(selangPantauLaptop);
  await tester.pump();
}

/// Fonta HP asli: tinggi tombol bergantung pada patahnya kata.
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

  testWidgets('dua tombol sebelahan 76 px; laptop adalah syarat (AL1, AL2)', (
    tester,
  ) async {
    final semantik = tester.ensureSemantics();
    await _buka(tester, server: _Server(), laptop: _Laptop());
    await _gulirKe(tester, find.byKey(_laptop));
    expect(find.text('Analisa ulang BBCA'), findsOneWidget);
    for (final t in ['Di server', '30 dtk–2 mnt', 'laptop menyala']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.textContaining('Analisa terakhir '), findsOneWidget);
    final s = tester.getRect(find.byKey(_server));
    final l = tester.getRect(find.byKey(_laptop));
    expect((s.height, l.height), (76, 76));
    expect((s.top, l.left - s.right), (l.top, 10));
    expect(find.bySemanticsLabel(RegExp('butuh laptop menyala')), findsOne);
    semantik.dispose();
  });

  testWidgets(
    'Di laptop langsung mengirim; kartu progres menggantikan tombol',
    (tester) async {
      final a = _Laptop();
      await _buka(tester, server: _Server(), laptop: a);
      await _gulirKe(tester, find.byKey(_laptop));
      await tester.tap(find.byKey(_laptop));
      await tester.pumpAndSettle();
      expect(a.dikirim, [(JenisLaptop.b, 'BBCA')]);
      expect(find.byKey(_server), findsNothing);
      expect(find.byKey(_laptop), findsNothing);
      expect(find.text('Menunggu laptop'), findsOneWidget);
      expect(find.text('Analisa baru BBCA'), findsOneWidget);
      expect(find.textContaining('tidak diambil dalam 12 jam'), findsOneWidget);
      expect(find.text('Batalkan'), findsOneWidget);
    },
  );

  testWidgets('Di server membuka lembar konfirmasi dulu (AL3)', (tester) async {
    await _buka(tester, server: _Server(), laptop: _Laptop());
    await _gulirKe(tester, find.byKey(_server));
    await tester.tap(find.byKey(_server));
    await tester.pumpAndSettle();
    expect(find.text('Kirim permintaan'), findsOneWidget);
  });

  testWidgets('tiap status dan tahap; batalkan hanya saat antre (AL5, AL8)', (
    tester,
  ) async {
    final a = _Laptop([_l(StatusLaptop.antre)]);
    await _buka(tester, server: _Server(), laptop: a);
    await _gulirKe(tester, find.text('Menunggu laptop'));
    for (final (tahap, judul, catatan) in [
      (null, 'Mengambil data', 'Laptop tetap mengerjakan'),
      (TahapLaptop.ambilData, 'Mengambil data', 'Laptop tetap mengerjakan'),
      (TahapLaptop.analisa, 'Claude sedang menganalisa', 'pindah halaman'),
      (TahapLaptop.periksa, 'Memeriksa hasil', 'tidak lolos pemeriksaan'),
      (TahapLaptop.simpan, 'Memeriksa hasil', 'tidak lolos pemeriksaan'),
    ]) {
      a.baris = [_l(StatusLaptop.berjalan, tahap: tahap)];
      await _pantau(tester);
      expect(find.text(judul), findsWidgets, reason: '$tahap');
      expect(find.textContaining(catatan), findsOneWidget, reason: '$tahap');
      expect(find.text('Batalkan'), findsNothing);
    }
  });

  testWidgets('laporan terlambat tidak memundurkan tahap', (tester) async {
    final a = _Laptop([_l(StatusLaptop.berjalan, tahap: TahapLaptop.periksa)]);
    await _buka(tester, server: _Server(), laptop: a);
    await _gulirKe(tester, find.text('Memeriksa hasil'));
    a.baris = [_l(StatusLaptop.berjalan, tahap: TahapLaptop.ambilData)];
    await _pantau(tester);
    expect(find.text('Memeriksa hasil'), findsOneWidget);
  });

  testWidgets('"Selesai" 1,5 detik, tidak muncul lagi saat dibuka ulang', (
    tester,
  ) async {
    final a = _Laptop([_l(StatusLaptop.berjalan)]);
    await _buka(tester, server: _Server(), laptop: a);
    await _gulirKe(tester, find.text('Analisa baru BBCA'));
    a.baris = [_l(StatusLaptop.selesai)];
    await tester.pump(selangPantauLaptop);
    await tester.pump();
    expect(find.text('Hasilnya tampil di bawah.'), findsOneWidget);
    expect(find.byKey(_laptop), findsNothing);
    await tester.pump(const Duration(milliseconds: 1400));
    expect(find.text('Hasilnya tampil di bawah.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.text('Hasilnya tampil di bawah.'), findsNothing);
    await _gulirKe(tester, find.byKey(_laptop));
  });

  testWidgets('sudah selesai saat dibuka: tidak ada kartu "Selesai"', (
    tester,
  ) async {
    await _buka(
      tester,
      server: _Server(),
      laptop: _Laptop([_l(StatusLaptop.selesai)]),
    );
    await _gulirKe(tester, find.byKey(_laptop));
    expect(find.text('Hasilnya tampil di bawah.'), findsNothing);
  });

  testWidgets('gagal: alasan dan "Coba lagi" lewat laptop (AL9)', (
    tester,
  ) async {
    final a = _Laptop([_l(StatusLaptop.gagal, alasan: 'hasil ditolak')]);
    await _buka(tester, server: _Server(), laptop: a);
    await _gulirKe(tester, find.text('Coba lagi'));
    expect(find.text('Laptop tidak menyelesaikan analisa'), findsOneWidget);
    expect(find.text('Alasan: hasil ditolak.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(a.dikirim, [(JenisLaptop.b, 'BBCA')]);
    expect(find.text('Menunggu laptop'), findsOneWidget);
  });

  testWidgets('kedaluwarsa dan batal memakai teks lama', (tester) async {
    await _buka(
      tester,
      server: _Server(),
      laptop: _Laptop([_l(StatusLaptop.batal)]),
    );
    await _gulirKe(
      tester,
      find.text('Tidak ada yang dijalankan atau disimpan.'),
    );
    expect(find.text('Dibatalkan'), findsOneWidget);
  });

  testWidgets('kuota server habis: laptop tetap bisa (AL4)', (tester) async {
    final server = _Server([
      for (var i = 0; i < batasHarianAnalisa; i++)
        _s(StatusPermintaan.selesai, id: 's$i'),
    ]);
    final a = _Laptop();
    await _buka(tester, server: server, laptop: a);
    await _gulirKe(tester, find.byKey(_server));
    expect(find.text('kuota habis'), findsOneWidget);
    expect(
      find.text(
        '5 dari 5 analisa server hari ini terpakai. '
        'Dibuka lagi besok 00.00 WIB.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(_server));
    await tester.pumpAndSettle();
    expect(find.text('Kirim permintaan'), findsNothing);
    await tester.tap(find.byKey(_laptop));
    await tester.pumpAndSettle();
    expect(a.dikirim, hasLength(1));
  });

  testWidgets('tabel antrean laptop belum ada: jalur server tetap jalan', (
    tester,
  ) async {
    await _buka(
      tester,
      server: _Server(),
      laptop: _Laptop()..tabelBelumAda = true,
    );
    await _gulirKe(tester, find.byKey(_server));
    await tester.tap(find.byKey(_server));
    await tester.pumpAndSettle();
    expect(find.text('Kirim permintaan'), findsOneWidget);
  });

  testWidgets('batal kalah cepat dari laptop: status asli yang tampil', (
    tester,
  ) async {
    final a = _Laptop([_l(StatusLaptop.antre)])..kalahCepat = true;
    await _buka(tester, server: _Server(), laptop: a);
    await _gulirKe(tester, find.text('Batalkan'));
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();
    expect(find.text('Dibatalkan'), findsNothing);
    expect(find.text('Mengambil data'), findsWidgets);
  });

  testWidgets('dua jalur aktif untuk saham yang sama: dua kartu', (
    tester,
  ) async {
    await _buka(
      tester,
      server: _Server([_s(StatusPermintaan.antre)]),
      laptop: _Laptop([_l(StatusLaptop.antre)]),
    );
    await _gulirKe(tester, find.text('Menunggu antrean'));
    await _gulirKe(tester, find.text('Menunggu laptop'));
    expect(find.byKey(_server), findsNothing);
    expect(find.byKey(_laptop), findsNothing);
  });

  testWidgets('di latar antrean tidak dibaca (AL12)', (tester) async {
    final a = _Laptop([_l(StatusLaptop.antre)]);
    await _buka(tester, server: _Server(), laptop: a);
    await _gulirKe(tester, find.text('Menunggu laptop'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final dibaca = a.dibaca;
    for (var i = 0; i < 4; i++) {
      await tester.pump(selangPantauLaptop);
    }
    expect(a.dibaca, dibaca);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await _pantau(tester);
    expect(a.dibaca, greaterThan(dibaca));
  });

  testWidgets('teks 200% di 360 dp tanpa luapan', (tester) async {
    final a = _Laptop();
    await _buka(
      tester,
      server: _Server(),
      laptop: a,
      ukuran: const Size(360, 740),
      skala: 2,
    );
    await _gulirKe(tester, find.byKey(_laptop));
    await tester.tap(find.byKey(_laptop));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
