/// Isi "Penjelasan istilah" app HP (UX4b). Teks statis di app, tidak dari
/// server. Murni Dart. Salinan dari artboard Istilah (11 Des 2026) dengan tiga
/// penyesuaian yang dicatat di komentar masing-masing.
library;

import '../pemindai/jenuh_bawah.dart';
import '../pemindai/teks_jenuh.dart';

/// Istilah yang punya penjelasan.
enum Istilah {
  /// Stoch RSI.
  stochRsi('Stoch RSI'),

  /// Keluaran ML.
  probUp('prob_up'),

  /// Huruf kategori broker.
  akumDist('Akum dan Dist'),

  /// Kelompok broker.
  bigRitel('BIG dan RITEL'),

  /// Selang kepercayaan win rate.
  wilson95('Wilson 95%'),

  /// Rasio risiko terhadap imbalan.
  rr('R : R'),

  /// Saham yang data brokernya dikumpulkan.
  sahamB('Saham B'),

  /// HJ14. Kondisi jenuh bawah.
  jenuhBawah('Jenuh bawah');

  const Istilah(this.judul);

  /// Judul tampilan.
  final String judul;

  /// Penjelasan utama.
  String get penjelasan => switch (this) {
    Istilah.stochRsi =>
      'Mengukur posisi RSI di antara titik terendah dan tertingginya selama '
          '14 hari, lalu dihaluskan. Nilainya 0 sampai 100.',
    // Pembanding ditulis dengan nama kolomnya, base_rate, sesuai aturan proyek
    // (13 Des 2026). Kata "sekitar": nilainya berbeda tiap baris prediksi.
    Istilah.probUp =>
      'Peluang harga menyentuh batas atas lebih dulu sebelum batas bawah, '
          'bukan peluang naik. Bandingkan dengan base_rate sekitar 0,27.',
    Istilah.akumDist =>
      'A berarti kelompok broker net beli di rentang itu, D net jual, berapa '
          'pun besarnya. Disebut konsisten bila 7D dan 1M sama.',
    Istilah.bigRitel =>
      'Pengelompokan broker menurut kodenya. Dihitung terpisah, bukan '
          'kebalikan satu sama lain. Hanya untuk saham B.',
    Istilah.wilson95 =>
      'Rentang tempat win rate sebenarnya kemungkinan besar berada. Makin '
          'sedikit analisa selesai, makin lebar rentangnya. Di bawah 30 '
          'sampel dianggap kecil.',
    Istilah.rr =>
      'Jarak dari entry ke TP1 dibanding jarak dari entry ke SL. 1 : 2,6 '
          'berarti potensi untung 2,6 kali risiko.',
    // Artboard menulis "Saat ini 5 saham watchlist". Angkanya dibuang: teks
    // statis tidak boleh memuat angka yang berubah (aturan d).
    Istilah.sahamB =>
      'Saham yang data broker hariannya dikumpulkan, yaitu saham watchlist '
          'yang ikut koleksi broker.',
    Istilah.jenuhBawah =>
      'Harga turun dalam, StochRSI dan MACD sama-sama lemah, dan harga '
          'berada dekat support. Garis datar di ikon adalah support.',
  };

  /// Catatan kecil di bawah penjelasan, atau null.
  String? get catatan => switch (this) {
    Istilah.stochRsi =>
      'Pengaturan 14, 14, 3, 3. Jenuh beli bukan berarti pasti turun; harga '
          'bisa bertahan lama di sana saat tren kuat.',
    Istilah.jenuhBawah =>
      'Saham dengan data kurang dari $minimalBarJenuh hari ditulis "belum '
          'dihitung". Semua ambang masih usulan.',
    _ => null,
  };

  /// HJ14. Arti tiap kondisi jenuh bawah, atau kosong.
  List<({KondisiJenuh kondisi, String arti})> get kondisiJenuh =>
      switch (this) {
        Istilah.jenuhBawah => const [
          (
            kondisi: KondisiJenuh.pantau,
            arti:
                'Tiga syarat jenuh bawah terpenuhi. Berlaku sampai '
                '$masaPantau hari bursa.',
          ),
          (
            kondisi: KondisiJenuh.berbalik,
            arti:
                'Dalam masa Pantau, momentum, harga, dan volume membaik di '
                'hari yang sama. Tampil sampai ${masaBerbalik - 1} hari bursa '
                'sesudahnya.',
          ),
          (
            kondisi: KondisiJenuh.batal,
            arti:
                'Harga menutup di bawah support. Tampil di hari itu saja.',
          ),
        ],
        _ => const [],
      };

  /// Penjelasan tambahan berjudul, atau null.
  ({String judul, String isi})? get kotak => switch (this) {
    Istilah.jenuhBawah => const (
      judul: 'Support',
      isi:
          'Harga terendah $jendelaSupport hari sebelum Pantau, lalu dikunci '
          'sampai kondisinya selesai.',
    ),
    _ => null,
  };

  /// HJ8. Kalimat wajib yang ditonjolkan, atau null.
  String? get peringatan => switch (this) {
    Istilah.jenuhBawah => kalimatKondisiJenuh,
    _ => null,
  };

  /// Tiga zona (nilai, kata) untuk ditampilkan sebagai kotak kecil, atau
  /// kosong. Batas sama dengan `zonaStoch` (di bawah 20, di atas 80); artboard
  /// menulis "≤ 20" dan "≥ 80", yang berbeda tepat di batas.
  List<({String nilai, String kata})> get zona => switch (this) {
    Istilah.stochRsi => const [
      (nilai: '< 20', kata: 'jenuh jual'),
      (nilai: '20 sampai 80', kata: '◆ netral'),
      (nilai: '> 80', kata: 'jenuh beli'),
    ],
    _ => const [],
  };
}
