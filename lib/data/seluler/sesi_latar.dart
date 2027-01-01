/// Sesi login untuk isolate latar, dan penyerahannya kembali ke app.
///
/// Refresh token hanya boleh dipakai sekali. Karena itu isolate latar hanya
/// menyegarkan bila access token sudah kedaluwarsa, menyimpan hasilnya sendiri
/// (ditunggu sampai tertulis), lalu memberi tahu isolate utama supaya memakai
/// sesi baru dan tidak mengulang token lama.
///
/// Token tidak pernah ditulis ke log.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../repositories/catatan_maju_repository_live.dart';
import '../repositories/harga_repository_live.dart';
import '../repositories/harga_siang_repository_live.dart';
import '../repositories/orbit_repository_live.dart';
import '../repositories/permintaan_analisa_repository.dart';
import '../repositories/ringkasan_repository_live.dart';
import '../repositories/swing_repository_live.dart';
import '../repositories/watchlist_repository_live.dart';
import '../supabase/secure_local_storage.dart';
import '../supabase/supabase_client_provider.dart';
import 'pemeriksa_malam.dart';

/// Nama port isolate utama di [IsolateNameServer].
const String _namaPort = 'zystock.latar';

/// Memberi tahu isolate utama (bila prosesnya hidup) ada sesi atau data baru.
void beriTahuIsolateUtama() =>
    IsolateNameServer.lookupPortByName(_namaPort)?.send(true);

/// Mendengarkan kabar dari isolate latar. Memanggil hasilnya melepas port.
void Function() dengarkanIsolateLatar(void Function() saatKabar) {
  final port = ReceivePort();
  IsolateNameServer.removePortNameMapping(_namaPort);
  IsolateNameServer.registerPortWithName(port.sendPort, _namaPort);
  port.listen((_) => saatKabar());
  return () {
    IsolateNameServer.removePortNameMapping(_namaPort);
    port.close();
  };
}

Session? _urai(String teks) {
  try {
    final j = jsonDecode(teks);
    return j is Map<String, dynamic> ? Session.fromJson(j) : null;
  } on Object {
    return null;
  }
}

/// Sesi tersimpan yang harus dipakai menggantikan [kini], atau null. Hanya sesi
/// akun yang sama dan lebih baru.
String? sesiLebihBaru(String? tersimpan, Session? kini) {
  if (tersimpan == null || kini == null) return null;
  final s = _urai(tersimpan);
  if (s == null || s.user.id != kini.user.id) return null;
  if (s.refreshToken == null || s.refreshToken == kini.refreshToken) {
    return null;
  }
  return (s.expiresAt ?? 0) > (kini.expiresAt ?? 0) ? tersimpan : null;
}

/// Apakah galat auth ini berarti pengguna harus masuk ulang.
bool sesiHabis(AuthException e) =>
    e is AuthSessionMissingException ||
    const {
      'refresh_token_not_found',
      'refresh_token_already_used',
      'session_not_found',
      'session_expired',
      'user_not_found',
      'user_banned',
    }.contains(e.code) ||
    e.message.contains('Refresh Token');

/// Di isolate utama: pakai sesi yang disegarkan isolate latar.
Future<void> pakaiSesiTersimpan(
  SupabaseClient klien,
  AppConfig config, {
  FlutterSecureStorage penyimpanan = const FlutterSecureStorage(),
}) async {
  try {
    final teks = await penyimpanan.read(
      key: kunciSesiDariUrl(config.supabaseUrl),
    );
    final baru = sesiLebihBaru(teks, klien.auth.currentSession);
    if (baru == null) return;
    await klien.auth.recoverSession(baru);
    // `recoverSession` untuk akun yang sama tidak memancarkan event, jadi
    // Realtime harus diberi token baru sendiri.
    await klien.realtime.setAuth(klien.auth.currentSession?.accessToken);
  } on Object {
    // Gagal di sini ditangani alur login biasa.
  }
}

/// Di isolate latar: klien baru dengan konfigurasi `--dart-define` yang sama
/// dan sesi dari penyimpanan aman.
Future<SesiLatar> bukaSesiLatar(
  AppConfig config, {
  FlutterSecureStorage penyimpanan = const FlutterSecureStorage(),
}) async {
  if (!config.siap || config.mode != ModeData.live) return const SesiTidakAda();
  final kunci = kunciSesiDariUrl(config.supabaseUrl);
  var teks = await penyimpanan.read(key: kunci);
  if (teks == null) return const SesiTidakAda();

  final klien = SupabaseClient(
    config.supabaseUrl,
    config.supabasePublishableKey,
    authOptions: AuthClientOptions(
      autoRefreshToken: false,
      pkceAsyncStorage: SecureGotrueAsyncStorage(penyimpanan: penyimpanan),
    ),
  );
  // Klien bisa menyegarkan sendiri di tengah bacaan bila token hampir habis:
  // token barunya juga harus tersimpan.
  var tersimpan = Future<void>.value();
  Future<void> simpan(Session s) => tersimpan = tersimpan.then((_) async {
    await penyimpanan.write(key: kunci, value: jsonEncode(s.toJson()));
    beriTahuIsolateUtama();
  });
  final langganan = klien.auth.onAuthStateChange.listen((e) {
    final s = e.session;
    if (e.event == AuthChangeEvent.tokenRefreshed && s != null) {
      unawaited(simpan(s).catchError((Object _) {}));
    }
  }, onError: (Object _) {});
  Future<void> tutup() async {
    try {
      await tersimpan;
    } on Object {
      // Gagal menulis: app memakai sesi lama.
    }
    await langganan.cancel();
    await klien.dispose();
  }

  Future<SesiLatar> gagal(SesiLatar hasil) async {
    await tutup();
    return hasil;
  }

  var sesi = _urai(teks);
  if (sesi == null) return await gagal(const SesiBerakhir());
  try {
    if (!sesi.isExpired) {
      await klien.auth.setInitialSession(teks);
    } else {
      final segar = (await klien.auth.refreshSession(sesi.refreshToken))
          .session;
      if (segar == null) return await gagal(const SesiBerakhir());
      sesi = segar;
      await simpan(segar);
    }
  } on AuthRetryableFetchException {
    return await gagal(const SesiTertunda());
  } on AuthException catch (e) {
    // Batas laju atau gangguan perantara bukan berarti sesinya habis.
    if (!sesiHabis(e)) return await gagal(const SesiTertunda());
    // Mungkin app baru saja menyegarkan lebih dulu: pakai hasilnya.
    teks = await penyimpanan.read(key: kunci);
    final lain = teks == null ? null : _urai(teks);
    if (lain == null || lain.isExpired) {
      return await gagal(const SesiBerakhir());
    }
    sesi = lain;
    await klien.auth.setInitialSession(teks!);
  } on Object {
    return await gagal(const SesiTertunda());
  }

  return SesiSiap(
    userId: sesi.user.id,
    sumber: SumberRingkasan(
      swing: SwingRepositoryLive(klien),
      watchlist: WatchlistRepositoryLive(klien),
      harga: HargaRepositoryLive(klien),
      ringkasan: RingkasanRepositoryLive(klien),
      orbit: OrbitRepositoryLive(klien),
      permintaan: PermintaanAnalisaRepositoryLive(klien),
      hargaSiang: HargaSiangRepositoryLive(klien),
      catatanMaju: CatatanMajuRepositoryLive(klien),
    ),
    tutup: tutup,
  );
}
