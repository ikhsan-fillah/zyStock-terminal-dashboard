// M3: tab IHSG malam dan siang (MI1 sampai MI8).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_siang.dart';
import 'package:zystock/core/pemindai/saham_bergerak.dart';
import 'package:zystock/core/seluler/susunan_ihsg.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/harga_siang.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/buy_sell/data_calon.dart';
import 'package:zystock/features/seluler/app_seluler.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart';
import 'package:zystock/features/seluler/panel_pasar_siang.dart';
import 'package:zystock/features/seluler/panel_petak_sinyal.dart';

import 'pasang_seluler.dart';

final _sekarang = DateTime.utc(2027, 1, 5, 6); // 13.00 WIB
final _hariIni = DateTime.utc(2027, 1, 5);

class _Data extends DataSiang {
  _Data(this.nilai, {super.harga}) : super(sekarang: _sekarang);

  final FreshnessStatus nilai;

  @override
  FreshnessStatus get status => nilai;
}

class _Siang extends SiangNotifier {
  _Siang(this.awal);

  final DataSiang awal;

  @override
  DataSiang build() => awal;

  @override
  Future<void> muat() async {}

  void ganti(DataSiang d) => state = d;
}

HargaSiang _harga(String kode, double persen) => HargaSiang(
  kode: kode,
  tanggal: _hariIni,
  waktuHarga: _sekarang,
  buka: 100,
  tinggi: 110,
  rendah: 90,
  harga: 100 + persen,
  volume: 10,
  tutupKemarin: 100,
  persen: persen,
  janggal: false,
  diambil: _sekarang,
);

DataSiang _segar() => _Data(
  FreshnessStatus.segar,
  harga: {
    for (final h in [_harga('BBCA', 4), _harga('BMRI', -5)]) h.kode: h,
  },
);

Future<ProviderContainer> _pasang(
  WidgetTester tester,
  _Siang siang, {
  List<Override> tambahan = const [],
}) async {
  await pasangSeluler(
    tester,
    ukuran: const Size(390, 844),
    overrides: [siangProvider.overrideWith(() => siang), ...tambahan],
  );
  return ProviderScope.containerOf(
    tester.element(find.byType(ZyStockSeluler)),
  );
}

void main() {
  testWidgets('MI1: mode berganti saat harga pertama masuk', (tester) async {
    final siang = _Siang(_Data(FreshnessStatus.kosong));
    await _pasang(tester, siang);
    expect(find.byType(KepalaIhsgSiang), findsNothing);

    siang.ganti(_segar());
    await tester.pumpAndSettle();
    // MI7: tanpa baris ^JKSE tetap tampil, memakai penutupan.
    expect(find.byType(KepalaIhsgSiang), findsOneWidget);
    expect(find.textContaining('Penutupan '), findsWidgets);
    expect(tester.takeException(), isNull);

    siang.ganti(_Data(FreshnessStatus.dimatikan));
    await tester.pumpAndSettle();
    expect(find.byType(KepalaIhsgSiang), findsNothing);
  });

  testWidgets('MI4: petak bergerak sama dengan sahamBergerak', (tester) async {
    final data = _segar();
    final wadah = await _pasang(tester, _Siang(data));
    final kode = wadah.read(kodeWatchlistSayaProvider).value!;
    final g = sahamBergerak(
      kode: kode,
      harga: data.harga,
      hariIni: data.hariIni,
      batas: batasGerakBawaan,
    );
    final petak = wadah.read(petakGerakProvider);
    expect(petak.naik, g.naik.sekarang.length);
    expect(petak.turun, g.turun.sekarang.length);
  });

  testWidgets('MI5: calon gagal dibaca = "-" tanpa galat', (tester) async {
    final wadah = await _pasang(
      tester,
      _Siang(_segar()),
      tambahan: [
        calonHarianProvider.overrideWith(
          (ref) => Future.error(StateError('tabel belum ada')),
        ),
      ],
    );
    final petak = wadah.read(petakCalonProvider);
    expect((petak.naik, petak.turun), (null, null));
    expect(tester.takeException(), isNull);
  });

  testWidgets('MI6: petak bisa disembunyikan', (tester) async {
    final wadah = await _pasang(tester, _Siang(_segar()));
    expect(find.byType(BagianPetakSinyal), findsOneWidget);
    wadah
        .read(susunanIhsgProvider.notifier)
        .atur(KartuTabIhsg.petakSinyal, tampil: false);
    await tester.pumpAndSettle();
    expect(find.byType(BagianPetakSinyal), findsNothing);
  });
}
