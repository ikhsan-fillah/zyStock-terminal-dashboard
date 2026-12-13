import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/auth_repository.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/seluler/layar_ihsg_seluler.dart';
import 'package:zystock/features/seluler/layar_masuk.dart';
import 'package:zystock/bersama/pembaru_live.dart';
import 'package:zystock/ui/tema_seluler/logo_seluler.dart';
import 'package:zystock/ui/tema_seluler/warna_seluler.dart';

import '../shell/fake_auth.dart';
import 'pasang_seluler.dart';

const AppConfig _live = AppConfig(
  supabaseUrl: 'https://contoh.invalid',
  supabasePublishableKey: 'kunci-uji',
  modeMentah: 'live',
);

Future<void> _pasang(
  WidgetTester tester,
  AuthTiruan auth, {
  Size ukuran = const Size(360, 800),
  double skalaTeks = 1,
}) => pasangSeluler(
  tester,
  config: _live,
  ukuran: ukuran,
  skalaTeks: skalaTeks,
  overrides: [
    authRepositoryProvider.overrideWithValue(auth),
    hargaRepositoryProvider.overrideWithValue(const HargaRepositoryContoh()),
    // Tanpa Supabase: matikan langganan pembaruan.
    pembaruLiveProvider.overrideWithValue(null),
  ],
);

Future<void> _isi(WidgetTester tester, String email, String sandi) async {
  await tester.enterText(find.byType(TextField).first, email);
  await tester.enterText(find.byType(TextField).last, sandi);
  await tester.pump();
}

