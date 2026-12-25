/// Teks jenuh bawah yang sama di desktop dan HP: kalimat JB11 dan baris IHSG
/// JB13. Murni Dart.
library;

import '../../data/models/price_bar.dart';
import '../format/format_angka.dart';

/// JB11. Kalimat yang selalu tampil di tab dan di tabel IHSG.
const String kalimatKondisiJenuh =
    'Ini kondisi, bukan sinyal beli. Pada uji 2010–2026, aturan masuk dari '
    'kondisi ini rugi setelah biaya.';

/// Satu baris keterangan IHSG; [lemah] = peringatan.
typedef BarisIhsgJenuh = ({String teks, bool lemah});

/// JB13. IHSG hanya peringatan, tidak mengubah kondisi saham. [ihsg] terlama
/// dulu; null atau kurang dari 21 bar lengkap = "-".
List<BarisIhsgJenuh> barisIhsgJenuh(List<PriceBar>? ihsg) {
  final tutup = [
    for (final b in ihsg ?? const <PriceBar>[])
      // Sama dengan chart: bar OHLC tidak lengkap dilewati.
      if (b.lengkap) b.close!,
  ];
  final n = tutup.length;
  if (n < 21) return const [(teks: teksKosong, lemah: false)];
  final kini = tutup[n - 1];
  final ma20 = tutup.sublist(n - 20).reduce((a, b) => a + b) / 20;
  final terendah = tutup.sublist(n - 21, n - 1).reduce((a, b) => a < b ? a : b);
  final angka = formatInt(kini);
  return [
    if (kini < ma20)
      (
        teks:
            '! IHSG $angka, di bawah MA20 (${formatInt(ma20)}). '
            'Pasar sedang lemah.',
        lemah: true,
      ),
    if (kini < terendah)
      (teks: '! IHSG $angka, tutup di bawah terendah 20 hari.', lemah: true),
    if (kini >= ma20 && kini >= terendah)
      (teks: 'IHSG $angka, di atas MA20 (${formatInt(ma20)}).', lemah: false),
  ];
}
