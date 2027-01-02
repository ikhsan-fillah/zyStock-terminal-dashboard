/// Ukuran dan letak tombol serta kotak chat (CH17). Dart murni: angkanya
/// dihitung di sini supaya bisa dites tanpa widget.
///
/// Semua ukuran dalam piksel logis lapisan chat (sudah termasuk zoom). `bawah`
/// diukur dari tepi bawah lapisan; `alas` adalah tinggi bar status.
library;

import 'dart:math' as math;

/// Diameter tombol bulat (CH17).
const double ukuranTombolChat = 56;

/// Jarak dari tepi layar dan dari bar status (CH17).
const double jarakTepiChat = 16;

/// Gerak di bawah ini dianggap klik, bukan geser (CH17).
const double ambangGeserChat = 5;

/// Ukuran kotak biasa dan yang diperbesar.
const double lebarKotakChat = 380;
const double tinggiKotakChat = 560;
const double lebarKotakChatBesar = 640;
const double tinggiKotakChatBesar = 720;

/// Lama animasi tombol menjadi kotak (CH17).
const Duration durasiAnimasiChat = Duration(milliseconds: 280);

/// Posisi dan ukuran terakhir; disimpan di komputer ini.
class LetakChat {
  /// Membuat letak. Bawaan: kanan bawah, ukuran biasa.
  const LetakChat({this.kiri = false, this.naik = 0, this.besar = false});

  /// Menempel di sisi kiri.
  final bool kiri;

  /// Tambahan tinggi di atas posisi paling bawah.
  final double naik;

  /// Kotak diperbesar.
  final bool besar;

  /// Salinan dengan nilai baru.
  LetakChat dengan({bool? kiri, double? naik, bool? besar}) => LetakChat(
    kiri: kiri ?? this.kiri,
    naik: naik ?? this.naik,
    besar: besar ?? this.besar,
  );

  @override
  bool operator ==(Object other) =>
      other is LetakChat &&
      other.kiri == kiri &&
      other.naik == naik &&
      other.besar == besar;

  @override
  int get hashCode => Object.hash(kiri, naik, besar);
}

/// Persegi tombol atau kotak di dalam lapisan.
class KotakChat {
  /// Membuat persegi.
  const KotakChat({
    required this.kiri,
    required this.bawah,
    required this.lebar,
    required this.tinggi,
  });

  final double kiri;
  final double bawah;
  final double lebar;
  final double tinggi;
}

double _jepit(double x, double bawah, double atas) =>
    math.max(bawah, math.min(x, atas));

/// Persegi tombol bulat (tertutup).
KotakChat kotakTombolChat({
  required double lebarLayar,
  required double tinggiLayar,
  required double alas,
  required LetakChat letak,
}) {
  final dasar = alas + jarakTepiChat;
  return KotakChat(
    kiri: letak.kiri
        ? jarakTepiChat
        : math.max(0, lebarLayar - jarakTepiChat - ukuranTombolChat),
    bawah: _jepit(
      dasar + letak.naik,
      dasar,
      tinggiLayar - jarakTepiChat - ukuranTombolChat,
    ),
    lebar: ukuranTombolChat,
    tinggi: ukuranTombolChat,
  );
}

/// Persegi kotak chat (terbuka). CH17: dikecilkan dan diturunkan seperlunya
/// supaya tidak keluar layar.
KotakChat kotakIsiChat({
  required double lebarLayar,
  required double tinggiLayar,
  required double alas,
  required LetakChat letak,
}) {
  final dasar = alas + jarakTepiChat;
  final lebar = _jepit(
    letak.besar ? lebarKotakChatBesar : lebarKotakChat,
    0,
    lebarLayar - 2 * jarakTepiChat,
  );
  final tinggi = _jepit(
    letak.besar ? tinggiKotakChatBesar : tinggiKotakChat,
    0,
    tinggiLayar - dasar - jarakTepiChat,
  );
  final tombol = kotakTombolChat(
    lebarLayar: lebarLayar,
    tinggiLayar: tinggiLayar,
    alas: alas,
    letak: letak,
  );
  return KotakChat(
    kiri: letak.kiri
        ? jarakTepiChat
        : math.max(0, lebarLayar - jarakTepiChat - lebar),
    bawah: _jepit(tombol.bawah, dasar, tinggiLayar - jarakTepiChat - tinggi),
    lebar: lebar,
    tinggi: tinggi,
  );
}

/// CH17: letak sesudah tombol dilepas di [kiri], [bawah].
LetakChat letakDilepas({
  required double kiri,
  required double bawah,
  required double lebarLayar,
  required double tinggiLayar,
  required double alas,
  required LetakChat sebelumnya,
}) {
  final dasar = alas + jarakTepiChat;
  return sebelumnya.dengan(
    kiri: kiri + ukuranTombolChat / 2 < lebarLayar / 2,
    naik: _jepit(
      bawah - dasar,
      0,
      tinggiLayar - jarakTepiChat - ukuranTombolChat - dasar,
    ),
  );
}
