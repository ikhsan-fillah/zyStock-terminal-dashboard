/// JB14. Garis support dan penanda kondisi jenuh bawah untuk chart Detail,
/// dalam indeks bar dan harga. Dart murni; koordinatnya dihitung `SceneChart`.
library;

import '../pemindai/jenuh_bawah.dart';

/// Satu potongan garis support: bar [awal] sampai [akhir] (inklusif) yang
/// kondisinya berlaku dengan support yang sama.
class GarisSupportJenuh {
  /// Membuat potongan garis.
  const GarisSupportJenuh({
    required this.awal,
    required this.akhir,
    required this.support,
    required this.berlaku,
  });

  /// Indeks bar pertama di data chart.
  final int awal;

  /// Indeks bar terakhir.
  final int akhir;

  /// Harga support.
  final double support;

  /// Sampai bar terakhir data, jadi garisnya diberi label harga di sumbu.
  final bool berlaku;
}

/// Penanda di hari kondisi mulai.
class TandaJenuhBar {
  /// Membuat penanda.
  const TandaJenuhBar({
    required this.indeks,
    required this.kondisi,
    required this.support,
  });

  /// Indeks bar di data chart.
  final int indeks;

  /// Kondisi yang mulai.
  final KondisiJenuh kondisi;

  /// Support hari itu, null bila tidak ada.
  final double? support;
}

/// Semua garis dan penanda satu saham, sejajar dengan bar chart.
class JenuhChart {
  const JenuhChart._(this.garis, this.tanda, this.kondisi);

  /// Menyusun dari hasil per bar [hari] dan [tanggalBar] milik chart (terlama
  /// dulu). Hari yang tanggalnya tidak ada di chart dilewati.
  factory JenuhChart.susun(List<HariJenuh> hari, List<DateTime> tanggalBar) {
    final indeks = {
      for (var i = 0; i < tanggalBar.length; i++) tanggalBar[i]: i,
    };
    final garis = <GarisSupportJenuh>[];
    final tanda = <TandaJenuhBar>[];
    final kondisi = <int, KondisiJenuh>{};
    KondisiJenuh? sebelum;
    var adaSebelum = false;
    for (final h in hari) {
      final i = indeks[h.tanggal];
      if (i == null) continue;
      final k = h.kondisi;
      if (k != null) {
        kondisi[i] = k;
        // "Mulai" = hari pertama dari deretan kondisi yang sama. Hari pertama
        // hasil tidak punya pembanding, jadi dipakai umurnya.
        if (adaSebelum ? k != sebelum : h.umurBar == 0) {
          tanda.add(TandaJenuhBar(indeks: i, kondisi: k, support: h.support));
        }
        final s = h.support;
        if (s != null) {
          final lanjut =
              garis.isNotEmpty &&
              garis.last.akhir == i - 1 &&
              garis.last.support == s;
          final awal = lanjut ? garis.removeLast().awal : i;
          garis.add(
            GarisSupportJenuh(
              awal: awal,
              akhir: i,
              support: s,
              berlaku: i == tanggalBar.length - 1,
            ),
          );
        }
      }
      sebelum = k;
      adaSebelum = true;
    }
    return JenuhChart._(garis, tanda, kondisi);
  }

  /// HJ3. Satu garis dari hitungan server (tanpa riwayat per hari): bar dari
  /// [mulai] sampai [sampai]. Tanpa penanda.
  factory JenuhChart.satu({
    required DateTime mulai,
    required DateTime sampai,
    required double support,
    required List<DateTime> tanggalBar,
  }) {
    final awal = tanggalBar.indexWhere((t) => !t.isBefore(mulai));
    final akhir = tanggalBar.lastIndexWhere((t) => !t.isAfter(sampai));
    return JenuhChart._(
      [
        if (awal >= 0 && akhir >= awal)
          GarisSupportJenuh(
            awal: awal,
            akhir: akhir,
            support: support,
            berlaku: akhir == tanggalBar.length - 1,
          ),
      ],
      const [],
      const {},
    );
  }

  /// Potongan garis, terlama dulu.
  final List<GarisSupportJenuh> garis;

  /// Penanda, terlama dulu.
  final List<TandaJenuhBar> tanda;

  /// Kondisi per indeks bar (hanya bar yang punya kondisi).
  final Map<int, KondisiJenuh> kondisi;
}
