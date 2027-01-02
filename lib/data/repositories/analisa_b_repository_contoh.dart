import '../../core/swing/analisa_b/hari_wib.dart';
import '../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../core/swing/analisa_b/payload_simpan_analisa_b.dart';
import 'analisa_b_repository.dart';
import 'swing_repository_contoh.dart';

/// Penanda versi aturan untuk baris contoh milik versi lain (BUKAN versi B).
const String ruleVersionLainContoh = 'contoh-versi-lain';

/// Satu baris `swing_analisa` contoh di memori (BUKAN data database).
class BarisAnalisaContoh {
  /// Membuat baris contoh.
  const BarisAnalisaContoh({
    required this.id,
    required this.ticker,
    required this.tanggal,
    required this.ruleVersion,
    required this.dibuat,
  });

  /// Id sintetis.
  final String id;

  /// Kode saham.
  final String ticker;

  /// Tanggal acuan (hanya tahun, bulan, hari yang dipakai).
  final DateTime tanggal;

  /// Penanda versi aturan.
  final String ruleVersion;

  /// Waktu baris dibuat (UTC), setara `created_at`.
  final DateTime dibuat;
}

/// Implementasi contoh [AnalisaBRepository]: semua di memori, tanpa
/// jaringan. Meniru batas unik `(ticker, tanggal, rule_version)`. Baris
/// awalnya adalah analisa contoh versi lain dari [SwingRepositoryContoh],
/// jadi [analisaTerakhir] sudah punya jawaban untuk saham contoh.
///
/// Keadaannya hidup selama objek ini hidup (provider mempertahankannya).
class AnalisaBRepositoryContoh implements AnalisaBRepository {
  /// Membuat repositori contoh. [sekarang] (bawaan jam sistem) dan [awal]
  /// (bawaan analisa contoh versi lain) dapat diganti oleh tes.
  AnalisaBRepositoryContoh({
    DateTime Function()? sekarang,
    List<BarisAnalisaContoh>? awal,
  }) : _sekarang = sekarang ?? DateTime.now,
       _baris = [...awal ?? _barisAwal()];

  final DateTime Function() _sekarang;
  final List<BarisAnalisaContoh> _baris;
  int _urutan = 0;

  static List<BarisAnalisaContoh> _barisAwal() => [
    for (final k in sahamSwingContoh)
      for (final a in SwingRepositoryContoh.buat(k))
        BarisAnalisaContoh(
          id: a.id!,
          ticker: a.ticker,
          tanggal: a.tanggal,
          ruleVersion: ruleVersionLainContoh,
          // 13.00 UTC pada tanggal analisa.
          dibuat: DateTime.utc(
            a.tanggal.year,
            a.tanggal.month,
            a.tanggal.day,
            13,
          ),
        ),
  ];

  @override
  Future<bool> adaAnalisaB(String ticker, DateTime tanggalAcuan) async =>
      // G3
      _ada(ticker, tanggalAcuan, ruleVersionCliAnalisaB);

  bool _ada(String ticker, DateTime tanggalAcuan, Set<String> versi) {
    final t = teksTanggalDatabase(tanggalAcuan);
    return _baris.any(
      (b) =>
          b.ticker == ticker &&
          versi.contains(b.ruleVersion) &&
          teksTanggalDatabase(b.tanggal) == t,
    );
  }

  @override
  Future<int> jumlahAnalisaBHariIni() async {
    // G5
    final sekarang = _sekarang();
    final awal = awalHariWib(sekarang);
    final akhir = awalHariWibBerikutnya(sekarang);
    return _baris
        .where(
          (b) =>
              ruleVersionCliAnalisaB.contains(b.ruleVersion) &&
              !b.dibuat.toUtc().isBefore(awal) &&
              b.dibuat.toUtc().isBefore(akhir),
        )
        .length;
  }

  @override
  Future<String?> analisaTerakhir(String ticker) async {
    // G15: tanggal terbaru dulu; sama tanggal, yang dibuat paling akhir.
    BarisAnalisaContoh? terbaik;
    for (final b in _baris) {
      if (b.ticker != ticker) continue;
      if (terbaik == null) {
        terbaik = b;
        continue;
      }
      final t = teksTanggalDatabase(b.tanggal)
          .compareTo(teksTanggalDatabase(terbaik.tanggal));
      if (t > 0 || (t == 0 && !b.dibuat.isBefore(terbaik.dibuat))) {
        terbaik = b;
      }
    }
    return terbaik?.id;
  }

  @override
  Future<HasilSimpanAnalisaB> simpanAnalisaB(
    AnalisaBUntukSimpan analisa, {
    bool Function()? dibatalkan,
  }) async {
    // G15: meniru UNIQUE (user_id, ticker, tanggal, rule_version) -> 23505.
    // UNIQUE memuat rule_version, jadi hanya versi yang ditulis yang bentrok.
    if (_ada(analisa.ticker, analisa.tanggalAcuan, {ruleVersionAnalisaB})) {
      throw const SudahAdaAnalisaB();
    }
    final menggantikan = await analisaTerakhir(analisa.ticker);
    // Bangun payload agar bentuknya ikut tervalidasi seperti di live.
    payloadInsertAnalisaB(analisa, menggantikanId: menggantikan);
    // G12: sama seperti live, diperiksa tepat sebelum menulis.
    if (dibatalkan?.call() ?? false) throw const SimpanAnalisaBDibatalkan();
    _urutan++;
    _baris.add(
      BarisAnalisaContoh(
        id: 'contoh-b-${analisa.ticker}-$_urutan',
        ticker: analisa.ticker,
        tanggal: analisa.tanggalAcuan,
        ruleVersion: ruleVersionAnalisaB,
        dibuat: _sekarang().toUtc(),
      ),
    );
    return HasilSimpanAnalisaB(menggantikanId: menggantikan);
  }
}
