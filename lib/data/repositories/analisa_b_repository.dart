import '../../core/swing/analisa_b/payload_simpan_analisa_b.dart';

export '../../core/swing/analisa_b/payload_simpan_analisa_b.dart'
    show AnalisaBUntukSimpan;

/// Repositori analisa swing otomatis versi B (desktop). Interface TERPISAH
/// dari `SwingRepository` supaya `SwingRepository`, cache HP, dan fake HP
/// tidak berubah (USULAN: jawaban bawaan pertanyaan 3 di laporan-b0, belum
/// disetujui Ikhsan).
///
/// Memuat satu-satunya penulisan di luar `watchlist` dan `permintaan_analisa`:
/// insert ke `swing_analisa` (PUTUSAN Ikhsan 15 Des 2026 13.39 WIB, CLAUDE.md
/// aturan b). Tidak ada update, delete, upsert, maupun rpc.
abstract interface class AnalisaBRepository {
  /// Apakah analisa B untuk [ticker] pada [tanggalAcuan] sudah ada milik
  /// pengguna ini (G3), versi analisa B mana pun (`ruleVersionCliAnalisaB`).
  Future<bool> adaAnalisaB(String ticker, DateTime tanggalAcuan);

  /// Jumlah analisa B milik pengguna ini yang dibuat pada hari ini menurut
  /// WIB (G5), dihitung dari `created_at`. Analisa yang gagal tidak pernah
  /// tersimpan, jadi tidak ikut terhitung.
  Future<int> jumlahAnalisaBHariIni();

  /// Id analisa terakhir milik pengguna ini untuk [ticker], dari versi apa
  /// pun, atau null bila belum ada (G15, untuk `menggantikan_id`).
  Future<String?> analisaTerakhir(String ticker);

  /// Menyimpan [analisa] (G15). Mengisi `menggantikan_id` dari
  /// [analisaTerakhir]. Melempar [GalatSimpanAnalisaB].
  ///
  /// [dibatalkan] diperiksa sesudah semua pembacaan dan tepat sebelum insert
  /// (G12). Bila benar, tidak ada yang ditulis dan dilempar
  /// [SimpanAnalisaBDibatalkan].
  Future<HasilSimpanAnalisaB> simpanAnalisaB(
    AnalisaBUntukSimpan analisa, {
    bool Function()? dibatalkan,
  });
}

/// Penyimpanan dihentikan sebelum insert karena dibatalkan (G12). Bukan galat
/// simpan, jadi sengaja di luar [GalatSimpanAnalisaB].
class SimpanAnalisaBDibatalkan implements Exception {
  /// Membuat penanda batal.
  const SimpanAnalisaBDibatalkan();
}

/// Keterangan penyimpanan yang berhasil.
class HasilSimpanAnalisaB {
  /// Membuat hasil.
  const HasilSimpanAnalisaB({this.menggantikanId});

  /// Id analisa lama yang digantikan baris baru, atau null.
  final String? menggantikanId;
}

/// Galat penyimpanan analisa B. Tertutup (sealed) supaya penanganan di
/// tampilan lengkap.
sealed class GalatSimpanAnalisaB implements Exception {
  const GalatSimpanAnalisaB(this.pesan, {this.penyebab});

  /// Penjelasan untuk pengguna.
  final String pesan;

  /// Galat asli, tidak ditelan.
  final Object? penyebab;

  @override
  String toString() => '$runtimeType: $pesan';
}

/// Kode 23505 (unik): analisa B untuk saham dan tanggal acuan ini sudah ada.
/// Diperlakukan seperti penolakan G3, bukan galat umum.
class SudahAdaAnalisaB extends GalatSimpanAnalisaB {
  /// Membuat galat.
  const SudahAdaAnalisaB({super.penyebab})
    : super('Analisa untuk saham dan tanggal acuan ini sudah ada.');
}

/// Kode 42501 (RLS atau hak tabel): kebijakan insert belum terpasang di
/// database.
class IzinBelumTerpasangAnalisaB extends GalatSimpanAnalisaB {
  /// Membuat galat.
  const IzinBelumTerpasangAnalisaB({super.penyebab})
    : super('Izin menyimpan analisa belum terpasang di database (kode 42501).');
}

/// Galat lain (jaringan, sesi, kode tak dikenal).
class GalatUmumAnalisaB extends GalatSimpanAnalisaB {
  /// Membuat galat.
  const GalatUmumAnalisaB(super.pesan, {super.penyebab});
}
