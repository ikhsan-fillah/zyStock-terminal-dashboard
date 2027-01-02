import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/buy_sell/tabel_peluang.dart' show SisiTitik;
import '../models/catatan_maju.dart';
import '../supabase/ambil_berhalaman.dart';
import 'catatan_maju_repository.dart';
import 'harian_saham_repository_live.dart';

/// SELECT baca-saja ke tabel sql/030 dan sql/034.
class CatatanMajuRepositoryLive implements CatatanMajuRepository {
  const CatatanMajuRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Null bila tabelnya belum ada (CM3).
  Future<T?> _baca<T>(Future<T> Function() baca) async {
    try {
      return await baca();
    } on PostgrestException catch (e) {
      if (HarianSahamRepositoryLive.tabelBelumAda(e)) return null;
      rethrow;
    }
  }

  @override
  Future<List<CalonHarian>> calon() async =>
      await _baca(() async {
        final baris = await ambilBerhalaman(
          (dari, sampai) => _klien
              .from(CalonHarian.tabel)
              .select(CalonHarian.kolomSelect)
              .order('kode', ascending: true)
              .order('sisi', ascending: true)
              .order('tanggal_titik', ascending: true)
              .range(dari, sampai),
        );
        return [for (final b in baris) CalonHarian.fromJson(b)];
      }) ??
      const [];

  @override
  Future<List<TitikSiang>?> titik() => _baca(() async {
    final baris = await ambilBerhalaman(
      (dari, sampai) => _klien
          .from(TitikSiang.tabel)
          .select(TitikSiang.kolomSelect)
          .order('kode', ascending: true)
          .order('sisi', ascending: true)
          .range(dari, sampai),
    );
    return [for (final b in baris) TitikSiang.fromJson(b)];
  });

  @override
  Future<MalamCatatan?> malam() => _baca<MalamCatatan?>(() async {
    final baris = await _klien
        .from(MalamCatatan.tabel)
        .select(MalamCatatan.kolomSelect)
        .order('tanggal', ascending: false)
        .limit(1);
    return baris.isEmpty ? null : MalamCatatan.fromJson(baris.first);
  });

  /// CM26. Saringan lingkup memakai penanda saat catatan lahir.
  PostgrestFilterBuilder<T> _saring<T>(
    PostgrestFilterBuilder<T> q,
    SaringanCatatan s,
  ) {
    var h = q;
    if (s.lingkup == LingkupDaftar.watchlist) h = h.eq('di_watchlist', true);
    if (s.lingkup == LingkupDaftar.broker) h = h.eq('di_broker', true);
    final jenis = s.jenis;
    if (jenis != null) {
      h = h.eq(
        'jenis',
        jenis == JenisCatatan.terkuat ? 'terkuat' : 'titik_balik',
      );
    }
    final sisi = s.sisi;
    if (sisi != null) h = h.eq('sisi', sisi == SisiTitik.buy ? 'BUY' : 'SELL');
    if (s.status == StatusSaring.selesai) h = h.eq('status', 'selesai');
    if (s.status == StatusSaring.berjalan) {
      h = h.inFilter('status', const ['menunggu', 'berjalan']);
    }
    return h;
  }

  @override
  Future<List<CatatanMaju>> catatan(SaringanCatatan s, {int dari = 0}) async =>
      await _baca(() async {
        final baris =
            await _saring(
                  _klien.from(CatatanMaju.tabel).select(CatatanMaju.kolomSelect),
                  s,
                )
                .order('tanggal_lahir', ascending: false)
                .order('id', ascending: false)
                .range(dari, dari + barisPerHalamanCatatan - 1);
        return [for (final b in baris) CatatanMaju.fromJson(b)];
      }) ??
      const [];

  @override
  Future<HitungCatatan> hitung(SaringanCatatan s) async =>
      await _baca(() async {
        Future<int> banyak(String? status) {
          var q = _saring(
            _klien.from(CatatanMaju.tabel).count(CountOption.exact),
            s,
          );
          if (status != null) q = q.eq('status', status);
          return q;
        }

        final n = await Future.wait([
          banyak(null),
          banyak('selesai'),
          banyak('dihentikan'),
        ]);
        return (total: n[0], selesai: n[1], dihentikan: n[2]);
      }) ??
      (total: 0, selesai: 0, dihentikan: 0);

  @override
  Future<List<CatatanMaju>> terkuat() async =>
      await _baca(() async {
        final baris = await _klien
            .from(CatatanMaju.tabel)
            .select(CatatanMaju.kolomSelect)
            .eq('jenis', 'terkuat')
            .order('tanggal_lahir', ascending: false)
            .order('id', ascending: false)
            .limit(20);
        return [for (final b in baris) CatatanMaju.fromJson(b)];
      }) ??
      const [];

  @override
  Future<List<RingkasCatatan>> ringkas() async =>
      await _baca(() async {
        final baris = await _klien
            .from(RingkasCatatan.tabel)
            .select(RingkasCatatan.kolomSelect);
        return [for (final b in baris) RingkasCatatan.fromJson(b)];
      }) ??
      const [];

  @override
  Future<List<KetepatanCatatan>> ketepatan() async =>
      await _baca(() async {
        final baris = await _klien
            .from(KetepatanCatatan.tabel)
            .select(KetepatanCatatan.kolomSelect);
        return [for (final b in baris) KetepatanCatatan.fromJson(b)];
      }) ??
      const [];
}
