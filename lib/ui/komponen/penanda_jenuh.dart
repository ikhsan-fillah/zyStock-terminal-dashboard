/// JB10. Satu sumber simbol, kata, dan warna kondisi jenuh bawah, dipakai tab
/// Detail, chart, watchlist, dan Pemindai. Juga kalimat JB11 dan baris IHSG
/// JB13 supaya bunyinya sama di semua tempat.
library;

import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../data/models/price_bar.dart';
import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';

/// JB11. Kalimat yang selalu tampil di tab dan di tabel IHSG.
const String kalimatKondisiJenuh =
    'Ini kondisi, bukan sinyal beli. Pada uji 2010–2026, aturan masuk dari '
    'kondisi ini rugi setelah biaya.';

/// JB10. Simbol, kata, dan warna tiap kondisi.
extension TampilanKondisiJenuh on KondisiJenuh {
  /// Simbol.
  String get simbol => switch (this) {
    KondisiJenuh.pantau => '◇',
    KondisiJenuh.berbalik => '◆',
    KondisiJenuh.batal => '✕',
  };

  /// Kata.
  String get kata => switch (this) {
    KondisiJenuh.pantau => 'Pantau',
    KondisiJenuh.berbalik => 'Berbalik',
    KondisiJenuh.batal => 'Batal',
  };

  /// Warna teks dan simbol.
  Color get warna => switch (this) {
    KondisiJenuh.pantau => ZyColors.warn,
    KondisiJenuh.berbalik => ZyColors.accent,
    KondisiJenuh.batal => ZyColors.textBright,
  };

  /// Warna latar tag.
  Color get latar => switch (this) {
    KondisiJenuh.pantau => ZyColors.tagSebagianBg,
    KondisiJenuh.berbalik => ZyColors.jenuhBerbalikBg,
    KondisiJenuh.batal => ZyColors.tagInfoBg,
  };
}

/// Simbol saja, untuk sel sempit. Katanya ada di tooltip dan label pembaca
/// layar, karena ◆ di app juga berarti "netral" (JB10, aturan f).
class PenandaJenuh extends StatelessWidget {
  /// Membuat simbol [kondisi].
  const PenandaJenuh(this.kondisi, {this.ukuran = 11, super.key});

  /// Kondisi.
  final KondisiJenuh kondisi;

  /// Ukuran huruf.
  final double ukuran;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: kondisi.kata,
    excludeSemantics: true,
    child: Tooltip(
      message: kondisi.kata,
      child: Text(
        kondisi.simbol,
        maxLines: 1,
        softWrap: false,
        style: ZyText.tag.copyWith(fontSize: ukuran, color: kondisi.warna),
      ),
    ),
  );
}

/// Tag 16 px berisi simbol dan kata.
class TagJenuh extends StatelessWidget {
  /// Membuat tag [kondisi].
  const TagJenuh(this.kondisi, {super.key});

  /// Kondisi.
  final KondisiJenuh kondisi;

  @override
  Widget build(BuildContext context) => Container(
    height: 16,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: kondisi.latar,
      borderRadius: BorderRadius.circular(3),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${kondisi.simbol} ${kondisi.kata}',
          maxLines: 1,
          softWrap: false,
          style: ZyText.tag.copyWith(color: kondisi.warna),
        ),
      ],
    ),
  );
}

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
