import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/data/repositories/repositori_auth.dart';

/// Repositori auth tiruan untuk uji: bisa diatur hasil login-nya dan
/// memancarkan perubahan sesi.
class AuthTiruan implements RepositoriAuth {
  AuthTiruan({this.sesi, this.hasilMasuk = const LoginGagal(GalatLogin.kredensialSalah)});

  SesiPengguna? sesi;
  HasilLogin hasilMasuk;
  Completer<void>? tahan;

  final _kontrol = StreamController<SesiPengguna?>.broadcast();
  final panggilanMasuk = <({String email, String kataSandi})>[];
  int panggilanKeluar = 0;

  @override
  SesiPengguna? get sesiSaatIni => sesi;

  @override
  Stream<SesiPengguna?> get perubahanSesi => _kontrol.stream;

  void pancarkan(SesiPengguna? baru) {
    sesi = baru;
    _kontrol.add(baru);
  }

  @override
  Future<HasilLogin> masuk(
      {required String email, required String kataSandi}) async {
    panggilanMasuk.add((email: email, kataSandi: kataSandi));
    await tahan?.future;
    final hasil = hasilMasuk;
    if (hasil is LoginBerhasil) sesi = hasil.sesi;
    return hasil;
  }

  @override
  Future<void> keluar() async {
    panggilanKeluar++;
    sesi = null;
  }
}

/// Membungkus [anak] dalam ProviderScope mode live dengan [auth] tiruan.
Widget bungkusLive(AuthTiruan auth, Widget anak) => ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(const AppConfig(
          supabaseUrl: 'https://contoh.invalid',
          supabasePublishableKey: 'kunci-uji',
          modeMentah: 'live',
        )),
        repositoriAuthProvider.overrideWithValue(auth),
        // Layar Utama membaca harga dan watchlist; tanpa Supabase pakai contoh.
        hargaRepositoryProvider
            .overrideWithValue(const HargaRepositoryContoh()),
        watchlistRepositoryProvider
            .overrideWithValue(const WatchlistRepositoryContoh()),
      ],
      child: anak,
    );
