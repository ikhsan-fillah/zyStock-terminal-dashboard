import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/core/seluler/donat_jurnal.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/swing/istilah_swing.dart';
import 'package:zystock/core/swing/jurnal/baris_jurnal.dart';
import 'package:zystock/core/swing/jurnal/grafik_jurnal.dart';
import 'package:zystock/core/swing/jurnal/ringkasan_jurnal.dart';
import 'package:zystock/core/swing/jurnal/saring_jurnal.dart';
import 'package:zystock/core/swing/jurnal/teks_jurnal.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/seluler/data_jurnal_hp.dart';
import 'package:zystock/features/seluler/donat_jurnal_hp.dart';
import 'package:zystock/features/seluler/grafik_jurnal_hp.dart';
import 'package:zystock/features/seluler/kelompok_jurnal_hp.dart';
import 'package:zystock/features/seluler/layar_jurnal_hp.dart';
import 'package:zystock/features/seluler/layar_rincian_hp.dart';
import 'package:zystock/features/seluler/ringkasan_jurnal_hp.dart';
import 'package:zystock/features/seluler/riwayat_jurnal_hp.dart';
import 'package:zystock/features/seluler/router_seluler.dart';
import 'package:zystock/features/swing/jurnal/data_jurnal.dart';
import 'package:zystock/features/swing/jurnal/format_jurnal.dart';
import 'package:zystock/features/swing/jurnal/panel_kelompok_jurnal.dart'
    show selKelompok;
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';

final _acuan = DateTime.utc(2026, 11, 17);

BarisJurnal _baris(
  StatusSentuh? status, {
  String kode = 'BBCA',
  int hariLalu = 10,
  ArahSwing arah = ArahSwing.naik,
  int keyakinan = 3,
}) {
  final tanggal = _acuan.subtract(Duration(days: hariLalu));
  final kena = tanggal.add(const Duration(days: 2));
  return BarisJurnal.susun(
    ticker: kode,
    tanggal: tanggal,
    hariAcuan: _acuan,
    id: '$kode-$hariLalu',
    arah: arah,
    keyakinan: keyakinan,
    zonaBawah: 98,
    zonaAtas: 102,
    sl: 90,
    tp1: 120,
    tp2: 130,
    status: status,
    entryTanggal: kena,
    tp1Tanggal: status == StatusSentuh.tp1Tersentuh ? kena : null,
    tp2Tanggal: status == StatusSentuh.tp2Tersentuh ? kena : null,
    slTanggal: status == StatusSentuh.slTersentuh ? kena : null,
  );
}

DataJurnal _data(List<BarisJurnal> baris, {bool basi = false}) => DataJurnal(
  baris: baris,
  hariAcuan: _acuan,
  contoh: false,
  evaluasiBasi: basi,
  evaluasiTerakhir: DateTime.utc(2026, 11, 10, 14),
);

/// [n] hasil final (separuh TP2, sisanya SL).
List<BarisJurnal> _final(int n) => [
  for (var i = 0; i < n; i++)
    _baris(
      i.isEven ? StatusSentuh.tp2Tersentuh : StatusSentuh.slTersentuh,
      hariLalu: 3 + i,
    ),
];

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

Future<void> _buka(
  WidgetTester tester, {
  List<Override> overrides = const [],
  Size ukuran = const Size(412, 9000),
  double skala = 1,
}) async {
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: overrides,
  );
  _wadah(tester).read(routerSelulerProvider).go('/analisa');
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel('Segmen Jurnal'));
  await tester.pumpAndSettle();
}

Override _isi(AsyncValue<DataJurnal> nilai) =>
    jurnalProvider.overrideWithValue(nilai);

Finder _di(Type jenis, Finder f) =>
    find.descendant(of: find.byType(jenis), matching: f);

