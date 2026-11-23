import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/broker/perhatian.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/pemindai/sinyal.dart';
import '../models/json_helper.dart';
import '../supabase/ambil_berhalaman.dart';
import 'harian_saham_repository.dart';

/// Implementasi live [HarianSahamRepository]. Membaca view `v_orbit_harian`
/// (hari bursa terbaru per kode: `hari_ke = 0`) dengan nama kolom yang
/// DIVERIFIKASI lewat `information_schema` dan SELECT baca-saja pada 23 Nov
/// 2026 (kontrak PR #3 thread ML, `docs/kontrak-fitur-tambahan.md`).
///
/// Kode `IHSG` (sama dengan kode berita; di tabel harga `^JKSE`) ada di view
/// tetapi bukan saham, jadi dibuang dari daftar Pemindai dan Peta panas.
/// Hari tanpa data memberi baris dengan angka NULL; null tetap null.
///
/// Bila view-nya belum ada, galat "tabel tidak ditemukan" dibaca sebagai
/// daftar kosong (panel menulis "belum ada angka harian"); galat lain
/// dilempar.
class HarianSahamRepositoryLive implements HarianSahamRepository {
  /// Membuat repositori dari [klien].
  const HarianSahamRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Kode IHSG pada view (bukan `^JKSE`).
  static const String kodeIhsgView = 'IHSG';

  /// Kolom yang dibaca (semuanya ada pada view nyata).
  static const String kolom =
      'kode, tanggal, tutup, ubah_pct, vs_ma20_pct, vs_ma50_pct, stoch_k, '
      'vol_rasio, perhatian_alasan, c20, m2050, kd, ms, m0, vc, cb, cr, skor, '
      'maks, sinyal, ada_broker';

  /// Apakah [galat] berarti tabel atau view-nya belum ada (PostgREST
  /// `PGRST205`, Postgres `42P01`). VERIFIKASI kodenya saat ada kesempatan
  /// membaca view yang belum ada lewat API.
  static bool tabelBelumAda(Object galat) {
    if (galat is! PostgrestException) return false;
    final kode = galat.code;
    if (kode == 'PGRST205' || kode == '42P01') return true;
    final pesan = galat.message.toLowerCase();
    return pesan.contains('schema cache') || pesan.contains('does not exist');
  }

  /// Mengubah baris view menjadi [BarisPemindai]. Baris tanpa kode dan baris
  /// IHSG diabaikan. Nilai null tetap null (tidak jadi 0). Kategori broker
  /// tidak dibaca di sini (S3: rentang belum bermakna), jadi null.
  static List<BarisPemindai> susun(List<Map<String, dynamic>> baris) => [
    for (final b in baris)
      if (b['kode'] is String &&
          (b['kode'] as String).isNotEmpty &&
          b['kode'] != kodeIhsgView)
        BarisPemindai(
          kode: b['kode'] as String,
          tanggal: toDateOrNull(b['tanggal']),
          tutup: toDoubleOrNull(b['tutup']),
          ubahPct: toDoubleOrNull(b['ubah_pct']),
          vsMa20Pct: toDoubleOrNull(b['vs_ma20_pct']),
          vsMa50Pct: toDoubleOrNull(b['vs_ma50_pct']),
          stochK: toDoubleOrNull(b['stoch_k']),
          volumeRasio: toDoubleOrNull(b['vol_rasio']),
          sinyal: sinyalDariBaris(b),
          // K3: alasan Perhatian dihitung server; app hanya menampilkan.
          alasanServer: alasanDariServer(
            b['perhatian_alasan'] is String
                ? b['perhatian_alasan'] as String
                : null,
            ubahPct: toDoubleOrNull(b['ubah_pct']),
          ),
        ),
  ];

  /// Sinyal dari satu baris `v_orbit_harian` (dipakai juga repositori Orbit).
  static SinyalSaham sinyalDariBaris(Map<String, dynamic> b) {
    int? komp(String k) {
      final n = toIntOrNull(b[k]);
      return n != null && n >= -1 && n <= 1 ? n : null;
    }

    return SinyalSaham(
      label: LabelSinyal.dari(b['sinyal']),
      skor: toIntOrNull(b['skor']),
      maks: toIntOrNull(b['maks']),
      adaBroker: toBoolOrNull(b['ada_broker']),
      c20: komp('c20'),
      m2050: komp('m2050'),
      kd: komp('kd'),
      ms: komp('ms'),
      m0: komp('m0'),
      vc: komp('vc'),
      cb: komp('cb'),
      cr: komp('cr'),
    );
  }

  @override
  Future<List<BarisPemindai>> semua() async {
    try {
      final baris = await ambilBerhalaman(
        (dari, sampai) => _klien
            .from('v_orbit_harian')
            .select(kolom)
            .eq('hari_ke', 0)
            .order('kode', ascending: true)
            .range(dari, sampai),
        maksBaris: 5000,
      );
      return susun(baris);
    } on PostgrestException catch (e) {
      if (tabelBelumAda(e)) return const [];
      rethrow;
    }
  }
}
