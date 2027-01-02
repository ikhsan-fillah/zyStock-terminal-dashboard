// Layar penjelasan izin notifikasi: muncul sekali, dilewati di Android 12 ke
// bawah.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/data/seluler/sistem_android.dart';
import 'package:zystock/features/seluler/layar_izin_notifikasi.dart';
import 'package:zystock/features/seluler/layar_pengaturan.dart';
import 'package:zystock/features/seluler/rute_seluler.dart';

import 'pasang_seluler.dart';
import 'tiruan_notifikasi.dart';

class _SistemTiruan implements SistemHp {
  _SistemTiruan(this.tingkat);

  final int? tingkat;

  /// Bila diisi, jawaban versi ditahan sampai selesai.
  Completer<void>? tahan;

  @override
  Future<int?> sdk() async {
    await tahan?.future;
    return tingkat;
  }

  @override
  Future<StatusBaterai?> baterai() async => null;

  @override
  Future<String?> versi() async => null;

  @override
  Future<void> bukaPengaturanBaterai() async {}
}

typedef _Rig = ({PengaturanSeluler pengaturan, PengirimTiruan pengirim});

/// App di layar Pengaturan.
Future<_Rig> _pasang(
  WidgetTester tester, {
  required SistemHp? sistem,
  bool izin = false,
  bool setuju = true,
  bool sudahDitanya = false,
  Size ukuran = const Size(360, 800),
  double skalaTeks = 1,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final pengaturan = await PengaturanSeluler.buka();
  if (sudahDitanya) await pengaturan.catatIzinDitanya();
  final pengirim = PengirimTiruan(izin: izin, setujuSaatDiminta: setuju);
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skalaTeks,
    overrides: [
      ...overridePenyimpanan(cache: null, pengaturan: pengaturan),
      pengirimNotifikasiProvider.overrideWithValue(pengirim),
      sistemHpProvider.overrideWithValue(sistem),
    ],
  );
  await tester.tap(find.bySemanticsLabel('Pengaturan'));
  await tester.pumpAndSettle();
  return (pengaturan: pengaturan, pengirim: pengirim);
}

Finder _saklar(String judul) => find.descendant(
  of: find
      .ancestor(of: find.text(judul), matching: find.byType(MergeSemantics))
      .first,
  matching: find.byType(Switch),
);

Future<void> _tekan(WidgetTester tester, Finder sasaran) async {
  await tester.tap(sasaran);
  await tester.pumpAndSettle();
}

Future<void> _nyalakanInduk(WidgetTester tester) =>
    _tekan(tester, _saklar('Ringkasan malam'));

