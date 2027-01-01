// M1: pemeriksa harga siang hanya hidup saat app HP di depan (MS2, MS3).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_siang.dart';
import 'package:zystock/bersama/pembaru_live.dart';
import 'package:zystock/features/seluler/app_seluler.dart';

import 'pasang_seluler.dart';

class _Siang extends SiangNotifier {
  int muatDipanggil = 0;

  @override
  Future<void> muat() {
    muatDipanggil++;
    return super.muat();
  }
}

Future<void> _ke(WidgetTester tester, List<AppLifecycleState> urutan) async {
  for (final s in urutan) {
    tester.binding.handleAppLifecycleStateChanged(s);
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('berhenti di belakang, jalan lagi sekali, tidak ganda', (
    tester,
  ) async {
    var dibuat = 0;
    var dibuang = 0;
    final siang = _Siang();
    await pasangSeluler(
      tester,
      overrides: [
        siangProvider.overrideWith(() => siang),
        pemeriksaSiangProvider.overrideWith((ref) {
          dibuat++;
          ref.onDispose(() => dibuang++);
        }),
      ],
    );
    final wadah = ProviderScope.containerOf(
      tester.element(find.byType(ZyStockSeluler)),
    );
    wadah.read(siangProvider);
    await tester.pumpAndSettle();
    expect((dibuat, dibuang), (1, 0));

    await _ke(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    expect((dibuat, dibuang), (1, 0), reason: 'panel notifikasi ditarik');

    final sebelum = siang.muatDipanggil;
    await _ke(tester, [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    expect(dibuang, 1);

    await _ke(tester, [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    expect(dibuat, 2);
    expect(siang.muatDipanggil, greaterThan(sebelum));

    // Kerangka hilang (keluar akun): pemeriksa ikut dibersihkan.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(dibuang, dibuat);
  });
}
