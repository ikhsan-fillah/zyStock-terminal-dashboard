// Pembaca ukuran kotak panel dari kanvas. Angka tes letak dibaca dari sini,
// bukan diketik ulang.
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

/// Folder ukuran paket desain desktop.
const String folderUkuran = 'docs/2026-12-28/desain-desktop/ukuran';

/// Satu panel di artboard, pada lebar 1440 px dan zoom 100%.
typedef KotakPanel = ({String panel, Rect kotak, double? tinggiJudul});

/// Panel artboard [artboard] (mis. `05-ihsg`) dari kotak-uji.json.
List<KotakPanel> bacaKotak(String artboard) {
  final semua = jsonDecode(
    File('$folderUkuran/kotak-uji.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final daftar = semua[artboard] as List<dynamic>?;
  if (daftar == null) {
    throw ArgumentError.value(artboard, 'artboard', 'tidak ada di kotak-uji');
  }
  double angka(Object? v) => (v! as num).toDouble();
  return [
    for (final p in daftar.cast<Map<String, dynamic>>())
      (
        panel: p['panel'] as String,
        kotak: Rect.fromLTWH(
          angka(p['x']),
          angka(p['y']),
          angka(p['lebar']),
          angka(p['tinggi']),
        ),
        tinggiJudul: (p['tinggiJudul'] as num?)?.toDouble(),
      ),
  ];
}
