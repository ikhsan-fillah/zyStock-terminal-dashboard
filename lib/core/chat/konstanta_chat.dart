/// Konstanta chat "Tanya Claude" di desktop. Murni Dart.
///
/// Nilai bertanda USULAN berasal dari batasan logika 23 Des 2026 (tanda "(U)")
/// dan belum final.
library;

/// Model yang bisa dipilih untuk chat (PUTUSAN Ikhsan 24 Des 2026). Analisa B
/// tidak ikut pilihan ini.
enum ModelClaudeChat {
  /// Bawaan.
  sonnet('sonnet', 'Sonnet'),

  /// Lebih ringan.
  haiku('haiku', 'Haiku');

  const ModelClaudeChat(this.argumen, this.label);

  /// Nilai `--model` (alias `claude`).
  final String argumen;

  /// Nama tampilan.
  final String label;
}

// CH1: argumen claude, satu tempat saja.
/// Argumen `claude` untuk satu jawaban chat. [lanjutkan] benar berarti
/// `--resume` sesi [idSesi]; salah berarti sesi baru dengan nomor itu.
///
/// `--safe-mode` (PUTUSAN Ikhsan 23 Des 2026) membuat CLAUDE.md, hook, skill,
/// dan plugin pengguna tidak ikut ke chat.
List<String> argumenClaudeChat({
  required String berkasSistem,
  required String idSesi,
  required bool lanjutkan,
  ModelClaudeChat model = ModelClaudeChat.sonnet,
}) => [
  '-p',
  '--model',
  model.argumen,
  '--effort',
  'medium',
  '--input-format',
  'stream-json',
  '--output-format',
  'stream-json',
  '--verbose',
  '--include-partial-messages',
  '--system-prompt-file',
  berkasSistem,
  '--permission-prompts',
  'none',
  '--strict-mcp-config',
  '--disallowedTools',
  'mcp__*',
  '--tools',
  '',
  '--safe-mode',
  if (lanjutkan) '--resume' else '--session-id',
  idSesi,
];

// CH3: folder kerja tetap, relatif terhadap %LOCALAPPDATA%. Tidak pernah
// dikosongkan: sesi claude terikat pada folder ini.
/// Folder kerja proses claude untuk chat.
const String folderKerjaChat = r'zystock\chat\kerja';

/// Folder berkas riwayat (CH13).
const String folderRiwayatChat = r'zystock\chat\riwayat';

/// Folder gambar lampiran (CH12).
const String folderGambarChat = r'zystock\chat\gambar';

/// Aset prompt sistem chat.
const String pathAsetSistemChat = 'assets/chat/sistem_chat.v2.txt';

/// Salinan prompt sistem di folder kerja, untuk `--system-prompt-file`.
const String namaBerkasSistemChat = 'sistem_chat.txt';

/// CP10: tambahan teks sistem untuk pertanyaan dari HP (USULAN).
const String pathAsetTambahanHp = 'assets/chat/tambahan_hp.v1.txt';

/// CP10: berkas sistem tersendiri di folder kerja untuk pertanyaan dari HP.
const String namaBerkasSistemChatHp = 'sistem_chat_hp.txt';

/// CP10: jawaban untuk HP selalu memakai Sonnet (USULAN).
const ModelClaudeChat modelChatHp = ModelClaudeChat.sonnet;

/// CH4 (USULAN): batas waktu satu jawaban.
const Duration batasWaktuChat = Duration(minutes: 3);

/// CH6 (USULAN): pesan terakhir yang ikut sebagai "PERCAKAPAN SEBELUMNYA".
const int batasPesanRiwayat = 10;

/// CH8b (USULAN): panjang pertanyaan paling banyak.
const int batasHurufPertanyaan = 4000;

/// CH8: bar di tabel indikator.
const int jumlahBarIndikatorChat = 60;

/// CH8: bar di tabel harga harian.
const int jumlahBarHargaChat = 120;

/// CH8: broker teratas tiap sisi.
const int jumlahBrokerTeratasChat = 10;

/// CH8 (USULAN): jendela level bila chart saham itu belum pernah dibuka.
const int jendelaLevelBawaanChat = 90;

/// CH12 (USULAN): sisi terpanjang gambar setelah diperkecil, piksel.
const int sisiTerpanjangGambarChat = 1568;

/// CH12 (USULAN): ukuran gambar paling besar setelah disimpan ulang.
const int batasByteGambarChat = 4 * 1024 * 1024;

/// CH8c: saham yang disebut di pertanyaan dan ikut dikirim, paling banyak.
const int maksSahamDisebut = 3;
