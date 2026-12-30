/// Aturan tampilan chat di HP (CP14, CP18, CP19, CP21, CP22). Dart murni.
library;

import '../chat/format_jawaban.dart';
import '../chat/teks_tampilan_chat.dart';
import '../format/format_angka.dart';
import '../format/format_tanggal.dart';
import '../idx/kode_saham.dart';
import '../swing/analisa_b/penyebab_gagal.dart';
import 'model_chat_hp.dart';

/// CP14: antre lebih lama dari ini berarti laptop belum menjawab.
const Duration batasBelumMenjawabHp = Duration(minutes: 1);

/// CP18: paragraf pertama sepanjang ini atau kurang jadi kalimat utama.
const int batasKalimatUtamaHp = 160;

/// Keadaan satu pertanyaan di layar (tabel CP14).
enum KeadaanTanyaHp {
  /// Menunggu laptop.
  terkirim,

  /// Menunggu lebih dari [batasBelumMenjawabHp].
  belumDijawab,

  /// Laptop mengambil data.
  ambilData,

  /// Claude berpikir.
  berpikir,

  /// Jawaban sedang ditulis.
  menulis,

  /// Selesai.
  selesai,

  /// Dihentikan pengguna; jawabannya belum lengkap.
  dihentikan,

  /// Batas langganan Claude penuh.
  langgananPenuh,

  /// Gagal karena sebab lain.
  gagal,

  /// Tidak diambil laptop dalam 12 jam.
  kedaluwarsa,

  /// Dibatalkan sebelum ada huruf; barisnya disembunyikan (CP15).
  dibatalkan,
}

/// Keadaan [p] pada waktu [sekarang].
KeadaanTanyaHp keadaanTanyaHp(PesanChatHp p, DateTime sekarang) =>
    switch (p.status) {
      StatusChatHp.antre =>
        sekarang.difference(p.dibuat) > batasBelumMenjawabHp
            ? KeadaanTanyaHp.belumDijawab
            : KeadaanTanyaHp.terkirim,
      StatusChatHp.berjalan =>
        (p.jawaban ?? '').isNotEmpty
            ? KeadaanTanyaHp.menulis
            : switch (p.tahap) {
                TahapChatHp.berpikir => KeadaanTanyaHp.berpikir,
                TahapChatHp.menulis => KeadaanTanyaHp.menulis,
                TahapChatHp.ambilData || null => KeadaanTanyaHp.ambilData,
              },
      StatusChatHp.selesai => KeadaanTanyaHp.selesai,
      StatusChatHp.dihentikan => KeadaanTanyaHp.dihentikan,
      StatusChatHp.gagal =>
        p.penyebab == PenyebabGagal.langganan
            ? KeadaanTanyaHp.langgananPenuh
            : KeadaanTanyaHp.gagal,
      StatusChatHp.kedaluwarsa => KeadaanTanyaHp.kedaluwarsa,
      StatusChatHp.batal => KeadaanTanyaHp.dibatalkan,
    };

/// Teks di bawah penanda kemajuan; kosong untuk keadaan yang sudah berakhir.
String teksTahapHp(KeadaanTanyaHp keadaan, String kode) => switch (keadaan) {
  KeadaanTanyaHp.terkirim => 'Pertanyaan terkirim, menunggu laptop',
  KeadaanTanyaHp.ambilData =>
    'Laptop mengambil data '
        '${kode == kodeChatUmum ? 'pasar' : labelKodeChat(kode)}',
  KeadaanTanyaHp.berpikir => 'Claude sedang berpikir',
  KeadaanTanyaHp.menulis => 'Claude sedang menulis',
  _ => '',
};

/// Satu baris tiga kolom di jawaban.
class BarisNilai {
  /// Membuat baris.
  const BarisNilai(this.nilai, this.nama, this.sisa);

  /// Angka (kolom pertama).
  final String nilai;

  /// Nama, sampai koma pertama.
  final String nama;