/// Fonta HP asli: lebar kata menentukan di mana judul patah.
Future<void> _muatFonta(String keluarga, String berkas) async {
  final bytes = await File('assets/fonts/seluler/$berkas').readAsBytes();
  await (FontLoader(
    keluarga,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

void main() {
  setUpAll(() async {
    await _muatFonta('PlusJakartaSans', 'PlusJakartaSans-Variable.ttf');
    await _muatFonta('BricolageGrotesque', 'BricolageGrotesque-Variable.ttf');
  });

  for (final (nama, tingkat) in const [
    ('Android 13', 33),
    ('versi tidak terbaca', null),
  ]) {
    testWidgets('$nama: layar penjelasan, lalu dialog sistem', (tester) async {
      final r = await _pasang(tester, sistem: _SistemTiruan(tingkat));
      await _nyalakanInduk(tester);

      expect(find.byType(LayarIzinNotifikasi), findsOneWidget);
      // Layar sendiri, bukan dialog, dan belum ada permintaan ke sistem.
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(LayarPengaturan), findsNothing);
      expect(r.pengirim.dimintaIzin, 0);

      await _tekan(tester, find.bySemanticsLabel('Izinkan notifikasi'));

      expect(find.byType(LayarIzinNotifikasi), findsNothing);
      expect(r.pengirim.dimintaIzin, 1);
      expect(r.pengaturan.izinDitanya, isTrue);
      expect(r.pengaturan.ringkasanMalam, isTrue);
    });
  }

  for (final tingkat in const [32, 31, 26]) {
    testWidgets('API $tingkat: tanpa penjelasan dan tanpa dialog', (
      tester,
    ) async {
      final r = await _pasang(tester, sistem: _SistemTiruan(tingkat));
      await _nyalakanInduk(tester);

      expect(find.byType(LayarIzinNotifikasi), findsNothing);
      expect(r.pengirim.dimintaIzin, 0);
      // Tidak ada yang ditanyakan, jadi tidak dicatat.
      expect(r.pengaturan.izinDitanya, isFalse);
      expect(r.pengaturan.ringkasanMalam, isTrue);
      // Notifikasi dimatikan di pengaturan Android: banner tetap memberi tahu.
      expect(find.text('Notifikasi mati'), findsOneWidget);
    });
  }

  testWidgets('sudah pernah ditanya: saklar langsung menyala', (tester) async {
    final r = await _pasang(
      tester,
      sistem: _SistemTiruan(33),
      sudahDitanya: true,
    );
    await _nyalakanInduk(tester);

    expect(find.byType(LayarIzinNotifikasi), findsNothing);
    expect(r.pengirim.dimintaIzin, 0);
    expect(r.pengaturan.ringkasanMalam, isTrue);
  });

  testWidgets('sudah diizinkan: tidak perlu penjelasan', (tester) async {
    final r = await _pasang(tester, sistem: _SistemTiruan(33), izin: true);
    await _nyalakanInduk(tester);

    expect(find.byType(LayarIzinNotifikasi), findsNothing);
    expect(r.pengirim.dimintaIzin, 0);
  });

  testWidgets('hanya sekali: ditolak, dimatikan, dinyalakan lagi', (
    tester,
  ) async {
    final r = await _pasang(tester, sistem: _SistemTiruan(33), setuju: false);
    await _nyalakanInduk(tester);
    await _tekan(tester, find.bySemanticsLabel('Izinkan notifikasi'));
    await _nyalakanInduk(tester);
    expect(r.pengaturan.ringkasanMalam, isFalse);

    await _nyalakanInduk(tester);

    expect(find.byType(LayarIzinNotifikasi), findsNothing);
    expect(r.pengirim.dimintaIzin, 1);
    expect(r.pengaturan.ringkasanMalam, isTrue);
  });

  testWidgets('tombol back sama dengan "Nanti saja"', (tester) async {
    final r = await _pasang(tester, sistem: _SistemTiruan(33));
    await _nyalakanInduk(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(LayarIzinNotifikasi), findsNothing);
    expect(find.byType(LayarPengaturan), findsOneWidget);
    expect(r.pengirim.dimintaIzin, 0);
    expect(r.pengaturan.izinDitanya, isTrue);
    expect(r.pengaturan.ringkasanMalam, isTrue);
  });

  testWidgets('layar terbuang karena pindah rute: belum dijawab', (
    tester,
  ) async {
    final r = await _pasang(tester, sistem: _SistemTiruan(33));
    await _nyalakanInduk(tester);

    // Sama seperti sesi berakhir atau tautan dari luar: halaman di bawah
    // layar penjelasan diganti, jadi layarnya ikut terbuang.
    GoRouter.of(tester.element(find.byType(LayarIzinNotifikasi)))
        .go(rutIhsgSeluler);
    await tester.pumpAndSettle();

    expect(find.byType(LayarIzinNotifikasi), findsNothing);
    expect(r.pengirim.dimintaIzin, 0);
    expect(r.pengaturan.izinDitanya, isFalse);
    expect(r.pengaturan.ringkasanMalam, isFalse);
  });

  testWidgets('saklar isi: tanpa layar; jatah sekali tetap untuk induk', (
    tester,
  ) async {
    final r = await _pasang(tester, sistem: _SistemTiruan(33));
    final saklar = _saklar('Analisa baru tersimpan');
    await tester.scrollUntilVisible(
      find.text('Analisa baru tersimpan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saklar);
    await tester.pumpAndSettle();
    await _tekan(tester, saklar);

    expect(find.byType(LayarIzinNotifikasi), findsNothing);
    expect(r.pengirim.dimintaIzin, 0);
    expect(r.pengaturan.izinDitanya, isFalse);
    expect(r.pengaturan.saklar(SaklarRingkasan.analisaBaru), isTrue);

    await tester.scrollUntilVisible(
      find.text('Ringkasan malam'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(_saklar('Ringkasan malam'));
    await tester.pumpAndSettle();
    await _nyalakanInduk(tester);

    expect(find.byType(LayarIzinNotifikasi), findsOneWidget);
  });

  testWidgets('ketukan ganda selagi versi dibaca: satu layar saja', (
    tester,
  ) async {
    final sistem = _SistemTiruan(33);
    await _pasang(tester, sistem: sistem);
    sistem.tahan = Completer<void>();

    await tester.tap(_saklar('Ringkasan malam'));
    await tester.pump();
    await tester.tap(_saklar('Ringkasan malam'));
    sistem.tahan!.complete();
    await tester.pumpAndSettle();

    expect(find.byType(LayarIzinNotifikasi), findsOneWidget);
    await _tekan(tester, find.bySemanticsLabel('Nanti saja'));
    // Tidak ada layar kedua di bawahnya.
    expect(find.byType(LayarIzinNotifikasi), findsNothing);
    expect(find.byType(LayarPengaturan), findsOneWidget);
  });

  testWidgets('muat di 360 x 640 dp, teks 2x', (tester) async {
    await _pasang(
      tester,
      sistem: _SistemTiruan(33),
      ukuran: const Size(360, 640),
      skalaTeks: 2,
    );
    await tester.ensureVisible(_saklar('Ringkasan malam'));
    await tester.pumpAndSettle();
    await _nyalakanInduk(tester);

    expect(find.byType(LayarIzinNotifikasi), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Judul hanya boleh patah di spasi: tiap kata berada di satu baris.
    const judul = 'Ringkasan tiap malam bursa';
    final paragraf = tester.renderObject<RenderParagraph>(find.text(judul));
    for (final kata in RegExp(r'\S+').allMatches(judul)) {
      final baris = paragraf
          .getBoxesForSelection(
            TextSelection(baseOffset: kata.start, extentOffset: kata.end),
          )
          .map((k) => k.top.round())
          .toSet();
      expect(baris, hasLength(1), reason: 'kata "${kata[0]}" terpotong');
    }
    await tester.ensureVisible(find.bySemanticsLabel('Nanti saja'));
    await tester.pumpAndSettle();
    await _tekan(tester, find.bySemanticsLabel('Nanti saja'));
    expect(find.byType(LayarIzinNotifikasi), findsNothing);
  });

  test(
    'SistemAndroid membaca tingkat API lewat kanal; gagal berarti null',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const kanal = MethodChannel('id.zystock.zystock/sistem');
      final pesuruh =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() => pesuruh.setMockMethodCallHandler(kanal, null));

      pesuruh.setMockMethodCallHandler(
        kanal,
        (panggilan) async => panggilan.method == 'sdk' ? 32 : null,
      );
      expect(await const SistemAndroid().sdk(), 32);

      pesuruh.setMockMethodCallHandler(
        kanal,
        (_) async => throw PlatformException(code: 'x'),
      );
      expect(await const SistemAndroid().sdk(), isNull);
    },
  );
}
