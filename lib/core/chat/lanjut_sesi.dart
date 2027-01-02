/// Sesi baru, resume, atau pulih (CH6). Murni Dart.
library;

import 'konstanta_chat.dart';
import 'model_chat.dart';
import 'pembaca_stream.dart';

/// Sesi yang dipakai untuk satu kiriman.
sealed class KeputusanSesi {
  const KeputusanSesi(this.idSesi, {this.riwayat});

  /// Nomor sesi claude.
  final String idSesi;

  /// Teks "PERCAKAPAN SEBELUMNYA" yang ikut dikirim, atau null.
  final String? riwayat;

  /// Memakai `--resume`.
  bool get lanjutkan => this is SesiLanjut;
}

/// Sesi dengan nomor baru.
final class SesiBaru extends KeputusanSesi {
  /// Membuat keputusan.
  const SesiBaru(super.idSesi, {super.riwayat});
}

/// Melanjutkan sesi yang sah.
final class SesiLanjut extends KeputusanSesi {
  /// Membuat keputusan.
  const SesiLanjut(super.idSesi);
}

/// Pengganti sesi yang hilang. Tidak dipulihkan lagi (tidak berulang).
final class SesiPulih extends KeputusanSesi {
  /// Membuat keputusan.
  const SesiPulih(super.idSesi, {super.riwayat});
}

/// CH6. [idBaru] harus UUID yang belum pernah dipakai; hanya terpakai bila
/// chat belum punya sesi sah. Jawaban pertama yang gagal atau dihentikan
/// sebelum `result` tidak mengesahkan sesi, jadi percobaan berikutnya memakai
/// nomor baru.
KeputusanSesi tentukanSesi(Chat chat, {required String idBaru}) {
  final id = chat.idSesi;
  if (id != null) return SesiLanjut(id);
  // Sudah pernah ada jawaban utuh tetapi sesinya tidak ada lagi (pemulihan
  // yang gagal): sertakan percakapannya.
  final pernahDijawab = chat.pesan.any(
    (p) =>
        p.jenis == JenisPesanChat.claude && p.status == StatusPesanChat.selesai,
  );
  return SesiBaru(
    idBaru,
    riwayat: pernahDijawab ? riwayatPercakapan(chat.pesan) : null,
  );
}

/// CH6: null berarti tidak dipulihkan. Hanya `--resume` yang gagal karena
/// sesinya tidak ada, dan hanya satu kali; kuota, login, dan waktu tidak
/// membuat sesi baru.
SesiPulih? pulihkanSesi({
  required KeputusanSesi sebelumnya,
  required ChatGagal gagal,
  required Chat chat,
  required String idBaru,
}) {
  if (sebelumnya is! SesiLanjut || !gagal.sesiTidakAda) return null;
  return SesiPulih(idBaru, riwayat: riwayatPercakapan(chat.pesan));
}

/// Paling banyak [batasPesanRiwayat] pesan terakhir sebagai teks. Pertanyaan
/// yang belum atau gagal dijawab tidak ikut. Null bila tidak ada isinya.
String? riwayatPercakapan(List<PesanChat> pesan) {
  final baris = <String>[];
  PesanChat? tanya;
  for (final p in pesan) {
    switch (p.jenis) {
      case JenisPesanChat.pengguna:
        tanya = p;
      case JenisPesanChat.claude:
        if (tanya == null || p.teks.isEmpty) continue;
        final henti = p.status == StatusPesanChat.dihentikan
            ? ' (dihentikan)'
            : '';
        baris
          ..add('Pengguna: ${tanya.teks}')
          ..add('Claude: ${p.teks}$henti');
        tanya = null;
      case JenisPesanChat.gagal:
        tanya = null;
      case JenisPesanChat.pemisah:
        break;
    }
  }
  if (baris.isEmpty) return null;
  final awal = baris.length > batasPesanRiwayat
      ? baris.length - batasPesanRiwayat
      : 0;
  return ['PERCAKAPAN SEBELUMNYA', ...baris.sublist(awal)].join('\n');
}
