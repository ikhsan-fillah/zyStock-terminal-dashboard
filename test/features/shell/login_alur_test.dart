import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/shell/bar_status.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/auth_repository.dart';

import 'fake_auth.dart';

const _sesi = SesiPengguna(userId: 'u1');

Future<void> _tampilkan(WidgetTester tester, AuthTiruan auth) async {
  tester.view.physicalSize = const Size(1100, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(bungkusLive(auth, const ZyStockApp()));
  await tester.pumpAndSettle();
}

Future<void> _isiDanMasuk(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'saya@contoh.test');
  await tester.enterText(find.byType(TextField).at(1), 'rahasia-uji');
  await tester.pump();
  await tester.tap(find.text('Masuk'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('belum login: layar login, tanpa tombol daftar', (tester) async {
    await _tampilkan(tester, AuthTiruan());
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.textContaining('Daftar'), findsNothing);
    expect(find.byType(BarStatus), findsNothing);
  });

  testWidgets('tombol Masuk nonaktif sampai email dan kata sandi terisi',
      (tester) async {
    final auth = AuthTiruan();
    await _tampilkan(tester, auth);

    await tester.tap(find.text('Masuk'));
    await tester.pump();
    expect(auth.panggilanMasuk, isEmpty);

    await tester.enterText(find.byType(TextField).at(0), 'saya@contoh.test');
    await tester.pump();
    await tester.tap(find.text('Masuk'));
    await tester.pump();
    expect(auth.panggilanMasuk, isEmpty, reason: 'kata sandi masih kosong');
  });

  testWidgets('kredensial salah: pesan Indonesia dengan kata GALAT',
      (tester) async {
    final auth = AuthTiruan(
        hasilMasuk: const LoginGagal(GalatLogin.kredensialSalah));
    await _tampilkan(tester, auth);
    await _isiDanMasuk(tester);

    expect(find.textContaining('Email atau kata sandi salah.'), findsOneWidget);
    expect(find.textContaining('GALAT'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget, reason: 'tetap di layar login');
    expect(auth.panggilanMasuk.single,
        (email: 'saya@contoh.test', kataSandi: 'rahasia-uji'));
  });

  testWidgets('tidak ada jaringan: pesan Indonesia', (tester) async {
    await _tampilkan(
        tester,
        AuthTiruan(
            hasilMasuk: const LoginGagal(GalatLogin.tidakAdaJaringan)));
    await _isiDanMasuk(tester);
    expect(find.textContaining('Tidak ada koneksi ke server'), findsOneWidget);
  });

  testWidgets('server bermasalah: pesan tidak menyalahkan koneksi',
      (tester) async {
    await _tampilkan(
        tester,
        AuthTiruan(
            hasilMasuk: const LoginGagal(GalatLogin.serverBermasalah)));
    await _isiDanMasuk(tester);
    expect(find.textContaining('Server sedang bermasalah'), findsOneWidget);
    expect(find.textContaining('koneksi'), findsNothing);
  });

  testWidgets('galat tak terduga: pesan Indonesia', (tester) async {
    await _tampilkan(tester,
        AuthTiruan(hasilMasuk: const LoginGagal(GalatLogin.tidakTerduga)));
    await _isiDanMasuk(tester);
    expect(find.textContaining('kesalahan tak terduga'), findsOneWidget);
  });

  testWidgets('kata sandi disembunyikan di kolom', (tester) async {
    await _tampilkan(tester, AuthTiruan());
    final kolom = tester.widget<TextField>(find.byType(TextField).at(1));
    expect(kolom.obscureText, isTrue);
  });

  testWidgets('sedang memproses: tombol berubah dan tidak bisa ditekan ganda',
      (tester) async {
    final auth = AuthTiruan(hasilMasuk: const LoginBerhasil(_sesi))
      ..tahan = Completer<void>();
    await _tampilkan(tester, auth);

    await tester.enterText(find.byType(TextField).at(0), 'saya@contoh.test');
    await tester.enterText(find.byType(TextField).at(1), 'rahasia-uji');
    await tester.pump();
    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Memproses…'), findsOneWidget);
    await tester.tap(find.text('Memproses…'));
    await tester.pump();
    expect(auth.panggilanMasuk.length, 1);

    auth.tahan!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(BarStatus), findsOneWidget);
  });

  testWidgets('berhasil masuk: pindah ke layar utama', (tester) async {
    await _tampilkan(
        tester, AuthTiruan(hasilMasuk: const LoginBerhasil(_sesi)));
    await _isiDanMasuk(tester);
    expect(find.byType(BarStatus), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
  });

  testWidgets('sesi tersimpan dipulihkan: langsung layar utama, tanpa login',
      (tester) async {
    await _tampilkan(tester, AuthTiruan(sesi: _sesi));
    expect(find.byType(BarStatus), findsOneWidget);
    expect(find.text('Masuk'), findsNothing);
  });

  testWidgets('Keluar kembali ke layar login', (tester) async {
    final auth = AuthTiruan(sesi: _sesi);
    await _tampilkan(tester, auth);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(auth.panggilanKeluar, 1);
    expect(find.text('Email'), findsOneWidget);
  });

  testWidgets('sesi berakhir di tengah jalan (kedaluwarsa): kembali ke login',
      (tester) async {
    final auth = AuthTiruan(sesi: _sesi);
    await _tampilkan(tester, auth);
    expect(find.byType(BarStatus), findsOneWidget);

    auth.pancarkan(null);
    await tester.pumpAndSettle();
    expect(find.text('Email'), findsOneWidget);
  });

  testWidgets('mode sample: tanpa login, tag DATA CONTOH, tanpa tombol Keluar',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(const AppConfig(
          supabaseUrl: '',
          supabasePublishableKey: '',
          modeMentah: 'sample',
        )),
      ],
      child: const ZyStockApp(),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(BarStatus), findsOneWidget);
    expect(find.text('DATA CONTOH · MOCKUP'), findsOneWidget);
    expect(find.text('Keluar'), findsNothing);
    expect(find.text('Email'), findsNothing);
  });

  testWidgets('galat bootstrap menampilkan layar galat, bukan crash',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(const AppConfig(
          supabaseUrl: 'https://contoh.invalid',
          supabasePublishableKey: 'kunci-uji',
          modeMentah: 'live',
        )),
        galatBootstrapProvider
            .overrideWithValue('Gagal menyiapkan koneksi ke Supabase'),
      ],
      child: const ZyStockApp(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Gagal menyiapkan koneksi ke Supabase'), findsOneWidget);
    expect(find.textContaining('kunci-uji'), findsNothing);
  });
}
