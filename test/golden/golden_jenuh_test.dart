// Golden tab Jenuh bawah (J2): Pantau, Berbalik, dan kosong (belum dihitung),
// selebar isi Detail pada 1280 px.
//
// Font uji adalah Ahem (kotak), jadi golden hanya menjaga tata letak dan warna.
// Lihat catatan di golden_1440x900_test.dart sebelum memperbarui.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/jenuh_bawah/tab_jenuh_bawah.dart';
import 'package:zystock/ui/tema/zy_scroll_behavior.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

import '../features/detail/jenuh_bawah/bantu_jenuh.dart';

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

Future<void> _golden(
  WidgetTester tester,
  String nama,
  String kode,
  List<PriceBar> bar,
) async {
  tester.view.physicalSize = const Size(1280, 520);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        hargaRepositoryProvider.overrideWithValue(
          HargaJenuh({kode: bar, '^JKSE': barIhsg(kini: 6900)}),
        ),
        sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
        // Hari yang sama dengan bar terakhir, supaya tidak basi.
        waktuSekarangProvider.overrideWithValue(
          bar.last.tradeDate.add(const Duration(hours: 14)),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buatTemaZy(),
        scrollBehavior: const ZyScrollBehavior(),
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(6),
            child: TabJenuhBawah(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/jenuh_$nama.png'),
  );
}

void main() {
  testWidgets('golden Jenuh bawah: Pantau', (t) async {
    await _golden(
      t,
      'pantau',
      'GOTO',
      barBerakhir('GOTO', KondisiJenuh.pantau),
    );
  });

  testWidgets('golden Jenuh bawah: Berbalik', (t) async {
    await _golden(
      t,
      'berbalik',
      'ADRO',
      barBerakhir('ADRO', KondisiJenuh.berbalik, umur: 2),
    );
  });

  testWidgets('golden Jenuh bawah: kosong', (t) async {
    await _golden(t, 'kosong', 'ADRO', barContoh('ADRO').sublist(300));
  });
}
