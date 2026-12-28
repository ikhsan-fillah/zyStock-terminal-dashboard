import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/core/watchlist/riwayat.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_galat.dart';
import 'package:zystock/data/repositories/watchlist_repository.dart';
import 'package:zystock/features/utama/data_utama.dart';
import 'package:zystock/features/watchlist/data_watchlist.dart';

class _WatchlistDenganB implements WatchlistRepository {
  _WatchlistDenganB(this._item);

  final List<WatchlistItem> _item;

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async => _item;

  @override
  Future<HasilTulisWatchlist> tambah(String kode) =>
      throw UnimplementedError();

  @override
  Future<void> nonaktifkan(String kode) => throw UnimplementedError();

  @override
  Future<void> ubahBroker(String kode, {required bool nilai}) =>
      throw UnimplementedError();

  @override
  Future<void> ubahPilihan(String kode, {required bool nilai}) =>
      throw UnimplementedError();
}

Future<int?> _jumlah(List<WatchlistItem> item) async {
  final c = ProviderContainer(overrides: [
    watchlistRepositoryProvider.overrideWithValue(_WatchlistDenganB(item)),
  ]);
  addTearDown(c.dispose);
  await c.read(watchlistProvider.future);
  return c.read(jumlahBrokerProvider);
}

void main() {
  group('WatchlistGalat.dari (pesan Indonesia, penyebab disimpan)', () {
    test('RLS 42501', () {
      final g = WatchlistGalat.dari(
          const PostgrestException(message: 'x', code: '42501'));
      expect(g.pesan, contains('RLS'));
      expect(g.pesan, contains('42501'));
      expect(g.penyebab, isA<PostgrestException>());
    });

    test('JWT kedaluwarsa menyuruh masuk ulang', () {
      final g = WatchlistGalat.dari(
          const PostgrestException(message: 'JWT expired', code: 'PGRST301'));
      expect(g.pesan, contains('Masuk ulang'));
    });

    test('galat database lain menyebut kodenya', () {
      final g = WatchlistGalat.dari(
          const PostgrestException(message: 'x', code: '23502'));
      expect(g.pesan, contains('23502'));
    });

    test('WL4. 23514 (pemicu batas Broker) memakai pesanBatasB', () {
      final g = WatchlistGalat.dari(
          const PostgrestException(message: 'x', code: '23514'));
      expect(g.pesan, pesanBatasB);
      expect(g.penyebab, isA<PostgrestException>());
    });

    test('jaringan putus', () {
      expect(WatchlistGalat.dari(const SocketException('x')).pesan,
          contains('koneksi internet'));
      expect(WatchlistGalat.dari(TimeoutException('x')).pesan,
          contains('koneksi internet'));
    });

    test('galat tak dikenal tetap berpesan Indonesia dan menyebut tipenya', () {
      final g = WatchlistGalat.dari(StateError('x'));
      expect(g.pesan, contains('StateError'));
      expect(g.pesan, contains('Coba lagi'));
    });

    test('WatchlistGalat tidak dibungkus ulang', () {
      const asli = WatchlistGalat('Pesan khusus.');
      expect(identical(WatchlistGalat.dari(asli), asli), isTrue);
    });
  });

  group('WatchlistItem.brokerCollect', () {
    test('kolom tidak ada: null (bukan false)', () {
      final w = WatchlistItem.fromJson(
          {'id': '1', 'ticker': 'BBCA', 'is_active': true});
      expect(w.brokerCollect, isNull);
    });

    test('kolom ada: dibaca apa adanya', () {
      final w = WatchlistItem.fromJson({
        'id': '1',
        'ticker': 'BBCA',
        'is_active': true,
        'broker_collect': true,
      });
      expect(w.brokerCollect, isTrue);
    });

    test('kolomSelect memuat broker_collect (kolom sudah ada, 22 Nov 2026)', () {
      expect(WatchlistItem.kolomSelect, contains('broker_collect'));
    });
  });

  group('jumlahBrokerProvider (Broker n/7 dari data)', () {
    test('kolom belum ada: null', () async {
      expect(
        await _jumlah(const [
          WatchlistItem(id: '1', ticker: 'BBCA', isActive: true),
        ]),
        isNull,
      );
    });

    test('kolom ada: menghitung yang true, 0 sungguhan tetap 0', () async {
      expect(
        await _jumlah(const [
          WatchlistItem(
              id: '1', ticker: 'BBCA', isActive: true, brokerCollect: true),
          WatchlistItem(
              id: '2', ticker: 'CUAN', isActive: true, brokerCollect: false),
          WatchlistItem(
              id: '3', ticker: 'DOOH', isActive: true, brokerCollect: true),
        ]),
        2,
      );
      expect(
        await _jumlah(const [
          WatchlistItem(
              id: '1', ticker: 'BBCA', isActive: true, brokerCollect: false),
        ]),
        0,
      );
    });
  });
}
