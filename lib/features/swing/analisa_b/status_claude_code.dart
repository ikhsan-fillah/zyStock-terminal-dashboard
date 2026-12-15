/// Status item "Claude Code" di bar status (B5, cangkang).
///
/// Memakai enum status tunggal (CLAUDE.md aturan e). Pemetaan USULAN, belum
/// disetujui Ikhsan; urutan prioritas dari atas ke bawah:
///
/// | Keadaan                                              | Status    | Tag         |
/// |------------------------------------------------------|-----------|-------------|
/// | claude.exe tidak ketemu atau versinya tidak terbaca  | kosong    | TIDAK ADA   |
/// | analisa sedang berjalan (termasuk membatalkan)       | sebagian  | BERJALAN    |
/// | variabel berawalan `ANTHROPIC_` ada di Windows (G7)  | dimatikan | PERINGATAN  |
/// | kuota harian penuh (n dari [batasHarianAnalisaB])    | dimatikan | KUOTA HABIS |
/// | ada, siap dipakai                                    | segar     | SIAP        |
///
/// G7: variabel itu membuat alur analisa menolak jalan (penyebab "kunci",
/// USULAN tahap alur), jadi statusnya dimatikan, bukan sekadar catatan.
/// [FreshnessStatus.basi] tidak dipakai: tidak ada data yang menua di sini.
/// Teks tag sengaja bukan kata bawaan status (lebih spesifik, dan bentuk ikon
/// ● ◐ ○ tetap menyertai, jadi warna bukan satu-satunya penanda, aturan f).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/status/freshness_status.dart';
import '../../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../../core/swing/analisa_b/lingkungan_claude.dart'
    show awalanEnvDibuang;
import '../../../data/analisa_b/deteksi_claude.dart';
import '../../../data/analisa_b/providers_penjalan_claude.dart';
import 'analisa_b_notifier.dart';
import 'keadaan_analisa_b.dart';

/// Tampilan satu item status "Claude Code".
class StatusClaudeCode {
  /// Membuat status.
  const StatusClaudeCode({
    required this.status,
    required this.label,
    required this.keterangan,
    required this.rincian,
  });

  /// Status tunggal (aturan e).
  final FreshnessStatus status;

  /// Teks tag (huruf besar).
  final String label;

  /// Keterangan pendek di samping tag. Tidak pernah kosong.
  final String keterangan;

  /// Penjelasan lengkap (tooltip).
  final String rincian;

  @override
  bool operator ==(Object other) =>
      other is StatusClaudeCode &&
      other.status == status &&
      other.label == label &&
      other.keterangan == keterangan &&
      other.rincian == rincian;

  @override
  int get hashCode => Object.hash(status, label, keterangan, rincian);

  @override
  String toString() => 'StatusClaudeCode($status, $label, $keterangan)';
}

/// Teks pemakaian harian; [terpakai] null (belum terbaca) ditulis "-"
/// (aturan d), bukan 0.
String teksPemakaianHariIni(int? terpakai) =>
    '${terpakai ?? '-'}/$batasHarianAnalisaB hari ini';

/// Memetakan keadaan menjadi tampilan. [info] hasil deteksi, [peringatanEnv]
/// true bila ada variabel berawalan `ANTHROPIC_` di environment induk (G7),
/// [keadaan] keadaan alur analisa, [terpakaiHariIni] jumlah analisa B hari
/// ini (null = belum terbaca).
StatusClaudeCode petaStatusClaudeCode({
  required InfoClaude info,
  required bool peringatanEnv,
  required KeadaanAnalisaB keadaan,
  int? terpakaiHariIni,
}) {
  // G7
  const teksEnv =
      'Ada variabel berawalan $awalanEnvDibuang di Windows. Analisa ditolak '
      'supaya tidak lewat tagihan API; hapus variabelnya lalu buka ulang '
      'aplikasi.';
  String rincian(String isi) => [
    isi,
    if (peringatanEnv) teksEnv,
    'Klik untuk mengatur lokasi claude.exe.',
  ].join('\n');

  if (!info.ada) {
    final sebab = info.path == null
        ? 'claude.exe tidak ditemukan'
        : 'versi tidak terbaca';
    return StatusClaudeCode(
      status: FreshnessStatus.kosong,
      label: 'TIDAK ADA',
      keterangan: sebab,
      rincian: rincian(
        info.path == null ? '$sebab.' : '$sebab dari ${info.path}.',
      ),
    );
  }
  final lokasi = 'Claude Code v${info.versi} di ${info.path}';
  if (keadaan is AnalisaBBerjalan) {
    return StatusClaudeCode(
      status: FreshnessStatus.sebagian,
      label: 'BERJALAN',
      keterangan: keadaan.membatalkan
          ? '${keadaan.ticker} · membatalkan'
          : '${keadaan.ticker} · tahap ${keadaan.tahap.nomor}/'
                '${TahapAnalisaB.values.length}',
      rincian: rincian(lokasi),
    );
  }
  if (peringatanEnv) {
    return StatusClaudeCode(
      status: FreshnessStatus.dimatikan,
      label: 'PERINGATAN',
      keterangan: 'ada $awalanEnvDibuang*',
      rincian: rincian(lokasi),
    );
  }
  final pemakaian = teksPemakaianHariIni(terpakaiHariIni);
  if (terpakaiHariIni != null && terpakaiHariIni >= batasHarianAnalisaB) {
    // G5
    return StatusClaudeCode(
      status: FreshnessStatus.dimatikan,
      label: 'KUOTA HABIS',
      keterangan: pemakaian,
      rincian: rincian(lokasi),
    );
  }
  return StatusClaudeCode(
    status: FreshnessStatus.segar,
    label: 'SIAP',
    keterangan: pemakaian,
    rincian: rincian(lokasi),
  );
}

/// Status "Claude Code" terkini: memuat selama deteksi pertama berjalan.
/// Jumlah hari ini hanya dibaca bila `claude` ada.
final statusClaudeCodeProvider = Provider<AsyncValue<StatusClaudeCode>>((ref) {
  return ref
      .watch(infoClaudeProvider)
      .when(
        skipLoadingOnReload: true,
        loading: () => const AsyncLoading<StatusClaudeCode>(),
        error: AsyncError<StatusClaudeCode>.new,
        data: (info) => AsyncData(
          petaStatusClaudeCode(
            info: info,
            peringatanEnv: ref.watch(peringatanEnvTerlarangProvider),
            keadaan: ref.watch(analisaBProvider),
            terpakaiHariIni: info.ada
                ? ref.watch(jumlahAnalisaBHariIniProvider).value
                : null,
          ),
        ),
      );
});
