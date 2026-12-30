import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/seluler/ringkasan_malam.dart';
import 'package:zystock/core/seluler/teks_ringkasan.dart';
import 'package:zystock/data/repositories/auth_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/pengirim_notifikasi.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/data/seluler/ringkasan_contoh.dart';
import 'package:zystock/data/seluler/simpanan_ringkasan.dart';
import 'package:zystock/features/seluler/keadaan_notifikasi.dart';
import 'package:zystock/features/seluler/layar_analisa_seluler.dart';
import 'package:zystock/features/seluler/layar_pengaturan.dart';
import 'package:zystock/features/seluler/layar_ringkasan.dart';

import '../shell/fake_auth.dart';
import 'pasang_seluler.dart';
import 'tiruan_notifikasi.dart';
import 'tiruan_seluler.dart';

const AppConfig _live = AppConfig(
  supabaseUrl: 'https://contoh.invalid',
  supabasePublishableKey: 'kunci-uji',
  modeMentah: 'live',
);

class _Rig {
  _Rig(this.pengaturan, this.pengirim);

  final PengaturanSeluler pengaturan;
  final PengirimTiruan pengirim;
  final PenjadwalTiruan penjadwal = PenjadwalTiruan();
}

Future<_Rig> _pasang(
  WidgetTester tester, {
  bool izin = false,
  bool setuju = true,
  Size ukuran = const Size(360, 800),
  double skalaTeks = 1,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final r = _Rig(
    await PengaturanSeluler.buka(),
    PengirimTiruan(izin: izin, setujuSaatDiminta: setuju),
  );
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skalaTeks,
    overrides: [
      ...overridePenyimpanan(cache: null, pengaturan: r.pengaturan),
      pengirimNotifikasiProvider.overrideWithValue(r.pengirim),
      penjadwalLatarProvider.overrideWithValue(r.penjadwal),
    ],
  );
  return r;
}

Future<void> _tekan(WidgetTester tester, Finder sasaran) async {
  await tester.tap(sasaran);
  await tester.pumpAndSettle();
}