  /// Sisa keterangan, diawali komanya.
  final String sisa;
}

/// Satu bagian jawaban di layar HP.
sealed class BagianJawabanHp {
  const BagianJawabanHp();
}

/// Kalimat utama berhuruf besar.
final class KalimatUtamaHp extends BagianJawabanHp {
  /// Membuat kalimat utama.
  const KalimatUtamaHp(this.isi);

  /// Potongan teksnya.
  final List<PotonganJawaban> isi;
}

/// Paragraf biasa.
final class ParagrafJawabanHp extends BagianJawabanHp {
  /// Membuat paragraf.
  const ParagrafJawabanHp(this.isi);

  /// Potongan teksnya.
  final List<PotonganJawaban> isi;
}

/// Butir daftar biasa.
final class ButirJawabanHp extends BagianJawabanHp {
  /// Membuat butir.
  const ButirJawabanHp(this.isi);

  /// Potongan teksnya.
  final List<PotonganJawaban> isi;
}

/// Deretan butir berangka.
final class BarisNilaiHp extends BagianJawabanHp {
  /// Membuat deretan.
  const BarisNilaiHp(this.baris);

  /// Barisnya.
  final List<BarisNilai> baris;
}

final RegExp _angka = RegExp(r'\d');

/// Butir yang diawali teks tebal berisi angka jadi baris; selain itu null.
BarisNilai? _barisNilai(List<PotonganJawaban> butir) {
  if (butir.isEmpty || !butir.first.tebal) return null;
  final nilai = butir.first.teks.trim();
  if (!_angka.hasMatch(nilai)) return null;
  final sisa = butir.skip(1).map((p) => p.teks).join().trim();
  final koma = sisa.indexOf(', ');
  return koma < 0
      ? BarisNilai(nilai, sisa, '')
      : BarisNilai(nilai, sisa.substring(0, koma), sisa.substring(koma));
}

/// CP18: menyusun [teks] jawaban. Apa pun isinya tidak pernah melempar.
List<BagianJawabanHp> susunJawabanHp(
  String teks, {
  bool masihBerjalan = false,
}) {
  final hasil = <BagianJawabanHp>[];
  for (final blok in uraiJawaban(teks, masihBerjalan: masihBerjalan)) {
    switch (blok) {
      case BlokParagraf(:final isi):
        final panjang = isi.fold<int>(0, (n, p) => n + p.teks.length);
        hasil.add(
          hasil.isEmpty && panjang <= batasKalimatUtamaHp
              ? KalimatUtamaHp(isi)
              : ParagrafJawabanHp(isi),
        );
      case BlokDaftar(:final butir):
        var deret = <BarisNilai>[];
        void tutupDeret() {
          if (deret.isEmpty) return;
          hasil.add(BarisNilaiHp(deret));
          deret = <BarisNilai>[];
        }
        for (final b in butir) {
          final baris = _barisNilai(b);
          if (baris != null) {
            deret.add(baris);
          } else if (b.isNotEmpty) {
            tutupDeret();
            hasil.add(ButirJawabanHp(b));
          }
        }
        tutupDeret();
    }
  }
  return hasil;
}

/// CP19: keterangan di bawah jawaban. Tidak pernah "benar" atau
/// "terverifikasi"; [perluDicek] null berarti tidak dicek.
String keteranganJawabanHp(
  String? tanggal,
  List<String>? perluDicek, {
  bool dariGambar = false,
}) => dariGambar
    // CG6: angka dari gambar tidak bisa dicek.
    ? 'Tidak dicek dengan data app'
    : 'Penutupan ${formatTanggal(tanggalDariIso(tanggal))}'
          '${perluDicek != null && perluDicek.isEmpty ? ', angka ada di data' : ''}';

