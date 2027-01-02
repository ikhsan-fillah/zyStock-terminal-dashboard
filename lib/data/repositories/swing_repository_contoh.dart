import '../../core/data_contoh/bar_contoh.dart';
import '../../core/idx/tick_size.dart';
import '../../core/swing/evaluasi_hasil.dart';
import '../../core/swing/status_sentuh.dart';
import '../models/swing_analisa.dart';
import '../models/swing_status.dart';
import 'swing_repository.dart';

/// Saham contoh yang sudah punya riwayat analisa swing. Selain ini (mis.
/// BBRI) belum ada analisa, supaya alur "Salin permintaan" dan "Simulasikan
/// hasil masuk" bisa dicoba.
const List<String> sahamSwingContoh = ['BBCA', 'CUAN', 'DOOH', 'MMIX'];

/// Jarak analisa contoh dari bar terakhir, dalam hari bursa (terbaru dulu).
/// Yang terbaru sengaja berumur 2 hari bursa supaya peringatan umur analisa
/// muncul di data contoh.
const List<int> jarakAnalisaContoh = [2, 14, 22, 29, 37, 46, 55, 63, 72, 81];

/// Urutan status yang diputar di data contoh (lihat
/// [SwingRepositoryContoh.statusSemua]). Memuat kesembilan status.
const List<StatusSentuh> urutanStatusContoh = [
  StatusSentuh.terlewat,
  StatusSentuh.batalSebelumEntry,
  StatusSentuh.entryTersentuh,
  StatusSentuh.tp1Tersentuh,
  StatusSentuh.tp2Tersentuh,
  StatusSentuh.slTersentuh,
  StatusSentuh.ambigu,
  StatusSentuh.kedaluwarsa,
  StatusSentuh.menungguEntry,
];

/// Id sintetis analisa contoh (BUKAN id database).
String idAnalisaContoh(String ticker, DateTime tanggal) =>
    'contoh-$ticker-${tanggal.toIso8601String().substring(0, 10)}';

/// Implementasi contoh [SwingRepository]: analisa deterministik dari bar
/// contoh, tanpa jaringan. BUKAN keluaran Claude. Level diturunkan dari harga
/// tutup pada tanggal analisa; hasilnya dinilai dari bar contoh sesudahnya
/// dengan aturan USULAN [evaluasiHasil].
class SwingRepositoryContoh implements SwingRepository {
  /// Membuat repositori contoh.
  const SwingRepositoryContoh();

  @override
  Future<List<SwingAnalisa>> semua({
    int batas = SwingRepository.batasAnalisa,
  }) async {
    final hasil = <SwingAnalisa>[for (final k in sahamSwingContoh) ...buat(k)]
      ..sort((a, b) {
        final t = b.tanggal.compareTo(a.tanggal);
        return t != 0 ? t : a.ticker.compareTo(b.ticker);
      });
    return hasil.length > batas ? hasil.sublist(0, batas) : hasil;
  }

  /// Baris status contoh (BUKAN keluaran fungsi evaluasi di database). Status
  /// diputar melalui kesembilan nilai per saham, supaya semua tag terlihat di
  /// data contoh. Dua kekecualian disengaja:
  /// - analisa terbaru DOOH tidak punya baris status (tampil "Belum
  ///   dievaluasi");
  /// - analisa terbaru MMIX menggantikan analisa MMIX berikutnya (lihat
  ///   [analisaContoh]), supaya antrean menyingkirkan yang digantikan.
  @override
  Future<List<SwingStatus>> statusSemua() async {
    final hasil = <SwingStatus>[];
    for (var t = 0; t < sahamSwingContoh.length; t++) {
      final ticker = sahamSwingContoh[t];
      final bar = buatBarContoh(ticker);
      final daftar = buat(ticker);
      for (var k = 0; k < daftar.length; k++) {
        if (ticker == 'DOOH' && k == 0) continue;
        final a = daftar[k];
        final i = bar.indexWhere((b) => b.tanggal == a.tanggal);
        if (i < 0) continue;
        hasil.add(
          statusContoh(
            a,
            urutanStatusContoh[(k + t) % urutanStatusContoh.length],
            bar,
            i,
          ),
        );
      }
    }
    return hasil;
  }

