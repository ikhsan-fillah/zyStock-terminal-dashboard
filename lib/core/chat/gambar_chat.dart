/// Aturan lampiran gambar chat (CH12). Murni Dart.
library;

import 'konstanta_chat.dart';

/// Teks saat berkas bukan PNG atau JPG, atau tidak bisa dibaca.
const String pesanBukanGambar = 'Berkas ini bukan gambar PNG atau JPG.';

/// Teks saat hasil olahan masih di atas [batasByteGambarChat].
const String pesanGambarTerlaluBesar =
    'Gambar terlalu besar: masih di atas 4 MB setelah diperkecil.';

/// CH12: peringatan yang selalu tampil di dekat gambar.
const String peringatanKirimGambar =
    'Gambar dikirim ke Claude. Tutupi dulu saldo dan nama akun.';

/// Pertanyaan bila gambar dikirim tanpa tulisan. USULAN (artboard 8c).
const String pertanyaanBawaanGambar = 'Gimana menurutmu chart ini?';

bool _awalan(List<int> byte, List<int> tanda) {
  if (byte.length < tanda.length) return false;
  for (var i = 0; i < tanda.length; i++) {
    if (byte[i] != tanda[i]) return false;
  }
  return true;
}

/// CH12: berkas yang diterima hanya PNG atau JPG, dilihat dari isinya.
bool berkasGambarDidukung(List<int> byte) =>
    _awalan(byte, const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) ||
    _awalan(byte, const [0xFF, 0xD8, 0xFF]);

/// CH12: ukuran sesudah sisi terpanjang diperkecil ke
/// [sisiTerpanjangGambarChat]; yang sudah kecil tidak diubah.
({int lebar, int tinggi}) ukuranGambarDiperkecil(int lebar, int tinggi) {
  final panjang = lebar > tinggi ? lebar : tinggi;
  if (panjang <= sisiTerpanjangGambarChat) {
    return (lebar: lebar, tinggi: tinggi);
  }
  int kecil(int sisi) {
    final n = (sisi * sisiTerpanjangGambarChat / panjang).round();
    return n < 1 ? 1 : n;
  }

  return (lebar: kecil(lebar), tinggi: kecil(tinggi));
}
