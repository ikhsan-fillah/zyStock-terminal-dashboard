/// Level S/R dari jendela chart yang sedang tampil, per saham (CH8).
///
/// Diisi chart Detail setelah frame; dibaca data chat. Zoom chart disimpan di
/// State widget, jadi tanpa ini tidak bisa diketahui dari luar. Nilai terakhir
/// tetap ada setelah chartnya ditutup ("pakai jendela terakhir").
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/indikator/sr_fibo.dart';

/// Level satu jendela chart.
@immutable
class LevelTampil {
  /// Membuat level.
  const LevelTampil({
    required this.jumlahBar,
    required this.tanggalAkhir,
    required this.sr,
    this.disembunyikan = false,
  });

  /// Banyak bar di jendela.
  final int jumlahBar;

  /// Tanggal bar terakhir jendela.
  final DateTime tanggalAkhir;

  /// Level mentah, sama dengan yang digambar.
  final HasilSr sr;

  /// S/R sedang disembunyikan di chart.
  final bool disembunyikan;

  static List<(double, int)> _nilai(List<LevelSr> l) => [
    for (final x in l) (x.harga, x.sentuhan),
  ];

  @override
  bool operator ==(Object other) =>
      other is LevelTampil &&
      other.jumlahBar == jumlahBar &&
      other.tanggalAkhir == tanggalAkhir &&
      other.disembunyikan == disembunyikan &&
      listEquals(_nilai(other.sr.support), _nilai(sr.support)) &&
      listEquals(_nilai(other.sr.resist), _nilai(sr.resist));

  @override
  int get hashCode => Object.hash(
    jumlahBar,
    tanggalAkhir,
    disembunyikan,
    Object.hashAll(_nilai(sr.support)),
    Object.hashAll(_nilai(sr.resist)),
  );
}

/// Level terakhir per kode saham.
class LevelTampilNotifier extends Notifier<Map<String, LevelTampil>> {
  @override
  Map<String, LevelTampil> build() => const {};

  /// Mencatat level [kode]; tidak memberi tahu siapa pun bila nilainya sama.
  void lapor(String kode, LevelTampil level) {
    if (state[kode] == level) return;
    state = {...state, kode: level};
  }
}

/// Level S/R yang sedang (atau terakhir) tampil.
final levelTampilProvider =
    NotifierProvider<LevelTampilNotifier, Map<String, LevelTampil>>(
      LevelTampilNotifier.new,
    );
