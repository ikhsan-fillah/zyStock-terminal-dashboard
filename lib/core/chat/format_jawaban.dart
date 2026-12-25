/// Pengurai kecil jawaban chat (CH10): paragraf, `**tebal**`, dan daftar
/// berawalan "- ". Selain itu teks biasa; tautan tidak jadi tautan. Murni Dart.
library;

/// Sepotong teks, tebal atau tidak.
class PotonganJawaban {
  /// Membuat potongan.
  const PotonganJawaban(this.teks, {this.tebal = false});

  /// Teksnya.
  final String teks;

  /// Ditulis tebal.
  final bool tebal;
}

/// Satu blok jawaban.
sealed class BlokJawaban {
  const BlokJawaban();
}

/// Paragraf.
final class BlokParagraf extends BlokJawaban {
  /// Membuat paragraf.
  const BlokParagraf(this.isi);

  /// Potongan teksnya.
  final List<PotonganJawaban> isi;
}

/// Daftar berbutir.
final class BlokDaftar extends BlokJawaban {
  /// Membuat daftar.
  const BlokDaftar(this.butir);

  /// Butir, masing-masing potongan teks.
  final List<List<PotonganJawaban>> butir;
}

/// Mengurai [teks]. Bila [masihBerjalan], penanda yang belum lengkap di ujung
/// tidak tampil sebagai bintang.
List<BlokJawaban> uraiJawaban(String teks, {bool masihBerjalan = false}) {
  // CH10: pengurai sendiri, tanpa paket markdown.
  var sumber = teks.replaceAll('\r\n', '\n').trimRight();
  // Menunggu bintang kedua: "*" tunggal di ujung disembunyikan dulu.
  if (masihBerjalan) {
    final bintang =
        sumber.length - sumber.replaceFirst(RegExp(r'\*+$'), '').length;
    if (bintang.isOdd) sumber = sumber.substring(0, sumber.length - 1);
  }
  // Mentah dulu: (daftar?, butir atau baris paragraf).
  final mentah = <(bool, List<String>)>[];
  var putus = true;
  final baris = sumber.split('\n');
  for (var i = 0; i < baris.length; i++) {
    final b = baris[i];
    if (b.trim().isEmpty) {
      putus = true;
      continue;
    }
    // Tanda "-" yang baru datang, butirnya belum ada.
    if (masihBerjalan && i == baris.length - 1 && b.trim() == '-') continue;
    final daftar = b.trimLeft().startsWith('- ');
    final isi = daftar ? b.trimLeft().substring(2) : b;
    if (putus || mentah.last.$1 != daftar) mentah.add((daftar, []));
    mentah.last.$2.add(isi);
    putus = false;
  }

  final hasil = <BlokJawaban>[];
  for (var i = 0; i < mentah.length; i++) {
    final (daftar, isi) = mentah[i];
    final ujung = masihBerjalan && i == mentah.length - 1;
    if (daftar) {
      hasil.add(
        BlokDaftar([
          for (var k = 0; k < isi.length; k++)
            _tebal(isi[k], belumLengkap: ujung && k == isi.length - 1),
        ]),
      );
    } else {
      final potongan = _tebal(isi.join('\n'), belumLengkap: ujung);
      if (potongan.isNotEmpty) hasil.add(BlokParagraf(potongan));
    }
  }
  return hasil;
}

/// Memecah di `**`. Penanda tanpa pasangan: bila [belumLengkap], sisanya
/// dianggap tebal; bila tidak, tampil apa adanya.
List<PotonganJawaban> _tebal(String teks, {required bool belumLengkap}) {
  final bagian = teks.split('**');
  if (bagian.length.isEven && !belumLengkap) {
    final sisa = bagian.removeLast();
    bagian.last = '${bagian.last}**$sisa';
  }
  return [
    for (var i = 0; i < bagian.length; i++)
      if (bagian[i].isNotEmpty) PotonganJawaban(bagian[i], tebal: i.isOdd),
  ];
}
