/// Gulir ke atas saat tab yang sedang aktif diketuk lagi (UX1b).
///
/// Tiap tab punya `ScrollController` sendiri, disimpan per indeks tab di
/// dock supaya dock (di luar halaman tab) bisa menggulir halaman itu.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Indeks tab, sama dengan urutan `tabSeluler` di dock.
const int tabIhsg = 0;

/// Indeks tab Detail.
const int tabDetail = 1;

/// Indeks tab Analisa.
const int tabAnalisa = 2;

/// Lama gulir ke atas bila animasi dihidupkan.
const Duration lamaGulirKeAtas = Duration(milliseconds: 300);

/// Pengendali gulir satu tab, dipakai oleh `HalamanTab` tab itu.
final pengendaliGulirTabProvider = Provider.family<ScrollController, int>((
  ref,
  tab,
) {
  final pengendali = ScrollController();
  ref.onDispose(pengendali.dispose);
  return pengendali;
});

/// Menggulir [pengendali] ke posisi 0. Tanpa [animasi] (pengaturan kurangi
/// animasi) langsung melompat. Tidak melakukan apa pun bila belum terpasang
/// atau sudah di atas.
Future<void> gulirKeAtas(
  ScrollController pengendali, {
  required bool animasi,
}) async {
  for (final posisi in pengendali.positions.toList()) {
    if (posisi.pixels <= posisi.minScrollExtent) continue;
    if (animasi) {
      await posisi.animateTo(
        posisi.minScrollExtent,
        duration: lamaGulirKeAtas,
        curve: Curves.easeOutCubic,
      );
    } else {
      posisi.jumpTo(posisi.minScrollExtent);
    }
  }
}
