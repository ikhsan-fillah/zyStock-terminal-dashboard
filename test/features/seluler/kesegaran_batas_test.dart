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
              // Longgar: di bawah beban, baca berkas cache bisa lama.
              batasKesegaran: const Duration(seconds: 2),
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
      await Future<void>.delayed(const Duration(milliseconds: 2500));
      final hasil = wadah.read(ringkasanIhsgProvider);
      expect(hasil.hasValue, isTrue);
      expect(hasil.value!.tutup, 7412.35);
      expect(hasil.value!.status, FreshnessStatus.sebagian);
      // Batas waktu kesegaran bukan alasan banner (REV1 dan REV2).
      expect(lapisan.offline, isFalse);
      expect(lapisan.galatServer, isFalse);
    },
  );

  test('tertinggal dihitung dari ref_date server, bukan jam HP (REV5)', () {
    // Jam HP: Senin 7 Des 2026 malam (jam HP bilang data Senin seharusnya ada).
    final senin = DateTime.utc(2026, 12, 7, 14);
    // Server baru punya sampai Jumat 4 Des: bar Jumat tidak tertinggal.
    final dariServer = ringkasIhsg(
      barIhsg(),
      segarIhsg(),
      senin,
      refDateTerpercaya: true,
    );
    expect(dariServer.tertinggal, 0);
    // Tanpa baris kesegaran (cadangan jam HP): tertinggal 1 hari bursa.
    final cadangan = ringkasIhsg(barIhsg(), null, senin);
    expect(cadangan.tertinggal, 1);
    // ref_date dari cache lama (tidak terpercaya): jam HP yang dipakai, jadi
    // HP tanpa jaringan tidak menampilkan data lama sebagai segar.
    final lama = ringkasIhsg(barIhsg(), segarIhsg(), senin);
    expect(lama.tertinggal, 1);
    expect(lama.status, FreshnessStatus.basi);
  });
}
