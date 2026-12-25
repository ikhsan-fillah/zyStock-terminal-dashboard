/// JB10. Satu sumber simbol, kata, dan warna kondisi jenuh bawah, dipakai tab
/// Detail, chart, watchlist, dan Pemindai. Juga kalimat JB11 dan baris IHSG
/// JB13 supaya bunyinya sama di semua tempat.
library;

import 'package:flutter/material.dart';

import '../../core/pemindai/jenuh_bawah.dart';
import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';

// Teksnya di lib/core supaya app HP memakai bunyi yang sama (HJ1, HJ8).
export '../../core/pemindai/teks_jenuh.dart';

/// JB10. Simbol, kata, dan warna tiap kondisi.
extension TampilanKondisiJenuh on KondisiJenuh {
  /// Simbol.
  String get simbol => switch (this) {
    KondisiJenuh.pantau => '◇',
    KondisiJenuh.berbalik => '◆',
    KondisiJenuh.batal => '✕',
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
