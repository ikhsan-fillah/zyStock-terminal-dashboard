/// Satu baris `permintaan_analisa` (antrean analisa otomatis, `sql/016` di repo
/// ML). Kolom yang dibaca app saja.
library;

/// Status permintaan.
enum StatusPermintaan { antre, berjalan, selesai, gagal, ditolak, batal }

/// Tahap kerja di server saat berjalan.
const Map<String, TahapPermintaan> _tahap = {
  'ambil_data': TahapPermintaan.ambilData,
  'analisa': TahapPermintaan.analisa,
  'periksa': TahapPermintaan.periksa,
  'simpan': TahapPermintaan.simpan,
};

/// Tahap kerja.
enum TahapPermintaan { ambilData, analisa, periksa, simpan }

/// Satu permintaan.
class PermintaanAnalisa {
  /// Membuat permintaan.
  const PermintaanAnalisa({
    required this.id,
    required this.ticker,
    required this.status,
    required this.dibuat,
    this.tahap,
    this.alasan,
    this.tanpaKuota = false,
    this.durasiMs,
    this.tokenInput,
    this.tokenOutput,
    this.analisaId,
  });

  /// Baris dari server, atau null bila bentuknya tidak dikenal.
  static PermintaanAnalisa? dariJson(Map<String, dynamic> j) {
    final status = StatusPermintaan.values.asNameMap()[j['status']];
    final dibuat = DateTime.tryParse('${j['dibuat']}');
    final id = j['id'];
    final ticker = j['ticker'];
    if (status == null ||
        dibuat == null ||
        id is! String ||
        ticker is! String) {
      return null;
    }
    return PermintaanAnalisa(
      id: id,
      ticker: ticker,
      status: status,
      dibuat: dibuat,
      tahap: _tahap[j['tahap']],
      alasan: j['alasan'] as String?,
      tanpaKuota: j['tanpa_kuota'] == true,
      durasiMs: (j['durasi_ms'] as num?)?.toInt(),
      tokenInput: (j['token_input'] as num?)?.toInt(),
      tokenOutput: (j['token_output'] as num?)?.toInt(),
      analisaId: j['swing_analisa_id'] as String?,
    );
  }

  /// Id baris.
  final String id;

  /// Kode saham.
  final String ticker;

  /// Status.
  final StatusPermintaan status;

  /// Waktu dikirim (instan).
  final DateTime dibuat;

  /// Tahap saat berjalan; null bila belum ada.
  final TahapPermintaan? tahap;

  /// Alasan gagal atau ditolak.
  final String? alasan;

  /// Tidak dihitung dalam batas harian.
  final bool tanpaKuota;

  /// Lama proses di server.
  final int? durasiMs;

  /// Token masuk yang dilaporkan penyedia.
  final int? tokenInput;

  /// Token keluar.
  final int? tokenOutput;

  /// Baris `swing_analisa` hasilnya, bila selesai.
  final String? analisaId;

  /// Masih antre atau berjalan.
  bool get aktif =>
      status == StatusPermintaan.antre || status == StatusPermintaan.berjalan;
}
