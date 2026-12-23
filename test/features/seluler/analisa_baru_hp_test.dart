// Analisa B yang disimpan di laptop harus muncul di HP tanpa ditarik manual:
// saat antrean "ke laptop" selesai, dan saat app dibuka lagi di akhir pekan.
// Semua data karangan.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/bersama/pembaru_live.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/permintaan_laptop.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/auth_repository.dart';
import 'package:zystock/data/repositories/permintaan_laptop_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/swing_repository.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/seluler/data_laptop_hp.dart';
import 'package:zystock/features/swing/data_swing.dart';

import '../shell/fake_auth.dart';
import 'pasang_seluler.dart';
import 'tiruan_seluler.dart';

class _Swing implements SwingRepository {
  int dibaca = 0;

  @override
  Future<List<SwingAnalisa>> semua({
    int batas = SwingRepository.batasAnalisa,
  }) async {
    dibaca++;
    return const [];
  }

  @override
  Future<List<SwingStatus>> statusSemua() async => const [];
}

class _Antrean implements PermintaanLaptopRepository {
  _Antrean(this.status);

  StatusLaptop status;

  @override
  Future<List<PermintaanLaptop>> terbaru(DateTime sejak) async => [
    PermintaanLaptop(
      id: 'a',
      jenis: JenisLaptop.b,
      ticker: 'BBCA',
      status: status,
      dibuat: DateTime.utc(2026, 12, 4, 13),
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProviderContainer _wadah(_Antrean antrean, _Swing swing) => ProviderContainer(
  overrides: [
    permintaanLaptopRepositoryProvider.overrideWithValue(antrean),
    swingRepositoryProvider.overrideWithValue(swing),
    selangSwingProvider.overrideWithValue(null),
  ],
);

void main() {
  testWidgets('antrean laptop menjadi selesai: analisa dibaca ulang sekali', (
    tester,
  ) async {
    final antrean = _Antrean(StatusLaptop.berjalan);
    final swing = _Swing();
    final wadah = _wadah(antrean, swing);
    wadah.listen(swingDasarProvider, (_, _) {});
    wadah.listen(permintaanLaptopProvider, (_, _) {});
    await tester.pump();
    await tester.pump();
    expect(swing.dibaca, 1);

    await tester.pump(selangPantauLaptop);
    await tester.pump();
    expect(swing.dibaca, 1, reason: 'masih berjalan');

    antrean.status = StatusLaptop.selesai;
    await tester.pump(selangPantauLaptop);
    await tester.pump();
    expect(swing.dibaca, 2);

    await wadah.read(permintaanLaptopProvider.notifier).muat();
    await tester.pump();
    expect(swing.dibaca, 2, reason: 'permintaan yang sama tidak diulang');
    wadah.dispose();
  });

  testWidgets('antrean sudah selesai saat kartu dibuka: analisa dibaca ulang', (
    tester,
  ) async {
    final swing = _Swing();
    final wadah = _wadah(_Antrean(StatusLaptop.selesai), swing);
    wadah.listen(swingDasarProvider, (_, _) {});
    await tester.pump();
    expect(swing.dibaca, 1);

    wadah.listen(permintaanLaptopProvider, (_, _) {});
    await tester.pumpAndSettle(const Duration(milliseconds: 1));
    expect(swing.dibaca, 2);
    wadah.dispose();
  });

  testWidgets('dibuka lagi di akhir pekan: analisa tetap dibaca ulang', (
    tester,
  ) async {
    final swing = _Swing();
    final harga = HargaTiruan();
    await pasangSeluler(
      tester,
      config: const AppConfig(
        supabaseUrl: 'https://contoh.invalid',
        supabasePublishableKey: 'kunci-uji',
        modeMentah: 'live',
      ),
      overrides: [
        ...overridePenyimpanan(
          cache: cacheSementara(addTearDown),
          pengaturan: null,
        ),
        authRepositoryProvider.overrideWithValue(
          AuthTiruan(sesi: const SesiPengguna(userId: 'pengguna-uji')),
        ),
        hargaAsalProvider.overrideWithValue(harga),
        swingAsalProvider.overrideWithValue(swing),
        // Sabtu 5 Des 2026; data terakhir Jumat, jadi tidak ada unduh ulang.
        waktuSekarangProvider.overrideWith(
          (ref) => DateTime.utc(2026, 12, 5, 3),
        ),
        pembaruLiveProvider.overrideWith((ref) {}),
      ],
    );
    await tester.tap(tombolTab('Analisa'));
    await tester.pumpAndSettle();
    final sebelumAnalisa = swing.dibaca;
    final sebelumHarga = harga.panggilanBar;
    expect(sebelumAnalisa, greaterThan(0));

    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();

    expect(swing.dibaca, greaterThan(sebelumAnalisa));
    expect(harga.panggilanBar, sebelumHarga, reason: 'harga tidak diunduh');
  });
}