  /// Satu baris status contoh untuk [a] (bar ke-[i] dari [bar]). Tanggal
  /// sentuhan diambil dari bar sesudah tanggal analisa.
  static SwingStatus statusContoh(
    SwingAnalisa a,
    StatusSentuh status,
    List<BarContoh> bar,
    int i,
  ) {
    DateTime hari(int n) => bar[(i + n).clamp(0, bar.length - 1)].tanggal;
    final terakhir = bar.last.tanggal;
    return SwingStatus(
      swingId: a.id!,
      ticker: a.ticker,
      tanggalAcuan: a.tanggal,
      status: status,
      entryTanggal: switch (status) {
        StatusSentuh.entryTersentuh ||
        StatusSentuh.tp1Tersentuh ||
        StatusSentuh.tp2Tersentuh ||
        StatusSentuh.slTersentuh => hari(1),
        _ => null,
      },
      tp1Tanggal: switch (status) {
        StatusSentuh.tp1Tersentuh ||
        StatusSentuh.tp2Tersentuh ||
        StatusSentuh.terlewat => hari(3),
        _ => null,
      },
      tp2Tanggal: status == StatusSentuh.tp2Tersentuh ? hari(4) : null,
      slTanggal: switch (status) {
        StatusSentuh.slTersentuh => hari(3),
        StatusSentuh.batalSebelumEntry => hari(2),
        _ => null,
      },
      gapTanggal: status == StatusSentuh.slTersentuh ? hari(3) : null,
      gapKeterangan: status == StatusSentuh.slTersentuh
          ? SwingStatus.gapBukaDiBawahSl
          : null,
      mendekatiLevel: status == StatusSentuh.menungguEntry,
      barTerakhir: terakhir,
      catatan: status == StatusSentuh.ambigu ? 'Data contoh.' : null,
      // 20:30 WIB pada bar terakhir: evaluasi malam yang sudah mencakup
      // hari bursa terakhir.
      dievaluasiPada: DateTime.utc(
        terakhir.year,
        terakhir.month,
        terakhir.day,
        13,
        30,
      ),
    );
  }

  /// Data contoh untuk sub tab Jurnal ("Contoh ilustrasi"): analisa yang sama
  /// dengan [semua], tetapi tanggalnya berjangkar di [akhir] (jam aplikasi,
  /// bukan tanggal tetap) dan statusnya masuk akal terhadap umur:
  /// `menunggu_entry` tidak lebih tua dari batas 10 hari bursa, dan
  /// `bar_terakhir` status yang sudah selesai berhenti di hari selesainya
  /// (sama dengan fungsi evaluasi). BUKAN data pasar.
  static ({List<SwingAnalisa> analisa, List<SwingStatus> status}) jurnal(
    DateTime akhir,
  ) {
    const terbaru = {
      'BBCA': StatusSentuh.menungguEntry,
      'CUAN': StatusSentuh.entryTersentuh,
      'MMIX': StatusSentuh.tp1Tersentuh,
    };
    final analisa = <SwingAnalisa>[];
    final status = <SwingStatus>[];
    for (var t = 0; t < sahamSwingContoh.length; t++) {
      final ticker = sahamSwingContoh[t];
      final bar = buatBarContoh(ticker, akhir: akhir);
      final daftar = buat(ticker, akhir: akhir);
      analisa.addAll(daftar);
      for (var k = 0; k < daftar.length; k++) {
        if (ticker == 'DOOH' && k == 0) continue;
        final a = daftar[k];
        final i = bar.indexWhere((b) => b.tanggal == a.tanggal);
        if (i < 0) continue;
        var s = urutanStatusContoh[(k + t) % urutanStatusContoh.length];
        if (s == StatusSentuh.menungguEntry && jarakAnalisaContoh[k] >= 10) {
          s = StatusSentuh.kedaluwarsa;
        }
        if (k == 0) s = terbaru[ticker] ?? s;
        status.add(_denganBarSelesai(statusContoh(a, s, bar, i), bar, i));
      }
    }
    analisa.sort((a, b) {
      final t = b.tanggal.compareTo(a.tanggal);
      return t != 0 ? t : a.ticker.compareTo(b.ticker);
    });
    return (analisa: analisa, status: status);
  }

  /// [s] dengan `bar_terakhir` berhenti di bar yang membuatnya selesai.
  static SwingStatus _denganBarSelesai(
    SwingStatus s,
    List<BarContoh> bar,
    int i,
  ) {
    DateTime hari(int n) => bar[(i + n).clamp(0, bar.length - 1)].tanggal;
    final selesai = switch (s.status) {
      StatusSentuh.tp2Tersentuh => s.tp2Tanggal,
      StatusSentuh.slTersentuh || StatusSentuh.batalSebelumEntry => s.slTanggal,
      StatusSentuh.terlewat => s.tp1Tanggal,
      StatusSentuh.ambigu => hari(3),
      StatusSentuh.kedaluwarsa => hari(10),
      _ => null,
    };
    if (selesai == null) return s;
    return SwingStatus(
      swingId: s.swingId,
      ticker: s.ticker,
      tanggalAcuan: s.tanggalAcuan,
      status: s.status,
      entryTanggal: s.entryTanggal,
      tp1Tanggal: s.tp1Tanggal,
      tp2Tanggal: s.tp2Tanggal,
      slTanggal: s.slTanggal,
      batalTanggal: s.batalTanggal,
      gapTanggal: s.gapTanggal,
      gapKeterangan: s.gapKeterangan,
      mendekatiLevel: s.mendekatiLevel,
      barTerakhir: selesai,
      catatan: s.catatan,
      dievaluasiPada: s.dievaluasiPada,
    );
  }

