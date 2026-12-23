/// Panel yang punya tombol "Tanya", dengan saran pertanyaannya. Murni Dart.
library;

import 'teks_tampilan_chat.dart';

/// Panel asal pertanyaan.
enum PanelChat {
  /// Teknikal di Detail.
  teknikal('Teknikal'),

  /// Broker summary di Detail.
  broker('Broker summary'),

  /// Riwayat prediksi ML di Detail.
  skorMl('Skor ML'),

  /// Status data hari ini di IHSG.
  statusData('Status data hari ini');

  const PanelChat(this.nama);

  /// Nama tampilan, ikut terkirim bersama pertanyaan.
  final String nama;

  /// Tiga saran pertanyaan. Broker dan dua pertama Status data dari artboard
  /// 8c; selebihnya USULAN.
  List<String> saran(String kode) {
    const baca = 'Jelaskan cara membaca panel ini';
    final k = labelKodeChat(kode);
    return switch (this) {
      teknikal => [
        'Ringkas kondisi teknikal $k',
        'Di mana support dan resist terdekat?',
        baca,
      ],
      broker => [
        'Siapa pembeli dan penjual terbesar?',
        'Kenapa ada tanda perlu cek?',
        baca,
      ],
      skorMl => [
        'Apa arti prob_up di panel ML?',
        'Bagaimana skor $k dibanding base rate?',
        baca,
      ],
      statusData => [
        'Data apa yang belum lengkap?',
        'Apa akibatnya kalau data basi?',
        baca,
      ],
    };
  }
}