/// CP21: keping konteks berputar saham terpilih, IHSG, Umum (U, menurut
/// artboard). [sahamTerpilih] IHSG berarti hanya IHSG dan Umum.
String kodeBerikutnyaHp(String kode, String sahamTerpilih) {
  final daftar = [
    if (!isIndeks(sahamTerpilih)) sahamTerpilih,
    kodeIhsgYahoo,
    kodeChatUmum,
  ];
  return daftar[(daftar.indexOf(kode) + 1) % daftar.length];
}

/// Tulisan tombol Tanya (DK3).
enum KeadaanTombolTanya {
  /// Biasa.
  tanya,

  /// Ada pertanyaan yang belum berakhir.
  proses,

  /// Ada jawaban yang belum dibuka (CP22).
  siap,
}

/// Jawaban selesai terbaru di semua chat, atau null.
({ChatHp chat, PesanChatHp pesan})? jawabanTerbaruHp(List<ChatHp> daftar) {
  ({ChatHp chat, PesanChatHp pesan})? hasil;
  DateTime? waktu;
  for (final chat in daftar) {
    for (final p in chat.pesan) {
      if (p.status != StatusChatHp.selesai) continue;
      final w = p.selesai ?? p.kabar ?? p.dibuat;
      if (waktu == null || w.isAfter(waktu)) {
        waktu = w;
        hasil = (chat: chat, pesan: p);
      }
    }
  }
  return hasil;
}

/// Keadaan tombol; [dibaca] id jawaban terakhir yang sudah dibuka.
KeadaanTombolTanya keadaanTombolTanya(List<ChatHp> daftar, String? dibaca) {
  if (daftar.any((c) => c.pesan.any((p) => p.status.aktif))) {
    return KeadaanTombolTanya.proses;
  }
  final terbaru = jawabanTerbaruHp(daftar);
  return terbaru != null && terbaru.pesan.id != dibaca
      ? KeadaanTombolTanya.siap
      : KeadaanTombolTanya.tanya;
}

/// Satu baris di layar Riwayat (CP23).
class BarisRiwayatHp {
  /// Membuat baris.
  const BarisRiwayatHp({
    required this.chatId,
    required this.kode,
    required this.judul,
    required this.rincian,
    required this.aktif,
  });

  /// Id chat.
  final String chatId;

  /// Subjek chat.
  final String kode;

  /// Pertanyaan terakhir.
  final String judul;

  /// "23 Des 20.41, 4 pesan", atau "Menunggu laptop".
  final String rincian;

  /// Ada pertanyaan yang belum berakhir.
  final bool aktif;
}

/// CP23: baris riwayat menurut urutan [daftar] (kegiatan terbaru dulu). Chat
/// tanpa pertanyaan, atau yang isinya hanya dibatalkan, tidak ikut.
List<BarisRiwayatHp> susunRiwayatHp(List<ChatHp> daftar) {
  final hasil = <BarisRiwayatHp>[];
  for (final chat in daftar) {
    final pesan = [
      for (final p in chat.pesan)
        if (p.status != StatusChatHp.batal) p,
    ];
    if (pesan.isEmpty) continue;
    final aktif = pesan.any((p) => p.status.aktif);
    final judul = pesan.last.pertanyaan.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Pertanyaan dan jawaban masing-masing satu pesan.
    final jumlah = pesan.fold<int>(
      0,
      (n, p) => n + ((p.jawaban ?? '').isEmpty ? 1 : 2),
    );
    final w = chat.terakhir.toLocal();
    String dua(int n) => n.toString().padLeft(2, '0');
    hasil.add(
      BarisRiwayatHp(
        chatId: chat.id,
        kode: chat.kode,
        judul: judul.isEmpty ? teksKosong : judul,
        aktif: aktif,
        rincian: aktif
            ? 'Menunggu laptop'
            : '${w.day} ${namaBulanSingkat(w.month)} ${dua(w.hour)}.'
                  '${dua(w.minute)}, ${formatInt(jumlah)} pesan',
      ),
    );
  }
  return hasil;
}
