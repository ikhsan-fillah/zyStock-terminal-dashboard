// Golden 1440 x 900 untuk tab Orbit pada keadaan segar, kosong, dan basi (T4,
// T7, N12). Menjaga tata letak panel dan komposisi kanvas dari data uji tetap
// (bukan data pasar). Dibuat di Windows; platform lain bisa berbeda sedikit.
// Perbarui HANYA dengan sengaja lewat `flutter test --update-goldens
// test/golden/golden_orbit_test.dart`, lalu tinjau gambarnya. Jangan memakai
// --update-goldens di CI.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/data/repositories/orbit_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/router.dart';
import 'package:zystock/features/shell/rute.dart';

import '../features/orbit/orbit_data_uji.dart';
import '../features/shell/fake_harga.dart';

class _Repo implements OrbitRepository {
  _Repo(this.data);
  final OrbitSnapshot data;
  @override
  Future<OrbitSnapshot> baca() async => data;
}

Future<void> _buka(WidgetTester tester, OrbitSnapshot data) async {
  rutAwalUji = rutOrbit;
  addTearDown(() => rutAwalUji = rutIhsg);
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: 'sample',
          ),
        ),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        orbitRepositoryProvider.overrideWithValue(_Repo(data)),
      ],
      child: const RepaintBoundary(child: ZyStockApp()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('golden Orbit segar 1440x900', (tester) async {
    await _buka(tester, dataOrbitUji(awal: DateTime.utc(2026, 11, 17)));
    await expectLater(
      find.byType(ZyStockApp),
      matchesGoldenFile('goldens/orbit_segar.png'),
    );
  });

  testWidgets('golden Orbit kosong 1440x900', (tester) async {
    await _buka(
      tester,
      OrbitSnapshot(
        matahari: dataOrbitUji(n: 1, awal: DateTime.utc(2026, 11, 17)).matahari,
        saham: const [],
        sektor: sektorUji,
      ),
    );
    await expectLater(
      find.byType(ZyStockApp),
      matchesGoldenFile('goldens/orbit_kosong.png'),
    );
  });

  testWidgets('golden Orbit basi 1440x900', (tester) async {
    await _buka(tester, dataOrbitUji(awal: DateTime.utc(2026, 11, 11)));
    await expectLater(
      find.byType(ZyStockApp),
      matchesGoldenFile('goldens/orbit_basi.png'),
    );
  });
}