Future<void> _tekanMasuk(WidgetTester tester) async {
  final tombol = find.bySemanticsLabel(RegExp(r'^Masuk$')).last;
  await tester.ensureVisible(tombol);
  await tester.pumpAndSettle();
  await tester.tap(tombol);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('belum masuk: layar masuk, tanpa dock', (tester) async {
    await _pasang(tester, AuthTiruan());

    expect(find.byType(LayarMasuk), findsOneWidget);
    expect(find.text('Riset pribadi'), findsOneWidget);
    expect(find.text('Data akhir hari'), findsOneWidget);
    expect(find.byType(LayarIhsgSeluler), findsNothing);
  });

  testWidgets('logo Z naik 64 dp tampil di atas judul Masuk', (tester) async {
    final semantik = tester.ensureSemantics();
    await _pasang(tester, AuthTiruan());

    expect(find.bySemanticsLabel('Logo zyStock'), findsOneWidget);
    final logo = find.byType(LogoSeluler);
    // Kolom induk meregangkan anaknya; logo harus tetap persegi.
    expect(tester.getSize(logo), const Size(64, 64));
    // Judul "Masuk" muncul sebelum tombol "Masuk" di pohon.
    expect(
      tester.getRect(logo).bottom,
      lessThanOrEqualTo(tester.getRect(find.text('Masuk').first).top),
    );
    // Ubin lavender, pembesaran seperti SVG logo, lalu dua garis. Kotak batas
    // dan panjang garis mengunci titik-titiknya ke aset.
    bool garis(
      Symbol metode,
      List<dynamic> argumen,
      Rect batas,
      double panjang,
    ) {
      if (metode != #drawPath) return false;
      final jalur = argumen[0] as Path;
      final cat = argumen[1] as Paint;
      final total = jalur.computeMetrics().fold<double>(
        0,
        (j, m) => j + m.length,
      );
      return jalur.getBounds() == batas &&
          (total - panjang).abs() < 0.1 &&
          cat.color.toARGB32() == WarnaSeluler.dasar.toARGB32() &&
          cat.strokeWidth == 10 &&
          cat.strokeCap == StrokeCap.round;
    }

    expect(
      logo,
      paints
        ..rrect(color: WarnaSeluler.lavender)
        ..translate(x: 54, y: 53)
        ..scale(x: 1.36)
        ..translate(x: -54, y: -53)
        // M28,34 H68 L30,72 H56 L80,50
        ..something(
          (m, a) => garis(m, a, const Rect.fromLTRB(28, 34, 80, 72), 152.3),
        )
        // M66,50 H80 V64
        ..something(
          (m, a) => garis(m, a, const Rect.fromLTRB(66, 50, 80, 64), 28),
        ),
    );
    semantik.dispose();
  });

  testWidgets('tombol Masuk mati sampai kedua kolom terisi', (tester) async {
    final auth = AuthTiruan();
    await _pasang(tester, auth);

    await _tekanMasuk(tester);
    await tester.enterText(find.byType(TextField).first, 'a@contoh.invalid');
    await tester.pump();
    await _tekanMasuk(tester);
    expect(auth.panggilanMasuk, isEmpty);
  });

  testWidgets('kredensial salah: pesan jelas dan masih di layar masuk', (
    tester,
  ) async {
    final auth = AuthTiruan();
    await _pasang(tester, auth);

    await _isi(tester, 'a@contoh.invalid', 'salah');
    await _tekanMasuk(tester);

    expect(auth.panggilanMasuk, hasLength(1));
    expect(
      find.text('Email atau kata sandi tidak cocok. Periksa lagi, lalu masuk.'),
      findsOneWidget,
    );
    expect(find.byType(LayarMasuk), findsOneWidget);
  });

  testWidgets('tidak ada jaringan: pesannya bukan soal kata sandi', (
    tester,
  ) async {
    await _pasang(
      tester,
      AuthTiruan(hasilMasuk: const LoginGagal(GalatLogin.tidakAdaJaringan)),
    );

    await _isi(tester, 'a@contoh.invalid', 'x');
    await _tekanMasuk(tester);

    expect(find.textContaining('Tidak ada koneksi'), findsOneWidget);
    expect(find.textContaining('tidak cocok'), findsNothing);
  });

  testWidgets('berhasil masuk: pindah ke IHSG', (tester) async {
    await _pasang(
      tester,
      AuthTiruan(
        hasilMasuk: const LoginBerhasil(SesiPengguna(userId: 'pengguna-uji')),
      ),
    );

    await _isi(tester, 'a@contoh.invalid', 'benar');
    await _tekanMasuk(tester);

    expect(find.byType(LayarIhsgSeluler), findsOneWidget);
    expect(find.byType(LayarMasuk), findsNothing);
  });

  testWidgets('sudah punya sesi: langsung ke IHSG', (tester) async {
    await _pasang(
      tester,
      AuthTiruan(sesi: const SesiPengguna(userId: 'pengguna-uji')),
    );

    expect(find.byType(LayarIhsgSeluler), findsOneWidget);
    expect(find.byType(LayarMasuk), findsNothing);
  });

  testWidgets('sesi habis di tengah jalan: kembali ke layar masuk', (
    tester,
  ) async {
    final auth = AuthTiruan(sesi: const SesiPengguna(userId: 'pengguna-uji'));
    await _pasang(tester, auth);

    auth.pancarkan(null);
    await tester.pumpAndSettle();
    expect(find.byType(LayarMasuk), findsOneWidget);
  });

  testWidgets('kata sandi tersembunyi sampai tombol mata ditekan', (
    tester,
  ) async {
    await _pasang(tester, AuthTiruan());
    TextField sandi() => tester.widget<TextField>(find.byType(TextField).last);

    expect(sandi().obscureText, isTrue);
    expect(sandi().autocorrect, isFalse);
    expect(sandi().enableSuggestions, isFalse);
    final mata = find.bySemanticsLabel('Tampilkan kata sandi');
    await tester.ensureVisible(mata);
    await tester.pumpAndSettle();
    await tester.tap(mata);
    await tester.pump();
    expect(sandi().obscureText, isFalse);
  });

  for (final ukuran in const [Size(360, 800), Size(412, 915)]) {
    for (final skala in const [1.0, 2.0]) {
      testWidgets('tanpa overflow pada ${ukuran.width.toInt()}x'
          '${ukuran.height.toInt()} teks ${skala}x', (tester) async {
        await _pasang(tester, AuthTiruan(), ukuran: ukuran, skalaTeks: skala);
        await _isi(tester, 'a@contoh.invalid', 'salah');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  // Tiap pesan galat panjangnya berbeda; semuanya harus muat pada teks 2x.
  for (final galat in GalatLogin.values) {
    testWidgets('360 dp teks 2x, galat ${galat.name}: pesan tampil, tanpa '
        'overflow', (tester) async {
      await _pasang(
        tester,
        AuthTiruan(hasilMasuk: LoginGagal(galat)),
        skalaTeks: 2,
      );
      await _isi(tester, 'a@contoh.invalid', 'x');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(pesanGalatMasuk(galat)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('360 dp teks 2x, sedang memproses: tanpa overflow', (
    tester,
  ) async {
    final auth = AuthTiruan()..tahan = Completer<void>();
    await _pasang(tester, auth, skalaTeks: 2);
    await _isi(tester, 'a@contoh.invalid', 'x');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('Memproses…'), findsOneWidget);
    expect(tester.takeException(), isNull);
    auth.tahan!.complete();
    await tester.pumpAndSettle();
  });
}
