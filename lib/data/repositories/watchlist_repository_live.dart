import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/watchlist_item.dart';
import '../supabase/ambil_berhalaman.dart';
import 'watchlist_galat.dart';
import 'watchlist_repository.dart';

/// Implementasi live [WatchlistRepository]. Satu-satunya berkas yang boleh
/// menulis ke Supabase (CLAUDE.md aturan b), dan hanya ke tabel `watchlist`:
/// `insert` baris baru, `update is_active`, `update broker_collect`, dan
/// `update pilihan` (WL3). Tidak ada delete, upsert, rpc.
///
/// Pembaruan memakai `ticker`, bukan `id`: tipe kolom `id` belum tercatat
/// (A4 di permintaan-skema), dan RLS membatasi baris pada pemilik.
class WatchlistRepositoryLive implements WatchlistRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const WatchlistRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Membaca semua baris lewat [ambil] (berhalaman) dan memetakannya.
  static Future<List<WatchlistItem>> muat(
    Future<List<Map<String, dynamic>>> Function(int dari, int sampai) ambil,
  ) async {
    final baris = await ambilBerhalaman(ambil);
    return [for (final b in baris) WatchlistItem.fromJson(b)];
  }

  /// WL2. Membaca dengan kolom lengkap; bila database belum mengenal `pilihan`
  /// (kode 42703), diulang sekali dengan kolom lama. Galat lain diteruskan.
  static Future<List<WatchlistItem>> muatDenganCadangan(
    Future<List<Map<String, dynamic>>> Function(
      String kolom,
      int dari,
      int sampai,
    )
    ambil,
  ) async {
    try {
      return await muat(
        (dari, sampai) => ambil(WatchlistItem.kolomSelect, dari, sampai),
      );
    } on PostgrestException catch (e) {
      if (e.code != '42703') rethrow;
      return muat(
        (dari, sampai) => ambil(WatchlistItem.kolomSelectLama, dari, sampai),
      );
    }
  }

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) =>
      muatDenganCadangan(
        (kolom, dari, sampai) {
          final dasar = _klien.from(WatchlistItem.tabel).select(kolom);
          final saring = hanyaAktif ? dasar.eq('is_active', true) : dasar;
          // Urutan unik (ticker lalu id) supaya halaman tidak tumpang tindih.
          return saring
              .order('ticker', ascending: true)
              .order('id', ascending: true)
              .range(dari, sampai);
        },
      );

  @override
  Future<HasilTulisWatchlist> tambah(String kode) async {
    try {
      final ada = await _klien
          .from(WatchlistItem.tabel)
          .select('ticker, is_active')
          .eq('ticker', kode)
          .limit(1);
      if (ada.isNotEmpty) {
        if (ada.first['is_active'] == true) {
          return HasilTulisWatchlist.sudahAktif;
        }
        final diubah = await _klien
            .from(WatchlistItem.tabel)
            .update({'is_active': true})
            .eq('ticker', kode)
            .select('ticker');
        if (diubah.isEmpty) throw _tidakBerubah(kode);
        return HasilTulisWatchlist.diaktifkanKembali;
      }
      // `user_id` sengaja tidak dikirim: default `auth.uid()` di database.
      final baru = await _klien
          .from(WatchlistItem.tabel)
          .insert({'ticker': kode, 'is_active': true}).select('ticker');
      if (baru.isEmpty) throw _tidakBerubah(kode);
      return HasilTulisWatchlist.ditambahkan;
    } on PostgrestException catch (e) {
      // 23505 = pelanggaran unik: barisnya sudah ada (mis. dua klik cepat).
      if (e.code == '23505') return HasilTulisWatchlist.sudahAktif;
      throw WatchlistGalat.dari(e);
    } on WatchlistGalat {
      rethrow;
    } on Exception catch (e) {
      throw WatchlistGalat.dari(e);
    }
  }

  @override
  Future<void> nonaktifkan(String kode) async {
    try {
      final diubah = await _klien
          .from(WatchlistItem.tabel)
          .update({'is_active': false})
          .eq('ticker', kode)
          .eq('is_active', true)
          .select('ticker');
      if (diubah.isEmpty) {
        throw WatchlistGalat('$kode tidak ditemukan di watchlist aktif.');
      }
    } on WatchlistGalat {
      rethrow;
    } on Exception catch (e) {
      throw WatchlistGalat.dari(e);
    }
  }

  @override
  Future<void> ubahBroker(String kode, {required bool nilai}) async {
    try {
      final diubah = await _klien
          .from(WatchlistItem.tabel)
          .update({'broker_collect': nilai})
          .eq('ticker', kode)
          .eq('is_active', true)
          .select('ticker');
      if (diubah.isEmpty) throw _tidakBerubah(kode);
    } on WatchlistGalat {
      rethrow;
    } on Exception catch (e) {
      throw WatchlistGalat.dari(e);
    }
  }

  @override
  Future<void> ubahPilihan(String kode, {required bool nilai}) async {
    try {
      final diubah = await _klien
          .from(WatchlistItem.tabel)
          .update({'pilihan': nilai})
          .eq('ticker', kode)
          .eq('is_active', true)
          .select('ticker');
      if (diubah.isEmpty) throw _tidakBerubah(kode);
    } on WatchlistGalat {
      rethrow;
    } on Exception catch (e) {
      throw WatchlistGalat.dari(e);
    }
  }

  static WatchlistGalat _tidakBerubah(String kode) => WatchlistGalat(
        'Database tidak mengubah baris $kode. Kemungkinan izin (RLS) menolak '
        'penulisan; periksa di Supabase.',
      );
}
