/// Konstanta analisa swing otomatis versi B (desktop, claude.exe lokal).
///
/// Satu-satunya tempat angka dan nama ini ditulis (PUTUSAN Ikhsan 15 Des 2026
/// 14.55 WIB; rujukan: docs/2026-12-15/analisa-b/batasan-logika-analisa-b-2026-12-15.md).
/// Tes `konstanta_analisa_b_test.dart` memastikan nilai ini tidak diduplikasi
/// di tempat lain di `lib/`.
library;

/// Penanda versi aturan pada kolom `rule_version` di `swing_analisa`
/// (PUTUSAN 14.55 WIB). Sudah tertulis di SQL kebijakan insert; kalau diganti,
/// SQL juga harus diganti.
const String ruleVersionAnalisaB = 'swing-claude-cli-v1';

/// Batas analisa B per hari WIB (PUTUSAN 14.55 WIB). Analisa yang gagal tidak
/// dihitung (G5).
const int batasHarianAnalisaB = 5;

/// Batas waktu satu analisa (PUTUSAN 14.55 WIB; menggantikan usulan 6 menit).
const Duration batasWaktuAnalisaB = Duration(minutes: 3);

/// Ambang kemiringan MA20 untuk cek arah di validator (G14). Kemiringan di
/// dalam ambang ini berarti sideways.
/// PUTUSAN Ikhsan 16 Des 2026: cek aktif; nilai 0 USULAN.
const double ambangSidewaysMa20AnalisaB = 0.0;

/// Saklar isi prompt tambahan. Mati sampai AB4 (prompt sistem v2 dan
/// `rule_version` v2 naik bersamaan), supaya prompt v1 tidak berubah.
const bool sertakanTeknikalAnalisaB = false;
const bool sertakanBeritaAnalisaB = false;

/// Model yang dipakai (alias CLI claude).
const String modelAnalisaB = 'sonnet';

/// Zona waktu hari acuan batas harian (G5). WIB = UTC+7 tetap, tanpa DST.
const String zonaWaktuAnalisaB = 'Asia/Jakarta';
const Duration selisihWibAnalisaB = Duration(hours: 7);

/// Aset yang dikunci versinya (isi sama dengan aset/ Uji 4b di
/// docs/2026-12-15/analisa-b/). Ganti versi dengan berkas baru, jangan
/// mengubah isi berkas lama.
const String versiAsetAnalisaB = 'v1';
const String pathAsetSistemAnalisaB = 'assets/analisa_b/sistem_swing.v1.txt';
const String pathAsetSkemaAnalisaB = 'assets/analisa_b/skema_swing.v1.json';

/// Nama berkas di folder kerja sementara saat claude dijalankan.
const String namaBerkasSistemAnalisaB = 'sistem_swing.txt';
const String namaBerkasSkemaAnalisaB = 'skema_swing.json';

/// Folder kerja khusus di bawah %LOCALAPPDATA% (G9), dikosongkan tiap jalan.
const String folderKerjaAnalisaB = r'zystock\analisa-b';

/// Hari log disimpan sebelum dihapus (G17, USULAN).
const int hariSimpanLogAnalisaB = 30;

/// Argumen `claude` wajib (G8), terbukti di Uji 4b pada claude 2.1.259 dan
/// ada di `claude --help` 2.1.347 kecuali `--system-prompt-file` (diterima CLI
/// tetapi tidak tercantum di --help; PERLU DICEK ulang tiap pembaruan claude).
/// Tanpa `--strict-mcp-config` dan `--disallowedTools`, token naik dari
/// sekitar 10 ribu ke 220-310 ribu per saham. JANGAN menambah `--bare`
/// (tidak memakai login langganan). Prompt data dikirim lewat stdin (G10).
List<String> argumenClaudeAnalisaB({
  required String skemaJson,
  required String berkasSistem,
}) => [
  '-p',
  '--model',
  modelAnalisaB,
  '--output-format',
  'json',
  '--json-schema',
  skemaJson,
  '--system-prompt-file',
  berkasSistem,
  '--no-session-persistence',
  '--permission-prompts',
  'none',
  '--strict-mcp-config',
  '--disallowedTools',
  'mcp__*',
  '--tools',
  '',
];
