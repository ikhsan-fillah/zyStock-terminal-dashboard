import '../../core/data_contoh/bar_contoh.dart';
import '../../core/idx/tick_size.dart';
import '../../core/swing/evaluasi_hasil.dart';
import '../models/swing_analisa.dart';
import 'swing_repository.dart';

/// Saham contoh yang sudah punya riwayat analisa swing. Selain ini (mis.
/// BBRI) belum ada analisa, supaya alur "Salin permintaan" dan "Simulasikan
/// hasil masuk" bisa dicoba.
const List<String> sahamSwingContoh = ['BBCA', 'CUAN', 'DOOH', 'MMIX'];

/// Jarak analisa contoh dari bar terakhir, dalam hari bursa (terbaru dulu).
/// Yang terbaru sengaja berumur 2 hari bursa supaya peringatan umur analisa
/// muncul di data contoh.
const List<int> jarakAnalisaContoh = [2, 14, 22, 29, 37, 46, 55, 63, 72, 81];

/// Implementasi contoh [SwingRepository]: analisa deterministik dari bar
/// contoh, tanpa jaringan. BUKAN keluaran Claude. Level diturunkan dari harga
/// tutup pada tanggal analisa; hasilnya dinilai dari bar contoh sesudahnya
/// dengan aturan USULAN [evaluasiHasil].
class SwingRepositoryContoh implements SwingRepository {
  /// Membuat repositori contoh.
  const SwingRepositoryContoh();

  @override
  Future<List<SwingAnalisa>> semua({int batas = 200}) async {
    final hasil = <SwingAnalisa>[
      for (final k in sahamSwingContoh) ...buat(k),
    ]..sort((a, b) {
        final t = b.tanggal.compareTo(a.tanggal);
        return t != 0 ? t : a.ticker.compareTo(b.ticker);
      });
    return hasil.length > batas ? hasil.sublist(0, batas) : hasil;
  }

  /// Riwayat analisa contoh untuk [ticker], terbaru dulu. Kosong untuk kode
  /// di luar [sahamSwingContoh].
  static List<SwingAnalisa> buat(String ticker) {
    if (!sahamSwingContoh.contains(ticker)) return const [];
    final bar = buatBarContoh(ticker);
    return [
      for (final jarak in jarakAnalisaContoh)
        if (bar.length > jarak + 1)
          analisaContoh(ticker, bar, bar.length - 1 - jarak),
    ];
  }

  /// Satu analisa contoh pada bar ke-[i] dari [bar]. Dipakai juga oleh tombol
  /// "Simulasikan hasil masuk" (mode sample).
  static SwingAnalisa analisaContoh(
    String ticker,
    List<BarContoh> bar,
    int i,
  ) {
    final tutup = bar[i].close;
    int tick(double x) => bulatkanKeTick(x) ?? x.round();
    final zonaBawah = tick(tutup * 0.99).toDouble();
    final zonaAtas = tick(tutup * 1.005).toDouble();
    final sl = tick(tutup * 0.945).toDouble();
    final tp1 = tick(tutup * 1.06).toDouble();
    final tp2 = tick(tutup * 1.11).toDouble();

    final seed = seedDariKode(ticker) + i * 7;
    final keyakinan = 1 + seed % 5;
    final bias =
        seed % 3 == 0 ? BiasSwing.menungguKonfirmasi : BiasSwing.naik;

    final sesudah = [
      for (var j = i + 1; j < bar.length; j++)
        (high: bar[j].high, low: bar[j].low),
    ];
    return SwingAnalisa(
      ticker: ticker,
      tanggal: bar[i].tanggal,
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
      syaratBatal: 'Batal bila harga menutup di bawah ${sl.round()} sebelum '
          'masuk zona entry, atau IHSG turun tajam (data contoh).',
      hasil: evaluasiHasil(sl: sl, tp1: tp1, tp2: tp2, barSesudah: sesudah),
    );
  }
}
