/// Riwayat saham yang terakhir dibuka (UX1c). Murni Dart: disimpan lokal di
/// HP oleh `PengaturanSeluler`, tidak pernah dikirim ke server.
library;

import 'dart:convert';

/// Batas riwayat.
const int batasRiwayatCari = 5;

final RegExp _kodeSaham = RegExp(r'^[A-Z]{4}$');

/// Satu saham yang pernah dibuka dan kapan.
class EntriRiwayatCari {
  /// Membuat entri. [waktu] dipakai sebagai instan (UTC).
  EntriRiwayatCari(this.kode, DateTime waktu) : waktu = waktu.toUtc();

  /// Kode saham empat huruf.
  final String kode;

  /// Waktu terakhir dibuka (UTC).
  final DateTime waktu;

  @override
  bool operator ==(Object other) =>
      other is EntriRiwayatCari && other.kode == kode && other.waktu == waktu;

  @override
  int get hashCode => Object.hash(kode, waktu);
}

/// Riwayat tak berubah: terbaru di atas, tanpa duplikat, paling banyak
/// [batasRiwayatCari].
class RiwayatCari {
  /// Membuat riwayat dari [entri] yang sudah berurutan.
  const RiwayatCari([this.entri = const []]);

  /// Membaca teks JSON simpanan. Isi rusak, bukan kode saham, atau waktu tak
  /// terbaca dibuang satu per satu; tidak pernah melempar.
  factory RiwayatCari.dariJson(String? teks) {
    if (teks == null) return const RiwayatCari();
    final Object? isi;
    try {
      isi = jsonDecode(teks);
    } on FormatException {
      return const RiwayatCari();
    }
    if (isi is! List) return const RiwayatCari();
    final hasil = <EntriRiwayatCari>[];
    for (final e in isi) {
      if (e is! Map) continue;
      final kode = e['kode'];
      final waktu = e['waktu'];
      final instan = waktu is String ? DateTime.tryParse(waktu) : null;
      if (kode is! String || !_kodeSaham.hasMatch(kode) || instan == null) {
        continue;
      }
      if (hasil.any((x) => x.kode == kode)) continue;
      hasil.add(EntriRiwayatCari(kode, instan));
    }
    hasil.sort((a, b) => b.waktu.compareTo(a.waktu));
    return RiwayatCari(List.unmodifiable(hasil.take(batasRiwayatCari)));
  }

  /// Entri, terbaru di atas.
  final List<EntriRiwayatCari> entri;

  /// Kosong.
  bool get kosong => entri.isEmpty;

  /// Kode berurutan, terbaru dulu.
  List<String> get kode => [for (final e in entri) e.kode];

  /// Menambah [kode] pada [waktu]. Duplikat dipindah ke atas, yang melewati
  /// batas dibuang dari ujung lama. Teks yang bukan kode saham (mis. IHSG)
  /// tidak dicatat dan mengembalikan riwayat yang sama.
  RiwayatCari tambah(String kode, DateTime waktu) {
    if (!_kodeSaham.hasMatch(kode)) return this;
    final baru = [
      EntriRiwayatCari(kode, waktu),
      for (final e in entri)
        if (e.kode != kode) e,
    ];
    return RiwayatCari(List.unmodifiable(baru.take(batasRiwayatCari)));
  }

  /// Riwayat kosong.
  RiwayatCari hapusSemua() => const RiwayatCari();

  /// Teks JSON untuk disimpan.
  String keJson() => jsonEncode([
    for (final e in entri) {'kode': e.kode, 'waktu': e.waktu.toIso8601String()},
  ]);
}

/// Waktu relatif singkat: "baru saja", "5 menit lalu", "3 jam lalu",
/// "kemarin", "4 hari lalu". Lebih dari 30 hari: "lebih dari sebulan lalu".
/// Waktu di masa depan (jam HP diubah) dibaca "baru saja".
String teksWaktuRelatif(DateTime waktu, DateTime sekarang) {
  final selisih = sekarang.difference(waktu);
  if (selisih.inMinutes < 1) return 'baru saja';
  if (selisih.inMinutes < 60) return '${selisih.inMinutes} menit lalu';
  if (selisih.inHours < 24) return '${selisih.inHours} jam lalu';
  if (selisih.inDays == 1) return 'kemarin';
  if (selisih.inDays <= 30) return '${selisih.inDays} hari lalu';
  return 'lebih dari sebulan lalu';
}
