import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/data/repositories/repositori_auth.dart';
import 'package:zystock/data/repositories/repositori_auth_live.dart';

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
}