Future<void> _gulirKe(WidgetTester tester, Finder sasaran) async {
  await tester.scrollUntilVisible(
    sasaran,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

// "Mendekati level" punya dua aksi (ambang dan saklar), jadi saklarnya dicari
// lewat kuncinya.
Finder _saklar(String judul) => judul == 'Mendekati level'
    ? find.byKey(const Key('saklar-mendekati'))
    : find.descendant(
        of: find
            .ancestor(
              of: find.text(judul),
              matching: find.byType(MergeSemantics),
            )
            .first,
        matching: find.byType(Switch),
      );

Future<void> _kePengaturan(WidgetTester tester) =>
    _tekan(tester, find.bySemanticsLabel('Pengaturan'));

Future<void> _keRingkasan(WidgetTester tester) =>
    _tekan(tester, find.bySemanticsLabel(RegExp('^Ringkasan malam')));

void main() {
  testWidgets('izin tidak diminta saat pertama dibuka', (tester) async {
    final r = await _pasang(tester);
    await _kePengaturan(tester);

    expect(r.pengirim.dimintaIzin, 0);
    expect(find.text('Ringkasan tiap malam bursa'), findsNothing);
    expect(find.text('Notifikasi mati'), findsNothing);
    expect(r.pengaturan.ringkasanMalam, isFalse);
  });

  testWidgets('menyalakan saklar: dijelaskan, diminta, tersimpan', (
    tester,
  ) async {
    final r = await _pasang(tester);
    await _kePengaturan(tester);

    expect(find.text('Tiap hari bursa, 21.45 WIB'), findsOneWidget);
    await _tekan(tester, _saklar('Ringkasan malam'));
    expect(find.text('Ringkasan tiap malam bursa'), findsOneWidget);
    expect(
      find.textContaining('Sekitar 21.45-22.15 WIB, satu notifikasi:'),
      findsOneWidget,
    );
    await _tekan(tester, find.bySemanticsLabel('Izinkan notifikasi'));

    expect(r.pengirim.dimintaIzin, 1);
    expect(r.pengaturan.ringkasanMalam, isTrue);
    expect(r.penjadwal.catatan.last, 'jadwalkan');

    await _tekan(tester, _saklar('Ringkasan malam'));
    expect(r.pengaturan.ringkasanMalam, isFalse);
    expect(r.penjadwal.catatan.last, 'batalkan');
  });

  testWidgets('"Nanti saja": saklar tersimpan tanpa dialog sistem', (
    tester,
  ) async {
    final r = await _pasang(tester);
    await _kePengaturan(tester);

    await _tekan(tester, _saklar('Ringkasan malam'));
    await _tekan(tester, find.bySemanticsLabel('Nanti saja'));

    expect(r.pengirim.dimintaIzin, 0);
    expect(r.pengaturan.ringkasanMalam, isTrue);
    expect(find.text('Notifikasi mati'), findsOneWidget);
  });

  testWidgets('izin ditolak: banner di Pengaturan dan Ringkasan', (
    tester,
  ) async {
    final r = await _pasang(tester, setuju: false);
    await _kePengaturan(tester);
    await _tekan(tester, _saklar('Ringkasan malam'));
    await _tekan(tester, find.bySemanticsLabel('Izinkan notifikasi'));

    expect(r.pengirim.dimintaIzin, 1);
    expect(find.text('Notifikasi mati'), findsOneWidget);
    await _tekan(tester, find.bySemanticsLabel('Kembali'));
    // Banner tidak muncul di tab IHSG.
    expect(find.text('Notifikasi mati'), findsNothing);
    await _keRingkasan(tester);
    expect(find.text('Notifikasi mati'), findsOneWidget);
  });

  testWidgets('saklar isi tersimpan ke preferences', (tester) async {
    final r = await _pasang(tester, izin: true);
    await _kePengaturan(tester);

    for (final (s, judul) in [
      (SaklarRingkasan.statusLevel, 'Status level swing'),
      (SaklarRingkasan.mendekati, 'Mendekati level'),
      (SaklarRingkasan.bigRitel, 'BIG dan RITEL berubah'),
      (SaklarRingkasan.perhatian, 'Perhatian baru'),
      (SaklarRingkasan.kesegaran, 'Kesegaran data'),
      (SaklarRingkasan.analisaBaru, 'Analisa baru tersimpan'),
    ]) {
      await _gulirKe(tester, find.text(judul));
      await tester.ensureVisible(_saklar(judul));
      await tester.pumpAndSettle();
      expect(r.pengaturan.saklar(s), s.bawaan, reason: judul);
      await _tekan(tester, _saklar(judul));
      expect(r.pengaturan.saklar(s), !s.bawaan, reason: judul);
    }
  });

  testWidgets('jenis yang belum tersedia terkunci', (tester) async {
    await _pasang(tester, izin: true);
    await _kePengaturan(tester);

    for (final judul in ['Sinyal ML', 'Berita', 'Fundamental']) {
      await _gulirKe(tester, find.text(judul));
      expect(tester.widget<Switch>(_saklar(judul)).onChanged, isNull);
    }
  });

  testWidgets('membisukan dan membunyikan saham', (tester) async {
    final r = await _pasang(tester, izin: true);
    await _kePengaturan(tester);
    await _gulirKe(tester, find.bySemanticsLabel('Bisukan saham'));

    await _tekan(tester, find.bySemanticsLabel('Bisukan saham'));
    await tester.enterText(find.byType(TextField), 'cuan');
    await tester.pumpAndSettle();
    await _tekan(tester, find.bySemanticsLabel('Bisukan'));
    expect(r.pengaturan.dibisukan, ['CUAN']);

    await _tekan(tester, find.bySemanticsLabel('Bunyikan CUAN lagi'));
    expect(r.pengaturan.dibisukan, isEmpty);
  });

  testWidgets('tombol uji (build debug) mengirim contoh', (tester) async {
    final r = await _pasang(tester, izin: true);
    await _kePengaturan(tester);
    await _gulirKe(tester, find.bySemanticsLabel('Uji notifikasi'));

    await _tekan(tester, find.bySemanticsLabel('Uji notifikasi'));
    expect(r.pengirim.terkirim, hasLength(1));
    await _gulirKe(tester, find.bySemanticsLabel('Uji pemeriksaan latar'));
    await _tekan(tester, find.bySemanticsLabel('Uji pemeriksaan latar'));
    expect(r.penjadwal.catatan.last, 'uji');
  });

  testWidgets('Ringkasan: judul, tanda dibaca, ketuk saham ke Analisa', (
    tester,
  ) async {
    final r = await _pasang(tester, izin: true);
    expect(
      find.bySemanticsLabel('Ringkasan malam, ada yang baru'),
      findsOneWidget,
    );
    await _keRingkasan(tester);

    expect(find.text('3 hal perlu kamu lihat'), findsOneWidget);
    expect(find.text('Data contoh'), findsOneWidget);
    expect(r.pengaturan.ringkasanDibaca, DateTime.utc(2026, 12, 4));

    await _gulirKe(tester, find.text('MMIX').first);
    await _tekan(tester, find.text('MMIX').first);
    expect(find.byType(LayarAnalisaSeluler), findsOneWidget);
    final wadah = ProviderScope.containerOf(
      tester.element(find.byType(LayarAnalisaSeluler)),
    );
    expect(wadah.read(sahamTerpilihProvider), 'MMIX');
  });

  testWidgets('ringkasan baru masuk: kembali ke yang terbaru', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final pengaturan = await PengaturanSeluler.buka();
    final cache = cacheSementara(addTearDown);
    void simpan(int i) => SimpananRingkasan(cache).simpan(
      'pengguna-uji',
      ringkasanContoh[i],
      const KeadaanMalam(),
      waktu: ringkasanContoh[i].disusunPada,
    );
    simpan(2);
    simpan(1);
    final pengirim = PengirimTiruan();
    await pasangSeluler(
      tester,
      config: _live,
      overrides: [
        ...overridePenyimpanan(cache: cache, pengaturan: pengaturan),
        authRepositoryProvider.overrideWithValue(
          AuthTiruan(sesi: const SesiPengguna(userId: 'pengguna-uji')),
        ),
        hargaAsalProvider.overrideWithValue(HargaTiruan()),
        pengirimNotifikasiProvider.overrideWithValue(pengirim),
      ],
    );
    await _keRingkasan(tester);
    final lama = ringkasanContoh[2].tanggal;
    await _tekan(
      tester,
      find.bySemanticsLabel('Ringkasan ${tanggalData(lama)}'),
    );
    expect(find.text('3 hal perlu kamu lihat'), findsNothing);

    simpan(0);
    await ProviderScope.containerOf(tester.element(find.byType(LayarRingkasan)))
        .read(notifikasiProvider.notifier)
        .muat();
    await tester.pumpAndSettle();

    expect(find.text('3 hal perlu kamu lihat'), findsOneWidget);
    expect(pengaturan.ringkasanDibaca, ringkasanContoh.first.tanggal);
  });

  testWidgets('belum ada ringkasan: keadaan kosong, tanpa titik lonceng', (
    tester,
  ) async {
    await pasangSeluler(
      tester,
      config: _live,
      overrides: [
        ...overridePenyimpanan(
          cache: cacheSementara(addTearDown),
          pengaturan: null,
        ),
        authRepositoryProvider.overrideWithValue(
          AuthTiruan(sesi: const SesiPengguna(userId: 'pengguna-uji')),
        ),
        hargaAsalProvider.overrideWithValue(HargaTiruan()),
      ],
    );
    expect(find.bySemanticsLabel('Ringkasan malam'), findsOneWidget);
    await _keRingkasan(tester);

    expect(find.byType(LayarRingkasan), findsOneWidget);
    expect(find.text('Belum ada ringkasan.'), findsOneWidget);
    expect(find.textContaining('sesudah 21.45 WIB'), findsOneWidget);
    expect(find.text('Ringkasan malam mati'), findsOneWidget);
  });

  testWidgets('ketukan notifikasi: bisukan lalu buka Ringkasan', (
    tester,
  ) async {
    final r = await _pasang(tester, izin: true);
    r.pengirim.saatDitekan!(const BisukanSaham('MMIX'));
    await tester.pumpAndSettle();

    expect(find.byType(LayarRingkasan), findsOneWidget);
    expect(r.pengaturan.dibisukan, ['MMIX']);
    expect(find.text('MMIX dibisukan.'), findsOneWidget);
  });

  for (final skala in const [1.3, 2.0]) {
    testWidgets('tanpa overflow pada teks ${skala}x', (tester) async {
      await _pasang(tester, skalaTeks: skala);
      await _keRingkasan(tester);
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 12; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 9000));
      await tester.pumpAndSettle();
      await _tekan(tester, find.bySemanticsLabel('Pengaturan'));
      expect(find.byType(LayarPengaturan), findsOneWidget);
      for (var i = 0; i < 14; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
