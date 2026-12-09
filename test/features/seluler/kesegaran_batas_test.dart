import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/seluler/lapisan_cache.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/data/seluler/repositori_cache.dart';
import 'package:zystock/features/seluler/data_ihsg_seluler.dart';
import 'package:zystock/features/utama/data_utama.dart';

import 'tiruan_seluler.dart';

/// Bar cepat, kesegaran tidak pernah selesai (server tiruan yang menggantung).
class _KesegaranMenggantung implements HargaRepository {
  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async =>
      barIhsg();

  @override
  Future<FreshnessRow?> kesegaran(String ticker) =>
      Completer<FreshnessRow?>().future;
}

void main() {
  test('batas tunggu kesegaran bawaan 8 detik (K-R4)', () {
    expect(batasTungguKesegaran, const Duration(seconds: 8));
  });

  test(
    'kesegaran yang tidak pernah selesai tidak menahan ringkasan IHSG',
    () async {
      final lapisan = LapisanCache(
        cache: cacheSementara(addTearDown),
        pemilik: () => 'pengguna-uji',
      );
      addTearDown(lapisan.dispose);
      final wadah = ProviderContainer(
        overrides: [
          lapisanCacheProvider.overrideWithValue(lapisan),
          waktuSekarangProvider.overrideWithValue(jumatMalam),
          hargaRepositoryProvider.overrideWithValue(
            HargaRepositoryCache(
              _KesegaranMenggantung(),
              lapisan,
              batasKesegaran: const Duration(milliseconds: 60),
            ),
          ),
        ],
      );
      addTearDown(wadah.dispose);

      final langganan = wadah.listen(ringkasanIhsgProvider, (_, _) {});
      addTearDown(langganan.close);
      await wadah.read(barUtamaProvider(kodeIhsgYahoo).future);

      // Selama batas belum lewat: memuat (tag tidak berkedip).
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(wadah.read(ringkasanIhsgProvider).isLoading, isTrue);

      // Sesudah batas: bar IHSG tampil, status "sebagian", bukan menggantung.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final hasil = wadah.read(ringkasanIhsgProvider);
      expect(hasil.hasValue, isTrue);
      expect(hasil.value!.tutup, 7412.35);
      expect(hasil.value!.status, FreshnessStatus.sebagian);
      // Batas waktu kesegaran bukan alasan banner (REV1 dan REV2).
      expect(lapisan.offline, isFalse);
      expect(lapisan.galatServer, isFalse);
    },
  );
}
