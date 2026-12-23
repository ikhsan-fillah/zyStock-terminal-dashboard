import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/json_helper.dart';
import '../models/swing_analisa.dart';
import '../models/swing_status.dart';
import '../supabase/ambil_berhalaman.dart';
import 'harian_saham_repository_live.dart';
import 'swing_repository.dart';

/// Implementasi live [SwingRepository]. Hanya membaca; RLS membatasi ke baris
/// milik pengguna yang sedang login.
///
/// Sumber tunggal: `swing_analisa` (skema B1, dibuat 23 Nov 2026), berisi level,
/// keyakinan, argumen, dan hasil sebagai kolom. Catatan teks bebas di
/// `analysis_result` tidak dibaca (permintaan Ikhsan 24 Nov 2026): level tidak
/// pernah diambil dari teks.
class SwingRepositoryLive implements SwingRepository {
  /// Nama tabel skema B1.
  static const String tabelSwingAnalisa = 'swing_analisa';

  /// Kolom untuk `select(...)` pada [tabelSwingAnalisa].
  static const String kolomSwingAnalisa =
      'id, ticker, tanggal, bias, arah, zona_bawah, zona_atas, sl, tp1, tp2, '
      'keyakinan, argumen, syarat_batal, level_batal, menggantikan_id, hasil, '
      'rule_version';

  /// Membuat repositori dari [_klien] yang sudah diinisialisasi.
  const SwingRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Menyusun analisa dari satu baris `swing_analisa`. Nilai yang tidak
  /// dikenali menjadi null, tidak ditebak. Keyakinan di luar 1 sampai 5 juga
  /// null.
  static SwingAnalisa dariSwingAnalisa(Map<String, dynamic> json) {
    final p = PembacaJson(tabelSwingAnalisa, json);
    final keyakinan = p.bulatOpsional('keyakinan');
    return SwingAnalisa(
      ticker: p.teks('ticker'),
      tanggal: p.tanggal('tanggal'),
      id: p.teksOpsional('id'),
      arah: ArahSwing.dariTeks(p.teksOpsional('arah')),
      levelBatal: p.desimalOpsional('level_batal'),
      menggantikanId: p.teksOpsional('menggantikan_id'),
      bias: _bias(p.teksOpsional('bias')),
      zonaBawah: p.desimalOpsional('zona_bawah'),
      zonaAtas: p.desimalOpsional('zona_atas'),
      sl: p.desimalOpsional('sl'),
      tp1: p.desimalOpsional('tp1'),
      tp2: p.desimalOpsional('tp2'),
      keyakinan: keyakinan != null && keyakinan >= 1 && keyakinan <= 5
          ? keyakinan
          : null,
      argumen: [
        for (final a in p.daftarOpsional('argumen') ?? const <dynamic>[])
          ?_argumen(a),
      ],
      syaratBatal: p.teksOpsional('syarat_batal'),
      hasil: _hasil(p.teksOpsional('hasil')),
      ruleVersion: p.teksOpsional('rule_version'),
    );
  }

  static BiasSwing? _bias(String? v) => switch (v) {
    'naik' => BiasSwing.naik,
    'menunggu_konfirmasi' => BiasSwing.menungguKonfirmasi,
    _ => null,
  };

  static HasilSwing? _hasil(String? v) => switch (v) {
    'berjalan' => HasilSwing.berjalan,
    'tp1' => HasilSwing.tp1,
    'tp2' => HasilSwing.tp2,
    'cut_loss' => HasilSwing.cutLoss,
    'sideways' => HasilSwing.sideways,
    _ => null,
  };

  /// Satu item `argumen` (jsonb): {"sumber": "...", "teks": "..."}.
  static ArgumenSwing? _argumen(Object? a) {
    if (a is! Map) return null;
    final sumber = switch (a['sumber']) {
      'teknikal' => SumberArgumen.teknikal,
      'ml' => SumberArgumen.ml,
      'broker' => SumberArgumen.broker,
      'konteks' => SumberArgumen.konteks,
      _ => null,
    };
    final teks = a['teks'];
    if (sumber == null || teks is! String) return null;
    return ArgumenSwing(sumber, teks);
  }

  @override
  Future<List<SwingAnalisa>> semua({
    int batas = SwingRepository.batasAnalisa,
  }) async {
    // Berhalaman: satu permintaan dibatasi server. `id` membuat urutannya unik.
    final baris = await ambilBerhalaman(
      (dari, sampai) => _klien
          .from(tabelSwingAnalisa)
          .select(kolomSwingAnalisa)
          .order('tanggal', ascending: false)
          .order('ticker', ascending: true)
          .order('id', ascending: true)
          .range(dari, sampai),
      maksBaris: batas,
    );
    // Kunci dedupe memuat `rule_version` (USULAN laporan-b0 pertanyaan 4):
    // baris analisa B dan baris versi lain pada tanggal yang sama sama-sama
    // tampil.
    final per = <String, SwingAnalisa>{};
    for (final b in baris) {
      final a = dariSwingAnalisa(b);
      per.putIfAbsent(a.kunci, () => a);
    }
    return per.values.toList();
  }

  /// Membaca `swing_status` (diterapkan 3 Des 2026, repo ML
  /// `sql/012_swing_status_dan_arah.sql`) dengan kolom eksplisit
  /// [SwingStatus.kolomSelect]. Hanya `select`; status dihitung fungsi SQL di
  /// database, bukan di aplikasi.
  @override
  Future<List<SwingStatus>> statusSemua() async {
    final baris = await ambilBerhalaman(
      (dari, sampai) => _klien
          .from(SwingStatus.tabel)
          .select(SwingStatus.kolomSelect)
          .order('tanggal_acuan', ascending: false)
          .order('ticker', ascending: true)
          .order('swing_id', ascending: true)
          .range(dari, sampai),
      maksBaris: SwingRepository.batasAnalisa,
    );
    return gabungKeputusan(baris, await _keputusan());
  }

  /// Baris `swing_keputusan`. Kosong bila tabelnya tidak ada, supaya
  /// aplikasi tetap berjalan seperti sebelumnya; galat lain diteruskan (tidak
  /// disamarkan sebagai "belum ada keputusan").
  Future<List<Map<String, dynamic>>> _keputusan() async {
    try {
      return await ambilBerhalaman(
        (dari, sampai) => _klien
            .from(SwingStatus.tabelKeputusan)
            .select(SwingStatus.kolomKeputusan)
            .order('tanggal', ascending: false)
            .order('swing_id', ascending: true)
            .range(dari, sampai),
        maksBaris: SwingRepository.batasAnalisa,
      );
    } on PostgrestException catch (e) {
      if (HarianSahamRepositoryLive.tabelBelumAda(e)) return const [];
      rethrow;
    }
  }

  /// Menempelkan baris [keputusan] ke baris [status] dengan `swing_id` sama.
  static List<SwingStatus> gabungKeputusan(
    List<Map<String, dynamic>> status,
    List<Map<String, dynamic>> keputusan,
  ) {
    final peta = {for (final k in keputusan) k['swing_id']: k};
    return [
      for (final b in status)
        SwingStatus.dariJson({
          ...b,
          SwingStatus.kunciKeputusan: peta[b['swing_id']],
        }),
    ];
  }
}
