/// WL1 sampai WL3: kolom `pilihan`, cadangan bila kolomnya belum ada, dan
/// repositori contoh yang tidak saling mengubah penanda.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/watchlist_galat.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/data/repositories/watchlist_repository_live.dart';

Map<String, dynamic> _baris(String kode, [bool? pilihan]) => {
  'id': kode,
  'ticker': kode,
  'is_active': true,
  'pilihan': ?pilihan,
};

void main() {
  group('WatchlistItem.pilihan', () {
    test('kolom tidak ada: null (bukan false)', () {
      expect(WatchlistItem.fromJson(_baris('BBCA')).pilihan, isNull);
    });

    test('kolom ada: dibaca apa adanya', () {
      expect(WatchlistItem.fromJson(_baris('BBCA', true)).pilihan, isTrue);
      expect(WatchlistItem.fromJson(_baris('BBCA', false)).pilihan, isFalse);
    });

    test('daftar kolom: baru memuat pilihan, cadangan tidak', () {
      expect(WatchlistItem.kolomSelect, contains('pilihan'));
      expect(WatchlistItem.kolomSelectLama, isNot(contains('pilihan')));
      expect(WatchlistItem.kolomSelectLama, contains('broker_collect'));
    });
  });

  group('WL2. muatDenganCadangan', () {
    test('kolom ada: satu panggilan, pilihan terbaca', () async {
      final kolom = <String>[];
      final item = await WatchlistRepositoryLive.muatDenganCadangan((
        k,
        dari,
        sampai,
      ) async {
        kolom.add(k);
        return dari == 0 ? [_baris('BBCA', true)] : [];
      });
      expect(item.single.pilihan, isTrue);
      expect(kolom.toSet(), {WatchlistItem.kolomSelect});
    });

    test('42703: diulang tepat sekali dengan kolom lama', () async {
      final kolom = <String>[];
      final item = await WatchlistRepositoryLive.muatDenganCadangan((
        k,
        dari,
        sampai,
      ) async {
        kolom.add(k);
        if (k == WatchlistItem.kolomSelect) {
          throw const PostgrestException(message: 'x', code: '42703');
        }
        return dari == 0 ? [_baris('BBCA')] : [];
      });
      expect(item.single.pilihan, isNull);
      expect(kolom.where((k) => k == WatchlistItem.kolomSelect), hasLength(1));
      expect(kolom.last, WatchlistItem.kolomSelectLama);
    });

    test('42703 juga pada kolom lama: diteruskan, tidak diulang lagi', () async {
      var panggil = 0;
      await expectLater(
        WatchlistRepositoryLive.muatDenganCadangan((k, dari, sampai) async {
          panggil++;
          throw const PostgrestException(message: 'x', code: '42703');
        }),
        throwsA(isA<PostgrestException>()),
      );
      expect(panggil, 2);
    });

    test('galat lain diteruskan tanpa ulang', () async {
      var panggil = 0;
      await expectLater(
        WatchlistRepositoryLive.muatDenganCadangan((k, dari, sampai) async {
          panggil++;
          throw const PostgrestException(message: 'x', code: '42501');
        }),
        throwsA(isA<PostgrestException>()),
      );
      expect(panggil, 1);
    });
  });

  group('WL1, WL3. repositori contoh', () {
    late WatchlistRepositoryContoh repo;
    setUp(() => repo = WatchlistRepositoryContoh());

    Future<WatchlistItem> baca(String kode) async => (await repo.baca(
      hanyaAktif: false,
    )).singleWhere((e) => e.ticker == kode);

    test('mulai dengan kolom pilihan ada dan belum dipilih', () async {
      expect((await baca('BBCA')).pilihan, isFalse);
    });

    test('empat keadaan, mengubah satu tidak mengubah yang lain', () async {
      await repo.ubahPilihan('BBCA', nilai: true); // Watchlist saja
      await repo.ubahBroker('CUAN', nilai: true); // Broker saja
      await repo.ubahPilihan('DOOH', nilai: true); // keduanya
      await repo.ubahBroker('DOOH', nilai: true);

      expect((await baca('BBCA')).pilihan, isTrue);
      expect((await baca('BBCA')).brokerCollect, isNot(true));
      expect((await baca('CUAN')).pilihan, isFalse);
      expect((await baca('CUAN')).brokerCollect, isTrue);
      expect((await baca('DOOH')).pilihan, isTrue);
      expect((await baca('DOOH')).brokerCollect, isTrue);
      expect((await baca('MMIX')).pilihan, isFalse);
      expect((await baca('MMIX')).brokerCollect, isNot(true));

      await repo.ubahBroker('DOOH', nilai: false);
      expect((await baca('DOOH')).pilihan, isTrue);
      await repo.ubahPilihan('CUAN', nilai: false);
      expect((await baca('CUAN')).brokerCollect, isTrue);
    });

    test('nonaktifkan lalu tambah lagi: penanda tetap, seperti server', () async {
      await repo.ubahPilihan('BBCA', nilai: true);
      await repo.ubahBroker('BBCA', nilai: true);
      await repo.nonaktifkan('BBCA');
      await repo.tambah('BBCA');
      expect((await baca('BBCA')).pilihan, isTrue);
      expect((await baca('BBCA')).brokerCollect, isTrue);
    });

    test('saham baru: belum dipilih', () async {
      await repo.tambah('TLKM');
      expect((await baca('TLKM')).pilihan, isFalse);
    });

    test('kode tak dikenal ditolak', () async {
      await expectLater(
        repo.ubahPilihan('ZZZZ', nilai: true),
        throwsA(isA<WatchlistGalat>()),
      );
    });
  });
}
