import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/broker/perhatian.dart';
import '../../core/orbit/orbit_model.dart';
import '../models/json_helper.dart';
import '../supabase/ambil_berhalaman.dart';
import 'harian_saham_repository_live.dart';
import 'orbit_repository.dart';

/// Implementasi live [OrbitRepository]. Membaca view `v_orbit_harian` (semua
/// 11 hari, per halaman karena PostgREST memotong 1.000 baris), tabel
/// `sektor_master` dan `emiten_sektor`. Kolom diverifikasi lewat
/// `information_schema` 23 Nov 2026 (kontrak PR #3).
class OrbitRepositoryLive implements OrbitRepository {
  /// Membuat repositori dari [klien].
  const OrbitRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Kolom `v_orbit_harian` yang dibaca.
  static const String kolom =
      'kode, hari_ke, tanggal, tutup, ubah_pct, ma20, ma50, vs_ma20_pct, '
      'vs_ma50_pct, stoch_k, stoch_d, vol_rasio, perhatian_alasan, c20, '
      'm2050, kd, ms, m0, vc, cb, cr, skor, maks, sinyal, ada_broker';

  /// Satu baris view menjadi [OrbitHari]. Nilai null tetap null.
  static OrbitHari susunHari(Map<String, dynamic> b) {
    final ubah = toDoubleOrNull(b['ubah_pct']);
    final alasan = b['perhatian_alasan'];
    return OrbitHari(
      tanggal: toDateOrNull(b['tanggal']),
      tutup: toDoubleOrNull(b['tutup']),
      ubahPct: ubah,
      ma20: toDoubleOrNull(b['ma20']),
      ma50: toDoubleOrNull(b['ma50']),
      vsMa20Pct: toDoubleOrNull(b['vs_ma20_pct']),
      vsMa50Pct: toDoubleOrNull(b['vs_ma50_pct']),
      stochK: toDoubleOrNull(b['stoch_k']),
      volRasio: toDoubleOrNull(b['vol_rasio']),
      alasan: alasanDariServer(alasan is String ? alasan : null, ubahPct: ubah),
      sinyal: HarianSahamRepositoryLive.sinyalDariBaris(b),
    );
  }

  /// Menyusun snapshot dari baris view [harian], [sektor], dan [emiten].
  /// Baris tanpa kode atau dengan `hari_ke` di luar 0 sampai 10 diabaikan.
  /// Kode `IHSG` menjadi matahari, bukan saham.
  static OrbitSnapshot susun({
    required List<Map<String, dynamic>> harian,
    required List<Map<String, dynamic>> sektor,
    required List<Map<String, dynamic>> emiten,
  }) {
    final peta = <String, List<OrbitHari?>>{};
    for (final b in harian) {
      final kode = b['kode'];
      final k = toIntOrNull(b['hari_ke']);
      if (kode is! String || kode.isEmpty) continue;
      if (k == null || k < 0 || k >= jumlahHariOrbit) continue;
      final hari = peta.putIfAbsent(
        kode,
        () => List<OrbitHari?>.filled(jumlahHariOrbit, null),
      );
      hari[k] = susunHari(b);
    }
    final sektorKode = <String, String>{
      for (final e in emiten)
        if (e['kode'] is String && e['sektor_id'] is String)
          e['kode'] as String: e['sektor_id'] as String,
    };
    final kodeUrut = peta.keys.toList()..sort();
    return OrbitSnapshot(
      matahari: peta[kodeIhsgOrbit] == null
          ? null
          : OrbitSaham(kode: kodeIhsgOrbit, hari: peta[kodeIhsgOrbit]!),
      saham: [
        for (final kode in kodeUrut)
          if (kode != kodeIhsgOrbit)
            OrbitSaham(
              kode: kode,
              hari: peta[kode]!,
              sektorId: sektorKode[kode],
            ),
      ],
      sektor: [
        for (final s in sektor)
          if (s['id'] is String)
            OrbitSektor(
              id: s['id'] as String,
              nama: s['nama'] is String
                  ? s['nama'] as String
                  : s['id'] as String,
              urut: toIntOrNull(s['urut']) ?? 99,
            ),
      ]..sort((a, b) => a.urut.compareTo(b.urut)),
    );
  }

  @override
  Future<OrbitSnapshot> baca() async {
    try {
      final harian = await ambilBerhalaman(
        (dari, sampai) => _klien
            .from('v_orbit_harian')
            .select(kolom)
            .order('kode', ascending: true)
            .order('hari_ke', ascending: true)
            .range(dari, sampai),
        maksBaris: 20000,
      );
      final sektor = await ambilBerhalaman(
        (dari, sampai) => _klien
            .from('sektor_master')
            .select('id, nama, urut')
            .order('urut', ascending: true)
            .range(dari, sampai),
        maksBaris: 100,
      );
      final emiten = await ambilBerhalaman(
        (dari, sampai) => _klien
            .from('emiten_sektor')
            .select('kode, sektor_id')
            .order('kode', ascending: true)
            .range(dari, sampai),
        maksBaris: 5000,
      );
      return susun(harian: harian, sektor: sektor, emiten: emiten);
    } on PostgrestException catch (e) {
      if (HarianSahamRepositoryLive.tabelBelumAda(e)) {
        return OrbitSnapshot.kosong;
      }
      rethrow;
    }
  }
}
