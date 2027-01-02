import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/seluler/lapisan_cache.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/data/seluler/repositori_cache.dart';
import 'package:zystock/features/seluler/kontrol_cache.dart';
import 'package:zystock/features/utama/data_utama.dart';

import 'tiruan_seluler.dart';

final DateTime _sore = DateTime.utc(2026, 12, 4, 13, 14);

ProviderContainer _wadah(HargaTiruan harga, LapisanCache lapisan) {
  final wadah = ProviderContainer(
    overrides: [
      lapisanCacheProvider.overrideWithValue(lapisan),
      hargaRepositoryProvider.overrideWithValue(
        HargaRepositoryCache(harga, lapisan),
      ),
    ],
  );
  addTearDown(wadah.dispose);
  return wadah;
}

void main() {
  late LapisanCache lapisan;
  late HargaTiruan harga;
  late ProviderContainer wadah;

  setUp(() {
    harga = HargaTiruan();
    lapisan = LapisanCache(
      cache: cacheSementara(addTearDown),
      pemilik: () => 'pengguna-uji',
      sekarang: () => _sore,
    );
    addTearDown(lapisan.dispose);
    wadah = _wadah(harga, lapisan);
  });

  Future<Object?> bacaGalat() async {
    try {
      await wadah.read(barUtamaProvider(kodeIhsgYahoo).future);
      return null;
    } on Object catch (e) {
      return e;
    }
  }

  test('percobaan ulang yang berhasil menghapus tanda gagal lama', () async {
    harga.galat = const SocketException('putus');
    expect(await bacaGalat(), isA<SocketException>());
    expect(lapisan.offline, isTrue);

    harga.galat = null;
    await segarkanSemua(wadah);
    expect(lapisan.offline, isFalse);
    expect(lapisan.galatServer, isFalse);
  });

  test('tanda lama hilang SEBELUM permintaan baru selesai', () async {
    harga.galat = const SocketException('putus');
    await bacaGalat();
    expect(lapisan.offline, isTrue);

    // Server lambat: permintaan ulang menggantung.
    harga
      ..galat = null
      ..tahan = Completer<void>();
    final pesan = <bool>[];
    lapisan.addListener(() => pesan.add(lapisan.offline));
    unawaited(segarkanSemua(wadah));
    await pumpEventQueue();
    expect(lapisan.offline, isFalse, reason: 'banner mengikuti percobaan baru');
    expect(pesan, contains(false));

    harga.tahan!.complete();
    await pumpEventQueue();
    expect(lapisan.offline, isFalse);
  });

  test('percobaan ulang yang gagal lagi memasang tanda kembali', () async {
    harga.galat = const SocketException('putus');
    await bacaGalat();
    expect(lapisan.offline, isTrue);

    await segarkanSemua(wadah);
    expect(lapisan.offline, isTrue);
  });

  test('hapusTandaGagal menyisakan waktu ambil data lama', () async {
    await _baca(lapisan);
    await lapisan.cache.tungguTulis();
    final baru = _lapisanBaruDariCache(lapisan);
    await _baca(baru, galat: const SocketException('x'));
    await pumpEventQueue();
    expect(baru.offline, isTrue);
    expect(baru.diambilTertinggal, _sore);

    baru.hapusTandaGagal();
    expect(baru.offline, isFalse);
    expect(baru.sajian('bar|KKK|250')!.diambilPada, _sore);
  });
}

Future<String> _baca(LapisanCache l, {Object? galat}) => l.baca<String>(
  kunci: 'bar|KKK|250',
  dariServer: () async => galat == null ? 'ok' : throw galat,
  keJson: (v) => v,
  dariJson: (j) => j! as String,
);

LapisanCache _lapisanBaruDariCache(LapisanCache asal) {
  final l = LapisanCache(
    cache: asal.cache,
    pemilik: () => 'pengguna-uji',
    sekarang: () => _sore,
  );
  addTearDown(l.dispose);
  return l;
}