void main() {
  testWidgets('donat: sesudah win rate, sebelum kurva (DN1)', (tester) async {
    await _buka(tester);
    final r = RingkasanJurnal.dari(
      _wadah(tester).read(jurnalProvider).value!.baris,
    );
    final selesai = irisanDonat(r).fold(0, (a, s) => a + s.jumlah);
    expect(selesai, greaterThan(0));
    expect(find.text('Hasil $selesai analisa'), findsOneWidget);
    final y = tester.getTopLeft(find.byType(DonatJurnalHp)).dy;
    expect(y, greaterThan(tester.getTopLeft(find.byType(PetakWinRate)).dy));
    expect(y, lessThan(tester.getTopLeft(find.byType(KurvaEkuitasHp)).dy));
  });

  testWidgets('angka HP sama dengan desktop untuk data contoh yang sama', (
    tester,
  ) async {
    await _buka(
      tester,
      overrides: [
        waktuSekarangProvider.overrideWith((ref) => DateTime.utc(2026, 11, 17)),
      ],
    );
    final data = _wadah(tester).read(jurnalProvider).value!;
    final r = RingkasanJurnal.dari(data.baris);
    expect(r.penyebut, greaterThan(0));

    final desktop = teksWinRate(r).replaceAll('*', '');
    expect(_di(PetakWinRate, find.text(desktop)), findsOneWidget);
    expect(
      _di(PetakWinRate, find.text('${r.menang} dari ${r.penyebut}')),
      findsOneWidget,
    );
    expect(
      teksSelang(r),
      contains('n ${r.penyebut}'),
      reason: 'penyebut desktop',
    );
    final selang = r.selang!;
    expect(
      _di(PetakWinRate, find.textContaining('n = ${r.penyebut}')),
      findsOneWidget,
    );
    expect(teksSelang(r), contains('${(selang.bawah * 100).round()}–'));

    // Per arah dan per keyakinan: sel "Win" dan "TP" tabel desktop.
    final arah = ringkasanPerArah(data.baris);
    for (final e in arah.entries) {
      final sel = selKelompok(e.value, adaData: true);
      final win = sel[5].replaceAll('*', '');
      final dari = e.value.penyebut > 0
          ? '${sel[2]} dari ${e.value.penyebut}'
          : '${sel[0]} analisa';
      expect(
        find.bySemanticsLabel(
          '${namaArahPendekHp(e.key)}: win rate $win, $dari',
        ),
        findsOneWidget,
      );
    }
    for (final e in ringkasanPerKeyakinan(data.baris).entries) {
      final win = selKelompok(e.value, adaData: true)[5].replaceAll('*', '');
      expect(
        find.bySemanticsLabel(
          RegExp('^Keyakinan ${e.key}: win rate ${RegExp.escape(win)}, '),
        ),
        findsOneWidget,
      );
    }

    // Kurva dan distribusi: fungsi core yang sama.
    final titik = kurvaEkuitas(data.baris);
    expect(find.bySemanticsLabel(ucapanKurva(titik)), findsOneWidget);
    expect(
      find.bySemanticsLabel(ucapanHistogram(histogramR(data.baris))),
      findsOneWidget,
    );

    // Daftar berjalan dan urutan riwayat sama dengan desktop.
    final berjalan = sedangBerjalan(data.baris);
    expect(find.text('${berjalan.length} analisa'), findsWidgets);
    final riwayat = saringDanUrut(
      data.baris,
      const SaringJurnal(),
      const UrutJurnal(),
    );
    expect(
      find.text('Tampilkan lagi (${riwayat.length - barisRiwayatSekali} sisa)'),
      riwayat.length > barisRiwayatSekali ? findsOneWidget : findsNothing,
    );
    expect(
      find.textContaining('Ekspor CSV hanya ada di laptop'),
      findsOneWidget,
    );
    expect(find.text('Ekspor CSV'), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('n 0: win rate "-", bukan 0%', (tester) async {
    await _buka(
      tester,
      overrides: [
        _isi(
          AsyncData(
            _data([
              _baris(StatusSentuh.menungguEntry, hariLalu: 3),
              _baris(StatusSentuh.terlewat, hariLalu: 8),
            ]),
          ),
        ),
      ],
    );
    expect(_di(PetakWinRate, find.text('-')), findsOneWidget);
    // "0%" yang berdiri sendiri; "100%" porsi donat bukan win rate.
    expect(find.textContaining(RegExp(r'(?<![\d,])0%')), findsNothing);
    expect(find.textContaining('0,0%'), findsNothing);
    expect(find.textContaining('win rate belum bisa dihitung'), findsOneWidget);
    expect(_di(KurvaEkuitasHp, find.text('-')), findsOneWidget);
  });

  for (final n in [29, 30]) {
    testWidgets('banner sampel kecil pada n = $n', (tester) async {
      await _buka(tester, overrides: [_isi(AsyncData(_data(_final(n))))]);
      expect(
        find.textContaining('Sampel masih kecil', findRichText: true),
        n < 30 ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('basi, sebagian, kosong, dimatikan, dan galat', (tester) async {
    Finder status(FreshnessStatus f) =>
        find.byWidgetPredicate((w) => w is TagStatus && w.status == f);

    await _buka(
      tester,
      overrides: [
        _isi(AsyncData(_data([_baris(StatusSentuh.slTersentuh)], basi: true))),
      ],
    );
    expect(status(FreshnessStatus.basi), findsOneWidget);
    expect(find.textContaining('Evaluasi terakhir 10 Nov'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    await _buka(
      tester,
      overrides: [
        _isi(AsyncData(_data([_baris(null)]))),
      ],
    );
    expect(status(FreshnessStatus.sebagian), findsOneWidget);
    // Belum satu pun dievaluasi: jumlah berjalan "-", bukan 0.
    expect(_di(BerjalanJurnalHp, find.text('0 analisa')), findsNothing);
    expect(find.text('Status analisa belum diketahui.'), findsOneWidget);
    expect(find.textContaining('1 dari 1 analisa belum'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    await _buka(tester, overrides: [_isi(AsyncData(_data(const [])))]);
    expect(status(FreshnessStatus.kosong), findsOneWidget);
    expect(find.text('Belum ada analisa swing'), findsOneWidget);
    expect(find.textContaining('Sampel masih kecil'), findsNothing);
    expect(find.text('0 analisa'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await _buka(
      tester,
      overrides: [jurnalDimatikanProvider.overrideWithValue(true)],
    );
    expect(status(FreshnessStatus.dimatikan), findsOneWidget);
    expect(find.byType(PetakWinRate), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await _buka(
      tester,
      overrides: [_isi(AsyncError(StateError('x'), StackTrace.empty))],
    );
    expect(find.text('Jurnal gagal dibaca'), findsOneWidget);
    expect(find.text('Belum ada analisa swing'), findsNothing);
    expect(find.byType(PetakWinRate), findsNothing);
  });

  testWidgets('ketuk riwayat membuka Rincian, kembali ke segmen Jurnal', (
    tester,
  ) async {
    await _buka(
      tester,
      overrides: [
        _isi(AsyncData(_data([_baris(StatusSentuh.slTersentuh)]))),
      ],
    );
    await tester.tap(_di(RiwayatJurnalHp, find.text('BBCA')));
    await tester.pumpAndSettle();
    expect(find.byType(LayarRincianHp), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LayarJurnalHp), findsOneWidget);
  });

  testWidgets('saringan dan urutan bertahan setelah app dibuka ulang', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final data = _data([
      _baris(StatusSentuh.slTersentuh, kode: 'TLKM'),
      _baris(StatusSentuh.tp2Tersentuh, kode: 'ASII', hariLalu: 12),
      _baris(
        StatusSentuh.tp2Tersentuh,
        kode: 'BBRI',
        hariLalu: 14,
        arah: ArahSwing.turun,
      ),
    ]);
    Future<void> pasang() async {
      final p = await PengaturanSeluler.buka();
      await p.catatIzinDitanya();
      await _buka(
        tester,
        overrides: [
          pengaturanSelulerProvider.overrideWithValue(p),
          _isi(AsyncData(data)),
        ],
      );
    }

    await pasang();
    await tester.tap(find.bySemanticsLabel('Arah Up'));
    await tester.tap(find.text('Saring dan urutkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Status TP1 / TP2'));
    await tester.tap(find.bySemanticsLabel('Urut Kode'));
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    const aktif = 'Status: TP1 / TP2 · Umur: Semua · Urut: kode, A ke Z';
    expect(find.text(aktif), findsOneWidget);
    expect(_di(RiwayatJurnalHp, find.text('ASII')), findsOneWidget);
    expect(_di(RiwayatJurnalHp, find.text('TLKM')), findsNothing);
    expect(_di(RiwayatJurnalHp, find.text('BBRI')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pasang();
    expect(find.text(aktif), findsOneWidget);
    expect(_di(RiwayatJurnalHp, find.text('ASII')), findsOneWidget);
    expect(_di(RiwayatJurnalHp, find.text('TLKM')), findsNothing);
  });

  test('saringan rusak di penyimpanan kembali ke bawaan', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final p = await PengaturanSeluler.buka();
    for (final isi in ['bukan json', '[]', '{"status":"x","umur":7}']) {
      await p.simpan.setString(KunciPengaturan.saringanJurnal, isi);
      final s = p.saringanJurnal;
      expect(s.saring.status, SaringStatus.semua, reason: isi);
      expect(s.saring.umurMaks, isNull, reason: isi);
      expect(s.urut.kolom, KolomUrutJurnal.tanggal, reason: isi);
      expect(s.urut.naik, isFalse, reason: isi);
    }
  });

  testWidgets('sudah dievaluasi tetapi tidak ada yang berjalan: 0', (
    tester,
  ) async {
    await _buka(
      tester,
      overrides: [
        _isi(AsyncData(_data([_baris(StatusSentuh.slTersentuh)]))),
      ],
    );
    expect(_di(BerjalanJurnalHp, find.text('0 analisa')), findsWidgets);
    expect(_di(BerjalanJurnalHp, find.text('-')), findsNothing);
  });

  testWidgets('kembali dari Rincian: gulir dan jumlah baris bertahan', (
    tester,
  ) async {
    await _buka(
      tester,
      ukuran: const Size(412, 900),
      overrides: [_isi(AsyncData(_data(_final(45))))],
    );
    final gulir = find.byType(Scrollable).first;
    double posisi() => tester.state<ScrollableState>(gulir).position.pixels;
    final lagi = find.textContaining('Tampilkan lagi');
    await tester.scrollUntilVisible(lagi, 600, scrollable: gulir);
    await tester.drag(gulir, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(lagi);
    await tester.pumpAndSettle();
    final sebelum = posisi();
    expect(sebelum, greaterThan(500));

    await tester.tap(find.text('BBCA').hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.byType(LayarRincianHp), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(posisi(), closeTo(sebelum, 1));
    expect(_wadah(tester).read(batasRiwayatHpProvider), 40);
  });

  testWidgets('angka batas Wilson tidak terpotong pada teks 2x', (
    tester,
  ) async {
    await _buka(
      tester,
      skala: 2,
      ukuran: const Size(360, 16000),
      overrides: [_isi(AsyncData(_data(_final(4))))],
    );
    final selang = RingkasanJurnal.dari(_final(4)).selang!;
    final teks = _di(
      PetakWinRate,
      find.text('${(selang.bawah * 100).round()}%'),
    );
    final skalaWilson = find.ancestor(of: teks, matching: find.byType(Stack));
    expect(
      tester.getRect(teks).bottom,
      lessThanOrEqualTo(tester.getRect(skalaWilson.first).bottom),
    );
  });

  for (final skala in [1.0, 2.0]) {
    testWidgets('Jurnal muat di 360 dp, teks ${skala}x', (tester) async {
      await _buka(tester, ukuran: const Size(360, 16000), skala: skala);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Saring dan urutkan'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  // Data contoh di atas hanya satu keadaan; keadaan lain punya kartu, tag, dan
  // banner sendiri.
  final keadaan = <String, (Override Function(), Finder Function())>{
    'basi': (
      () => _isi(
        AsyncData(_data([_baris(StatusSentuh.slTersentuh)], basi: true)),
      ),
      () => find.textContaining('Evaluasi terakhir 10 Nov'),
    ),
    'sebagian': (
      () => _isi(AsyncData(_data([_baris(null)]))),
      () => find.text('Status analisa belum diketahui.'),
    ),
    'kosong': (
      () => _isi(AsyncData(_data(const []))),
      () => find.text('Belum ada analisa swing'),
    ),
    'dimatikan': (
      () => jurnalDimatikanProvider.overrideWithValue(true),
      () => find.text('Jurnal dimatikan'),
    ),
    'galat': (
      () => _isi(AsyncError(StateError('x'), StackTrace.empty)),
      () => find.text('Jurnal gagal dibaca'),
    ),
  };
  for (final MapEntry(:key, value: (ganti, penanda)) in keadaan.entries) {
    testWidgets('Jurnal $key muat di 360 dp, teks 2x', (tester) async {
      await _buka(
        tester,
        ukuran: const Size(360, 16000),
        skala: 2,
        overrides: [ganti()],
      );
      expect(penanda(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
