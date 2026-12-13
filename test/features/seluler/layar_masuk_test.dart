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
