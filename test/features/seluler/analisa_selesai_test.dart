/// Sesudah permintaan analisa berakhir: teks gagal, biaya, notifikasi, lembar
/// konfirmasi, kartu hasil, dan tanda "Baru".
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/seluler/analisa_otomatis.dart';
import 'package:zystock/data/models/permintaan_analisa.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/permintaan_analisa_repository.dart';
import 'package:zystock/data/repositories/swing_repository_contoh.dart';
import 'package:zystock/data/seluler/pantau_analisa.dart';
import 'package:zystock/data/seluler/pemeriksa_malam.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/pengirim_notifikasi.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/seluler/data_permintaan_hp.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/lembar_minta_analisa_hp.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';
import 'tiruan_notifikasi.dart';

class _Antrean implements PermintaanAnalisaRepository {
  _Antrean([List<PermintaanAnalisa>? awal]) : baris = [...?awal];

  List<PermintaanAnalisa> baris;

  @override
  Future<List<PermintaanAnalisa>> terbaru(DateTime sejak) async => [...baris];

  @override
  Future<String> kirim(String ticker) async {
    baris.insert(0, _p(ticker, StatusPermintaan.antre, id: 'baru'));
    return 'baru';
  }

  @override
  Future<void> batalkan(String id) async {}
}

PermintaanAnalisa _p(
  String ticker,
  StatusPermintaan status, {
  String id = 'a',
  String? alasan,
  String? analisaId,
  bool tanpaKuota = false,
  int? tokenInput,
  int? tokenOutput,
  DateTime? dibuat,
}) => PermintaanAnalisa(
  id: id,
  ticker: ticker,
  status: status,
  dibuat: dibuat ?? DateTime.now(),
  alasan: alasan,
  analisaId: analisaId,
  tanpaKuota: tanpaKuota,
  tokenInput: tokenInput,
  tokenOutput: tokenOutput,
  durasiMs: status == StatusPermintaan.selesai ? 28000 : null,
);

Future<PengaturanSeluler> _simpanan() {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  return PengaturanSeluler.buka();
}

typedef _Rig = ({
  PengaturanSeluler pengaturan,
  PengirimTiruan pengirim,
  PenjadwalTiruan penjadwal,
});

/// Detail BBCA dengan antrean dan notifikasi tiruan.
Future<_Rig> _bukaDetail(
  WidgetTester tester,
  _Antrean antrean, {
  List<String> ditunggu = const [],
  bool izin = false,
  double skala = 1,
}) async {
  final pengaturan = await _simpanan();
  for (final id in ditunggu) {
    await pengaturan.tungguAnalisa(id);
  }
  final pengirim = PengirimTiruan(izin: izin);
  final penjadwal = PenjadwalTiruan();
  await pasangSeluler(
    tester,
    ukuran: const Size(412, 915),
    skalaTeks: skala,
    overrides: [
      ...overridePenyimpanan(cache: null, pengaturan: pengaturan),
      permintaanAnalisaRepositoryProvider.overrideWithValue(antrean),
      pengirimNotifikasiProvider.overrideWithValue(pengirim),
      penjadwalLatarProvider.overrideWithValue(penjadwal),
    ],
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)))
      .read(sahamTerpilihProvider.notifier)
      .pilih('BBCA');
  await tester.pumpAndSettle();
  return (pengaturan: pengaturan, pengirim: pengirim, penjadwal: penjadwal);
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

// G12 (AL1): tombol minta kini tombol "Di server".
final Finder _tombolMinta = find.byKey(const Key('minta-server'));

Future<void> _bukaLembar(WidgetTester tester) async {
  await _gulirKe(tester, _tombolMinta);
  await tester.tap(_tombolMinta);
  await tester.pumpAndSettle();
}

Future<SwingAnalisa> _analisaBbca() async =>
    (await const SwingRepositoryContoh().semua()).firstWhere(
      (a) => a.ticker == 'BBCA',
    );

