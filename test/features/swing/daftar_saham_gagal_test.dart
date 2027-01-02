// Data swing gagal dibaca: baris daftar menulis "-" (aturan d), bukan "BELUM".
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/swing_repository.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/swing/daftar_saham_swing.dart';

import '../shell/fake_harga.dart';

class _Gagal implements SwingRepository {
  @override
  Future<List<SwingAnalisa>> semua({
    int batas = SwingRepository.batasAnalisa,
  }) async => throw Exception('uji');

  @override
  Future<List<SwingStatus>> statusSemua() async => const [];
}

void main() {
  testWidgets('gagal dibaca: baris tidak menulis BELUM', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(
              supabaseUrl: '',
              supabasePublishableKey: '',
              modeMentah: 'sample',
            ),
          ),
          hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
          swingRepositoryProvider.overrideWithValue(_Gagal()),
        ],
        child: const ZyStockApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(TabHalaman))).go(rutSwing);
    await tester.pumpAndSettle();
    final daftar = find.byType(DaftarSahamSwing);
    expect(daftar, findsOneWidget);
    expect(
      find.descendant(of: daftar, matching: find.text('BELUM')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: daftar,
        matching: find.text('belum pernah dianalisa'),
      ),
      findsNothing,
    );
  });
}
