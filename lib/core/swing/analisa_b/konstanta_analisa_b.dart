/// Konstanta analisa swing otomatis versi B (desktop, claude.exe lokal).
///
/// Satu-satunya tempat angka dan nama ini ditulis (PUTUSAN Ikhsan 15 Des 2026
/// 14.55 WIB; rujukan: docs/2026-12-15/analisa-b/batasan-logika-analisa-b-2026-12-15.md).
/// Tes `konstanta_analisa_b_test.dart` memastikan nilai ini tidak diduplikasi
/// di tempat lain di `lib/`.
library;

/// Penanda versi aturan pada kolom `rule_version` di `swing_analisa`
/// (PUTUSAN 14.55 WIB; v2 sejak tahap AB4, v3 sejak 17 Des 2026 bersama prompt
/// sistem v3). Kebijakan insert di repo ML `sql/019` menerima v1, v2, dan v3
/// (diterapkan atas izin Ikhsan 17 Des 2026); kalau diganti ke versi lain, SQL
/// juga harus diganti.
const String ruleVersionAnalisaB = 'swing-claude-cli-v3';

/// Semua `rule_version` analisa B yang pernah dipakai. Cek "sudah ada" (G3)
/// dan batas harian (G5) menghitung semuanya, supaya pergantian versi tidak
/// memberi analisa kedua atau kuota tambahan (PUTUSAN Ikhsan 16 Des 2026).
/// Ditulis harfiah: saat versi naik, TAMBAHKAN versi baru tanpa menghapus yang
/// lama.
const Set<String> ruleVersionCliAnalisaB = {
  'swing-claude-cli-v1',
  'swing-claude-cli-v2',
  'swing-claude-cli-v3',
};

/// Versi aturan yang prompt-nya memuat berita, dipakai keterangan di bawah
/// hasil analisa. Saat versi naik, tambahkan versi baru tanpa menghapus yang
/// lama (baris lama tetap ada di database).
const Set<String> ruleVersionDenganBeritaAnalisaB = {
  'swing-claude-cli-v2',
  'swing-claude-cli-v3',
};

/// Batas analisa B tersimpan per hari WIB (PUTUSAN 14.55 WIB: 5; PUTUSAN Ikhsan
/// 17 Des 2026: dinaikkan jadi 10, termasuk untuk analisa saham naik tinggi).
/// Analisa yang gagal atau tidak disimpan tidak dihitung (G5).
const int batasHarianAnalisaB = 10;

/// Batas waktu satu analisa (PUTUSAN 14.55 WIB; menggantikan usulan 6 menit).
const Duration batasWaktuAnalisaB = Duration(minutes: 3);

/// Ambang kemiringan MA20 untuk cek arah di validator (G14). Kemiringan di
/// dalam ambang ini berarti sideways.
/// PUTUSAN Ikhsan 16 Des 2026: cek aktif; nilai 0 USULAN.
const double ambangSidewaysMa20AnalisaB = 0.0;

/// Saklar isi prompt tambahan (level dan pola Teknikal saham; berita). Menyala
/// sejak AB4, bersama prompt sistem v2 dan `rule_version` v2.
const bool sertakanTeknikalAnalisaB = true;
const bool sertakanBeritaAnalisaB = true;

/// Saklar bagian gap harga (prompt v3). Menyala bersama prompt sistem v3 dan
/// `rule_version` v3 sejak SQL 019 diterapkan atas izin Ikhsan (17 Des 2026).
const bool sertakanGapAnalisaB = true;

/// Model yang dipakai (alias CLI claude).
const String modelAnalisaB = 'sonnet';

/// Zona waktu hari acuan batas harian (G5). WIB = UTC+7 tetap, tanpa DST.
const String zonaWaktuAnalisaB = 'Asia/Jakarta';
const Duration selisihWibAnalisaB = Duration(hours: 7);

/// Aset yang dikunci versinya. Ganti versi dengan berkas baru, jangan mengubah
/// isi berkas lama. Versi prompt sistem dan versi skema keluaran terpisah:
/// v1 keduanya sama dengan aset/ Uji 4b di docs/2026-12-15/analisa-b/; prompt
/// sistem v2 (AB4) menambah aturan berita, level, dan pola, sedangkan skema
/// tidak berubah.
const String versiPromptSistemAnalisaB = 'v3';
const String versiSkemaAnalisaB = 'v1';
const String pathAsetSistemAnalisaB = 'assets/analisa_b/sistem_swing.v3.txt';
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
