/// Hitungan "n/10 hari ini" di footer: dibaca ulang saat hari WIB berganti
/// (G5) dan sesudah pembacaan yang gagal.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/analisa_b/deteksi_claude.dart';
import 'package:zystock/data/analisa_b/providers_penjalan_claude.dart';
import 'package:zystock/data/repositories/providers_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/jam_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/status_claude_code.dart';

import 'fake_analisa_b.dart';

class _Deteksi implements DeteksiClaude {
  @override
  Future<InfoClaude> deteksi({String? pathPengaturan}) async =>
      const InfoClaude(path: r'C:\alat\claude.exe', versi: '2.1.347');
}

/// Repositori yang pembacaan jumlahnya bisa dibuat gagal.
class _Toko extends TokoAnalisaUji {
  _Toko({super.terpakai});

  bool gagal = false;

  @override
  Future<int> jumlahAnalisaBHariIni() async {
    if (gagal) throw StateError('tidak terbaca');
    return super.jumlahAnalisaBHariIni();
  }
}

/// Kontainer dengan footer yang sedang ditonton.
Future<ProviderContainer> _tonton(_Toko toko, JamPalsu jam) async {
  final k = ProviderContainer(
    overrides: [
      analisaBRepositoryProvider.overrideWithValue(toko),
      jamAnalisaBProvider.overrideWithValue(jam),
      deteksiClaudeProvider.overrideWithValue(_Deteksi()),
      peringatanEnvTerlarangProvider.overrideWithValue(false),
    ],
  );
  addTearDown(k.dispose);
  k.listen(statusClaudeCodeProvider, (_, _) {});
  await _tenang(k);
  return k;
}

Future<void> _tenang(ProviderContainer k) async {
  for (var i = 0; i < 5; i++) {
    await k.pump();
    await Future<void>.delayed(Duration.zero);
  }
}

String? _ket(ProviderContainer k) =>
    k.read(statusClaudeCodeProvider).value?.keterangan;

/// 23.59 WIB, 16 Des 2026.
final _menjelangTengahMalam = DateTime.utc(2026, 12, 16, 16, 59);

void main() {
  test('lewat tengah malam WIB: hitungan kemarin dibaca ulang', () async {
    final toko = _Toko(terpakai: 10);
    final jam = JamPalsu(_menjelangTengahMalam);
    final k = await _tonton(toko, jam);
    expect(_ket(k), '10/10 hari ini');

    // Masih hari yang sama: tidak membaca ulang.
    final dibaca = toko.peristiwa.length;
    jam.maju(30);
    await _tenang(k);
    expect(toko.peristiwa.length, dibaca);

    toko.terpakai = 0;
    jam.maju(60);
    await _tenang(k);
    expect(_ket(k), '0/10 hari ini');
    expect(k.read(statusClaudeCodeProvider).value?.label, 'SIAP');
  });

  test('hari berganti tetapi gagal dibaca: "-", bukan angka kemarin', () async {
    final toko = _Toko(terpakai: 10);
    final jam = JamPalsu(_menjelangTengahMalam);
    final k = await _tonton(toko, jam);

    toko.gagal = true;
    jam.maju(120);
    await _tenang(k);
    expect(_ket(k), '-/10 hari ini');
  });

  test('pembacaan pertama gagal: dicoba lagi berkala', () async {
    final toko = _Toko(terpakai: 2)..gagal = true;
    final jam = JamPalsu(
      _menjelangTengahMalam.subtract(const Duration(hours: 6)),
    );
    final k = await _tonton(toko, jam);
    expect(_ket(k), '-/10 hari ini');

    toko.gagal = false;
    jam.maju(60);
    await _tenang(k);
    expect(_ket(k), '2/10 hari ini');
  });

  test('dibuang: tidak ada pencacah tersisa', () async {
    final jam = JamPalsu(_menjelangTengahMalam);
    final k = await _tonton(_Toko()..gagal = true, jam);
    k.dispose();
    expect(jam.pencacahAktif, 0);
  });
}
