import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/bersama/login_controller.dart';
import 'package:zystock/data/repositories/auth_repository.dart';
import 'package:zystock/data/repositories/auth_repository_live.dart';

void main() {
  group('klasifikasiGalatLogin', () {
    test('kredensial salah (kode invalid_credentials)', () {
      expect(
        klasifikasiGalatLogin(const AuthApiException('Invalid login credentials',
            statusCode: '400', code: 'invalid_credentials')),
        GalatLogin.kredensialSalah,
      );
    });

    test('tidak ada jaringan', () {
      expect(klasifikasiGalatLogin(AuthRetryableFetchException()),
          GalatLogin.tidakAdaJaringan);
      expect(klasifikasiGalatLogin(const SocketException('x')),
          GalatLogin.tidakAdaJaringan);
      expect(klasifikasiGalatLogin(TimeoutException('x')),
          GalatLogin.tidakAdaJaringan);
    });

    test('jawaban 5xx = server bermasalah, bukan tidak ada jaringan', () {
      for (final kode in ['500', '502', '503', '504', '520']) {
        expect(
          klasifikasiGalatLogin(AuthRetryableFetchException(statusCode: kode)),
          GalatLogin.serverBermasalah,
          reason: kode,
        );
      }
      expect(pesanGalatLogin(GalatLogin.serverBermasalah),
          'Server sedang bermasalah. Coba lagi beberapa saat lagi.');
    });

    test('galat API lain dan galat tak dikenal = tak terduga', () {
      expect(
        klasifikasiGalatLogin(const AuthApiException('terlalu sering',
            statusCode: '429', code: 'over_request_rate_limit')),
        GalatLogin.tidakTerduga,
      );
      expect(klasifikasiGalatLogin(StateError('x')), GalatLogin.tidakTerduga);
      expect(klasifikasiGalatLogin(const AuthException('x')),
          GalatLogin.tidakTerduga);
    });
  });

  // Bertumpu pada perilaku `gotrue`: kode status hanya diisi bila server
  // menjawab.
  test('masuk lewat gotrue asli: 504 dan putus jaringan dibedakan', () async {
    Future<GalatLogin> masukKe(
      Future<http.Response> Function(http.Request) server,
    ) async {
      final klien = SupabaseClient(
        'https://contoh.invalid',
        'bukan-kunci',
        authOptions: const AuthClientOptions(
          authFlowType: AuthFlowType.implicit,
          autoRefreshToken: false,
        ),
        httpClient: MockClient(server),
      );
      addTearDown(klien.dispose);
      final hasil = await AuthRepositoryLive(klien)
          .masuk(email: 'uji@contoh.invalid', kataSandi: 'bukan-sandi');
      return (hasil as LoginGagal).galat;
    }

    expect(
      await masukKe(
          (_) async => http.Response('<html>504 Gateway Time-out</html>', 504)),
      GalatLogin.serverBermasalah,
    );
    expect(
      await masukKe((_) async => throw http.ClientException('putus')),
      GalatLogin.tidakAdaJaringan,
    );
  });
}
