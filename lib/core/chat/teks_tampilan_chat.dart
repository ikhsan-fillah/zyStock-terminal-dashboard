/// Teks yang dipakai tampilan chat. Dart murni.
library;

import '../format/format_angka.dart';
import '../format/format_tanggal.dart';
import '../idx/kode_saham.dart';
import '../status/freshness_status.dart';
import 'model_chat.dart';

/// CH8 (PUTUSAN Ikhsan 24 Des 2026): subjek chat yang tidak terikat saham,
/// dibuka tombol mengambang. Bukan kode saham, jadi tidak bisa bertabrakan.
const String kodeChatUmum = '*';

/// Kode yang ditulis di layar; indeks ditulis "IHSG".
String labelKodeChat(String kode) =>
    kode == kodeChatUmum ? 'Umum' : (isIndeks(kode) ? 'IHSG' : kode);

/// Status baris "Data BBCA" (aturan e). Sumber yang sengaja dimatikan
/// (berita) tidak menurunkan status. Urutan prioritasnya USULAN.
FreshnessStatus statusDataChat({
  required bool basi,
  required bool adaData,
  required Iterable<FreshnessStatus> sumber,
}) {
  if (!adaData) return FreshnessStatus.kosong;
  // CH8: data basi disebut BASI.
  if (basi) return FreshnessStatus.basi;
  return sumber.any(
        (s) => s == FreshnessStatus.sebagian || s == FreshnessStatus.kosong,
      )
      ? FreshnessStatus.sebagian
      : FreshnessStatus.segar;
}

String _tanggal(String? iso) => formatTanggal(tanggalDariIso(iso));

/// Keterangan di samping tag status. [kurang] nama sumber yang belum lengkap.
String teksStatusDataChat(
  FreshnessStatus status, {
  String? tanggal,
  List<String> kurang = const [],
}) => switch (status) {
  FreshnessStatus.segar => 'penutupan ${_tanggal(tanggal)}',
  FreshnessStatus.basi => 'bar terakhir ${_tanggal(tanggal)}',
  FreshnessStatus.sebagian =>
    'penutupan ${_tanggal(tanggal)} · belum lengkap: '
        '${kurang.isEmpty ? teksKosong : kurang.join(', ')}',
  FreshnessStatus.kosong => 'belum ada data harga',
  FreshnessStatus.dimatikan => 'chat tanpa data saham',
};

/// Baris di bawah jawaban. CH9: hanya "angka ada di data", tidak pernah
/// "benar" atau "terverifikasi"; [perluDicek] null berarti tidak dicek.
String metaJawaban(
  String? tanggal,
  List<String>? perluDicek, {
  bool dariGambar = false,
}) => dariGambar
    ? 'Tidak dicek dengan data app'
    : [
        'Data penutupan ${_tanggal(tanggal)}',
        if (perluDicek != null && perluDicek.isEmpty) 'angka ada di data',
      ].join(' · ');

String _rangkai(List<String> a) => a.length < 2
    ? a.join()
    : '${a.sublist(0, a.length - 1).join(', ')} dan ${a.last}';

/// Kotak peringatan CH9.
String peringatanAngka(List<String> angka) =>
    'Cek dulu: ${_rangkai(angka)} tidak ada di data app. Bisa jadi hasil '
    'hitungan Claude.';

/// Potongan teks jawaban; [ditandai] diberi "?" di layar (CH9).
class PotonganCek {
  /// Membuat potongan.
  const PotonganCek(this.teks, {this.ditandai = false});

  final String teks;
  final bool ditandai;
}

/// Memisahkan angka yang perlu dicek. Angka yang hanya bagian dari angka lain
/// ("765" di dalam "1.765") tidak ikut ditandai.
List<PotonganCek> tandaiAngka(String teks, List<String> angka) {
  if (angka.isEmpty || teks.isEmpty) return [PotonganCek(teks)];
  final pola = RegExp(
    '(?<![\\d.,])(?:${angka.map(RegExp.escape).join('|')})(?![\\d]|[.,]\\d)',
  );
  final hasil = <PotonganCek>[];
  var mulai = 0;
  for (final m in pola.allMatches(teks)) {
    if (m.start > mulai) {
      hasil.add(PotonganCek(teks.substring(mulai, m.start)));
    }
    hasil.add(PotonganCek(m[0]!, ditandai: true));
    mulai = m.end;
  }
  if (mulai < teks.length) hasil.add(PotonganCek(teks.substring(mulai)));
  return hasil;
}

/// CH15: ukuran riwayat; tidak bisa dihitung ditulis "-".
String formatUkuranRiwayat(int? byte) {
  if (byte == null) return teksKosong;
  if (byte == 0) return '0 MB';
  if (byte < 100 * 1024) {
    final kb = (byte / 1024).round();
    return '${formatInt(kb < 1 ? 1 : kb)} KB';
  }
  return '${formatDesimal(byte / (1024 * 1024), 1)} MB';
}

/// Baris di atas daftar riwayat.
String infoRiwayat(int jumlah, int? byte) =>
    '${formatInt(jumlah)} chat · ${formatUkuranRiwayat(byte)}';

/// Pertanyaan pertama sebagai judul; kosong ditulis "-".
String judulRiwayat(Chat chat) {
  for (final p in chat.pesan) {
    if (p.jenis != JenisPesanChat.pengguna) continue;
    final judul = p.teks.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (judul.isNotEmpty) return judul;
  }
  return teksKosong;
}

/// "17 Nov 20.41 · 4 pesan"; garis pemisah tidak dihitung.
String rincianRiwayat(Chat chat) {
  final w = chat.diubah.toLocal();
  String dua(int n) => n.toString().padLeft(2, '0');
  final jumlah = chat.pesan
      .where((p) => p.jenis != JenisPesanChat.pemisah)
      .length;
  return '${w.day} ${namaBulanSingkat(w.month)} ${dua(w.hour)}.'
      '${dua(w.minute)} · ${formatInt(jumlah)} pesan';
}

/// Tiga pertanyaan contoh di chat yang masih kosong (artboard 8). USULAN:
/// pertanyaan IHSG kedua tidak mengandaikan arahnya turun seperti di artboard.
List<String> saranChat(String kode) => kode == kodeChatUmum
    ? const [
        'IHSG hari ini gimana?',
        'Saham apa di watchlist yang menarik?',
        'Apa itu RSI?',
      ]
    : isIndeks(kode)
    ? const [
        'Ringkas kondisi pasar hari ini',
        'Apa yang menggerakkan IHSG hari ini?',
        'Saham apa yang naik paling besar?',
      ]
    : [
        'Ringkas kondisi teknikal $kode',
        'Siapa pembeli dan penjual terbesar?',
        'Apa arti prob_up di panel ML?',
      ];
