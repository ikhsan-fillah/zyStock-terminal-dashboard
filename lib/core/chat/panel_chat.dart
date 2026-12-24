/// Panel yang punya tombol "Tanya", dengan saran pertanyaannya. Murni Dart.
library;

/// Panel asal pertanyaan.
enum PanelChat {
  /// Status data hari ini di IHSG.
  statusData('Status data hari ini');

  const PanelChat(this.nama);

  /// Nama tampilan, ikut terkirim bersama pertanyaan.
  final String nama;

  /// Tiga saran pertanyaan. Dua pertama dari artboard 8c; yang ketiga USULAN.
  List<String> saran(String kode) {
    const baca = 'Jelaskan cara membaca panel ini';
    return switch (this) {
      statusData => [
        'Data apa yang belum lengkap?',
        'Apa akibatnya kalau data basi?',
        baca,
      ],
    };
  }
}