  /// Riwayat analisa contoh untuk [ticker], terbaru dulu. Kosong untuk kode
  /// di luar [sahamSwingContoh]. [akhir] menggeser tanggal bar terakhir
  /// (bawaan: tanggal tetap data contoh).
  static List<SwingAnalisa> buat(String ticker, {DateTime? akhir}) {
    if (!sahamSwingContoh.contains(ticker)) return const [];
    final bar = buatBarContoh(ticker, akhir: akhir);
    String? idBerikut(int k) => k + 1 < jarakAnalisaContoh.length
        ? idAnalisaContoh(
            ticker,
            bar[bar.length - 1 - jarakAnalisaContoh[k + 1]].tanggal,
          )
        : null;
    return [
      for (var k = 0; k < jarakAnalisaContoh.length; k++)
        if (bar.length > jarakAnalisaContoh[k] + 1)
          analisaContoh(
            ticker,
            bar,
            bar.length - 1 - jarakAnalisaContoh[k],
            // Analisa terbaru MMIX menggantikan yang berikutnya.
            menggantikanId: ticker == 'MMIX' && k == 0 ? idBerikut(k) : null,
          ),
    ];
  }

  /// Satu analisa contoh pada bar ke-[i] dari [bar]. Dipakai juga oleh tombol
  /// "Simulasikan hasil masuk" (mode sample).
  static SwingAnalisa analisaContoh(
    String ticker,
    List<BarContoh> bar,
    int i, {
    String? menggantikanId,
  }) {
    final tutup = bar[i].close;
    int tick(double x) => bulatkanKeTick(x) ?? x.round();
    final zonaBawah = tick(tutup * 0.99).toDouble();
    final zonaAtas = tick(tutup * 1.005).toDouble();
    final sl = tick(tutup * 0.945).toDouble();
    final tp1 = tick(tutup * 1.06).toDouble();
    final tp2 = tick(tutup * 1.11).toDouble();

    final seed = seedDariKode(ticker) + i * 7;
    final keyakinan = 1 + seed % 5;
    final bias = seed % 3 == 0 ? BiasSwing.menungguKonfirmasi : BiasSwing.naik;
    // Arah contoh diputar antara tiga nilai; level batal hanya untuk separuh
    // analisa, supaya kalimat "Syarat batal belum dicek otomatis" juga muncul.
    final arah = ArahSwing.values[(seed ~/ 3) % ArahSwing.values.length];
    final levelBatal = seed % 2 == 0 ? sl : null;

    final sesudah = [
      for (var j = i + 1; j < bar.length; j++)
        (high: bar[j].high, low: bar[j].low),
    ];
    return SwingAnalisa(
      ticker: ticker,
      tanggal: bar[i].tanggal,
      id: idAnalisaContoh(ticker, bar[i].tanggal),
      arah: arah,
      levelBatal: levelBatal,
      menggantikanId: menggantikanId,
      bias: bias,
      zonaBawah: zonaBawah,
      zonaAtas: zonaAtas,
      sl: sl,
      tp1: tp1,
      tp2: tp2,
      keyakinan: keyakinan,
      argumen: const [
        ArgumenSwing(
          SumberArgumen.teknikal,
          'Harga bertahan di sekitar MA20 dan RSI di zona netral (data contoh).',
        ),
        ArgumenSwing(
          SumberArgumen.ml,
          'Skor model produksi di atas base rate, bukan peluang naik (data contoh).',
        ),
        ArgumenSwing(
          SumberArgumen.broker,
          'Broker summary belum ada atau sebagian; tidak dipakai (data contoh).',
        ),
        ArgumenSwing(
          SumberArgumen.konteks,
          'IHSG sideways di dekat rata-rata 20 hari (data contoh).',
        ),
      ],
      syaratBatal:
          'Batal bila harga menutup di bawah ${sl.round()} sebelum '
          'masuk zona entry, atau IHSG turun tajam (data contoh).',
      hasil: evaluasiHasil(sl: sl, tp1: tp1, tp2: tp2, barSesudah: sesudah),
    );
  }
}