void main() {
  test('alasan server diterjemahkan, kuota disebut jujur', () {
    KeteranganGagal k(
      String alasan, {
      StatusPermintaan status = StatusPermintaan.gagal,
      bool tanpaKuota = false,
    }) => keteranganGagal(
      _p('BBCA', status, alasan: alasan, tanpaKuota: tanpaKuota),
    );

    final basi = k(
      'tidak ada bar pada hari bursa terakhir (2026-12-11)',
      status: StatusPermintaan.ditolak,
    );
    expect(basi.ringkas, 'harga basi');
    expect(basi.bisaUlang, isFalse);

    final tak = k('tidak lolos pemeriksaan: urutan level salah');
    expect(tak.tag, 'Tidak lolos');
    expect(tak.isi, contains('Satu kuota hari ini terpakai'));

    final putus = k('terputus di batas waktu', tanpaKuota: true);
    expect(putus.tag, 'Terputus');
    expect(putus.isi, contains('tidak berkurang'));
    expect(putus.bisaUlang, isTrue);
  });

  test('biaya hanya dihitung bila tarif dan token ada', () {
    final p = _p(
      'BBCA',
      StatusPermintaan.selesai,
      tokenInput: 10000,
      tokenOutput: 2000,
    );
    const tarif = (masuk: 50000, keluar: 250000);
    expect(biayaRp(p, null), isNull);
    expect(biayaRp(p, tarif), 1000);
    expect(teksBiaya(null), '-');
    expect(teksBiaya(0), 'Rp0');
    expect(teksBiaya(4460), '± Rp4.500');
    expect(perkiraanBiayaRp([p], tarif), 1000);
    expect(perkiraanBiayaRp(const [], tarif), isNull);
  });

  test('isi notifikasi dan tujuannya', () async {
    final a = await _analisaBbca();
    final t = teksNotifikasiAnalisa(
      _p('BBCA', StatusPermintaan.selesai),
      analisa: a,
      tutup: a.zonaAtas! + 1000,
    );
    expect(t.judul, 'Analisa BBCA siap');
    expect(t.isi, contains('keyakinan ${a.keyakinan}/5'));
    expect(t.isi, contains('di bawah harga terakhir'));
    expect((tujuanDari('analisa:BBCA', null) as BukaAnalisa).kode, 'BBCA');
    expect(tujuanDari('analisa:../x', null), isNull);
  });

  test('hanya yang sudah berakhir diberitahukan, sekali', () async {
    final pengaturan = await _simpanan();
    for (final id in ['jalan', 'jadi', 'batal']) {
      await pengaturan.tungguAnalisa(id);
    }
    final pengirim = PengirimTiruan();
    Future<bool> kabari() => kabariAnalisa(
      daftar: [
        _p('AAAA', StatusPermintaan.berjalan, id: 'jalan'),
        _p('BBCA', StatusPermintaan.selesai, id: 'jadi'),
        _p('CCCC', StatusPermintaan.batal, id: 'batal'),
      ],
      pengaturan: pengaturan,
      notifikasi: pengirim,
      swing: const SwingRepositoryContoh(),
      harga: const HargaRepositoryContoh(),
    );

    expect(await kabari(), isFalse);
    expect(await kabari(), isFalse);
    expect(pengirim.analisaTerkirim.map((n) => n.kode), ['BBCA']);
    expect(pengaturan.analisaDitunggu, {'jalan'});
  });

  test('tugas latar: tunda, atau lupakan bila sudah keluar', () async {
    final pengaturan = await _simpanan();
    Future<bool> pantau(SesiLatar sesi) => pantauAnalisaLatar(
      pengaturan: pengaturan,
      notifikasi: PengirimTiruan(),
      bukaSesi: () async => sesi,
      sekarang: DateTime.now(),
    );

    expect(await pantau(const SesiTertunda()), isTrue);
    await pengaturan.tungguAnalisa('a');
    expect(await pantau(const SesiTertunda()), isFalse);
    expect(await pantau(const SesiTidakAda()), isTrue);
    expect(pengaturan.analisaDitunggu, isEmpty);
  });

  testWidgets('lembar: data, biaya "-", izin diminta, lalu dipantau', (
    tester,
  ) async {
    final rig = await _bukaDetail(tester, _Antrean());
    await _bukaLembar(tester);
    for (final teks in [
      'Harga Yahoo',
      'Skor ML model aktif',
      'Broker summary',
      'Beri tahu saat selesai',
      'Salin kalimat saja, cara lama',
    ]) {
      expect(find.text(teks), findsOneWidget, reason: teks);
    }
    expect(find.text('-'), findsWidgets); // biaya: tarif belum diisi
    await tester.ensureVisible(find.text('Kirim permintaan'));
    await tester.tap(find.text('Kirim permintaan'));
    await tester.pumpAndSettle();
    expect(rig.pengirim.dimintaIzin, 1);
    expect(rig.pengaturan.analisaDitunggu, {'baru'});
    expect(rig.penjadwal.catatan, contains('pantau analisa'));
    expect(find.textContaining('notifikasi muncul'), findsOneWidget);
    // AL3: selama berjalan tombol minta hilang.
    expect(_tombolMinta, findsNothing);
  });

  testWidgets('saklar mati: tidak minta izin dan tidak dipantau', (
    tester,
  ) async {
    final rig = await _bukaDetail(tester, _Antrean());
    await _bukaLembar(tester);
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kirim permintaan'));
    await tester.tap(find.text('Kirim permintaan'));
    await tester.pumpAndSettle();
    expect(rig.pengirim.dimintaIzin, 0);
    expect(rig.pengaturan.analisaDitunggu, isEmpty);
    expect(rig.pengaturan.analisaBeriTahu, isFalse);
  });

  testWidgets('kuota habis: tombol kirim mati dan dijelaskan', (tester) async {
    await _bukaDetail(
      tester,
      _Antrean([
        for (var i = 0; i < batasHarianAnalisa; i++)
          _p('CUAN', StatusPermintaan.selesai, id: '$i'),
      ]),
    );
    // G12 (AL4): tombol "Di server" nonaktif, jadi lembarnya dibuka langsung
    // untuk memastikan penjagaannya tetap ada.
    unawaited(
      bukaLembarMinta(tester.element(find.byType(LayarDetailSeluler)), 'BBCA'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Cara lama (salin kalimat)'), findsOneWidget);
    final kirim = tester.widget<TombolPil>(
      find.byWidgetPredicate(
        (w) => w is TombolPil && w.label == 'Kirim permintaan',
      ),
    );
    expect(kirim.onTekan, isNull);
  });

  for (final skala in [1.0, 2.0]) {
    testWidgets('hasil: perbandingan, catatan, "Baru", skala $skala', (
      tester,
    ) async {
      final a = await _analisaBbca();
      final rig = await _bukaDetail(
        tester,
        _Antrean([_p('BBCA', StatusPermintaan.selesai, analisaId: a.id)]),
        ditunggu: ['a'],
        izin: true,
        skala: skala,
      );
      expect(rig.pengirim.analisaTerkirim.single.kode, 'BBCA');
      expect(rig.pengaturan.analisaDitunggu, isEmpty);
      await _gulirKe(tester, find.text('Baru'));
      await _gulirKe(tester, find.text('Catatan permintaan'));
      expect(find.textContaining('Dibanding analisa'), findsOneWidget);
      expect(find.text('R : R ke TP1'), findsOneWidget);
      await _gulirKe(tester, find.text('Buka rincian'));
      expect(tester.takeException(), isNull);
    });
  }
}
