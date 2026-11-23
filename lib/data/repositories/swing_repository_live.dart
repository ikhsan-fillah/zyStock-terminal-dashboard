import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/analysis_result.dart';
import '../models/json_helper.dart';
import '../models/swing_analisa.dart';
import 'swing_repository.dart';

/// Implementasi live [SwingRepository]. Hanya membaca; RLS membatasi ke baris
/// milik pengguna yang sedang login.
///
/// Dua sumber, yang terstruktur lebih dulu:
/// 1. `swing_analisa` (skema B1, dibuat 23 Nov 2026): level, keyakinan,
///    argumen, dan hasil sebagai kolom. Ditulis dari sisi Claude/ML.
/// 2. `analysis_result` dengan `rule_version` diawali [prefiksRuleSwing]:
///    hanya teks `technical_note`, lewat [SwingAnalisa.catatan]. Level tidak
///    di-parse dari teks, jadi tetap "-".
///
/// Bila ticker dan tanggal sama, baris terstruktur yang dipakai.
class SwingRepositoryLive implements SwingRepository {
  /// Awalan `rule_version` untuk analisa swing Claude (bukan catatan ML).
  static const String prefiksRuleSwing = 'swing-claude';

  /// Nama tabel skema B1.
  static const String tabelSwingAnalisa = 'swing_analisa';

  /// Kolom untuk `select(...)` pada [tabelSwingAnalisa].
  static const String kolomSwingAnalisa =
      'ticker, tanggal, bias, zona_bawah, zona_atas, sl, tp1, tp2, '
      'keyakinan, argumen, syarat_batal, hasil';

  /// Membuat repositori dari [_klien] yang sudah diinisialisasi.
  const SwingRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Menyusun analisa dari satu baris `analysis_result` (catatan teks saja).
  static SwingAnalisa dari(AnalysisResult r) => SwingAnalisa(
    ticker: r.ticker,
    tanggal: r.tradeDate,
    catatan: r.technicalNote,
  );

  /// Menyusun analisa dari satu baris `swing_analisa`. Nilai yang tidak
  /// dikenali menjadi null, tidak ditebak. Keyakinan di luar 1 sampai 5 juga
  /// null.
  static SwingAnalisa dariSwingAnalisa(Map<String, dynamic> json) {
    final p = PembacaJson(tabelSwingAnalisa, json);
    final keyakinan = p.bulatOpsional('keyakinan');
    return SwingAnalisa(
      ticker: p.teks('ticker'),
      tanggal: p.tanggal('tanggal'),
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
  Future<List<SwingAnalisa>> semua({int batas = 200}) async {
    final terstruktur = await _klien
        .from(tabelSwingAnalisa)
        .select(kolomSwingAnalisa)
        .order('tanggal', ascending: false)
        .order('ticker', ascending: true)
        .limit(batas);
    final teks = await _klien
        .from(AnalysisResult.tabel)
        .select(AnalysisResult.kolomSelect)
        .like('rule_version', '$prefiksRuleSwing%')
        .order('trade_date', ascending: false)
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .limit(batas);
    final per = <String, SwingAnalisa>{};
    for (final b in terstruktur) {
      final a = dariSwingAnalisa(b);
      per.putIfAbsent(a.kunci, () => a);
    }
    for (final b in teks) {
      final a = dari(AnalysisResult.fromJson(b));
      per.putIfAbsent(a.kunci, () => a);
    }
    return per.values.toList();
  }
}
