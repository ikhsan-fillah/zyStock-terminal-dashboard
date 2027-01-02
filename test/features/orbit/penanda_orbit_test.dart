import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/core/watchlist/universe.dart';
import 'package:zystock/features/detail/panel_watchlist_detail.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/orbit/penanda_orbit.dart';

const _naik = SinyalSaham(label: LabelSinyal.naik, skor: 4, maks: 6);
const _turun = SinyalSaham(label: LabelSinyal.turun, skor: -4, maks: 6);
const _netral = SinyalSaham(label: LabelSinyal.netral, skor: 0, maks: 6);

const _bigAkum = AlasanPerhatian(
  JenisAlasan.big,
  'BIG ▲',
  arah: ArahKategori.akumulasi,
);
const _bigDist = AlasanPerhatian(
  JenisAlasan.big,
  'BIG ▼',
  arah: ArahKategori.distribusi,
);
const _ritelAkum = AlasanPerhatian(
  JenisAlasan.ritel,
  'RITEL ▲',
  arah: ArahKategori.akumulasi,
);

final _data = <BarisPemindai>[
  const BarisPemindai(kode: 'AAAA', sinyal: _naik, alasanServer: [_bigAkum]),
  const BarisPemindai(kode: 'BBBB', sinyal: _turun, alasanServer: [_bigDist]),
  const BarisPemindai(kode: 'CCCC', sinyal: _netral, alasanServer: []),
  // RITEL saja bukan label Orbit yang diminta (hanya Big).
  const BarisPemindai(kode: 'DDDD', alasanServer: [_ritelAkum]),
  const BarisPemindai(kode: 'EEEE', sinyal: SinyalSaham()),
];

Widget _bungkus(Widget anak, {double lebar = 238}) => ProviderScope(
  overrides: [barisPemindaiProvider.overrideWith((ref) async => _data)],
  child: MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: lebar, child: anak),
      ),
    ),
  ),
);

void main() {
  testWidgets('ringkas: simbol Big dan sinyal sesuai data', (tester) async {
    await tester.pumpWidget(
      _bungkus(
        const Column(
          children: [
            PenandaOrbitRingkas(kode: 'AAAA', lebar: 22),
            PenandaOrbitRingkas(kode: 'BBBB', lebar: 22),
            PenandaOrbitRingkas(kode: 'CCCC', lebar: 22),
            PenandaOrbitRingkas(kode: 'DDDD', lebar: 22),
            PenandaOrbitRingkas(kode: 'EEEE', lebar: 22),
            PenandaOrbitRingkas(kode: 'ZZZZ', lebar: 22),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('▲'), findsOneWidget);
    expect(find.text('▼'), findsOneWidget);
    expect(find.text('↗'), findsOneWidget);
    expect(find.text('↘'), findsOneWidget);
    // NETRAL, RITEL saja, sinyal belum terhitung, dan kode tak dikenal:
    // tidak ada label.
    expect(find.text('→'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('label: teks dan simbol, tanpa penanda tidak menggambar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _bungkus(
        const Column(
          children: [
            PenandaOrbitLabel(kode: 'AAAA'),
            PenandaOrbitLabel(kode: 'BBBB'),
            PenandaOrbitLabel(kode: 'CCCC'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('▲ Big akum.'), findsOneWidget);
    expect(find.text('↗ Sinyal naik'), findsOneWidget);
    expect(find.text('▼ Big dist.'), findsOneWidget);
    expect(find.text('↘ Sinyal turun'), findsOneWidget);
    expect(find.textContaining('NETRAL'), findsNothing);
  });

  testWidgets('baris watchlist tidak overflow di lebar 276 dan memuat tanda', (
    tester,
  ) async {
    await tester.pumpWidget(
      _bungkus(
        BarisWatchlistDetail(
          // Riwayat kurang dari minimum: baris backfill, tanpa baca bar harga.
          baris: const BarisUniverse(kode: 'AAAA', nBars: 5),
          onB: () {},
          onBintang: () {},
          onHapus: () {},
        ),
        lebar: 276 - 16,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('▲'), findsOneWidget);
    expect(find.text('↗'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
