/// Sakelar "Gerak penuh" dan "Getar" (GD8), serta satu-satunya pintu getar app
/// HP (GD5).
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/seluler/providers_seluler.dart';

/// Kejadian yang bergetar (GD5). Gagal tidak bergetar.
enum JenisGetar {
  /// Pilihan berganti, mulai susur.
  pilih,

  /// Halaman terbuka, lewat ambang geser, lembar ditutup, kirim permintaan.
  jadi,

  /// Permintaan ditangkap tab Analisa, menu busur terbuka.
  tangkap,

  /// Analisa selesai.
  sukses,
}

/// Sakelar "Gerak penuh", bawaan menyala.
class SakelarGerakPenuh extends Notifier<bool> {
  @override
  bool build() => ref.read(pengaturanSelulerProvider)?.gerakPenuh ?? true;

  /// Mengubah dan menyimpan sakelar.
  void atur(bool nilai) {
    state = nilai;
    ref
        .read(pengaturanSelulerProvider)
        ?.aturGerakPenuh(nilai)
        .catchError((Object _) {});
  }
}

/// Sakelar "Gerak penuh". Yang dipakai tampilan adalah [gerakPenuh].
final sakelarGerakPenuhProvider = NotifierProvider<SakelarGerakPenuh, bool>(
  SakelarGerakPenuh.new,
);

/// Sakelar "Getar", bawaan menyala.
class SakelarGetar extends Notifier<bool> {
  @override
  bool build() => ref.read(pengaturanSelulerProvider)?.getar ?? true;

  /// Mengubah dan menyimpan sakelar.
  void atur(bool nilai) {
    state = nilai;
    ref
        .read(pengaturanSelulerProvider)
        ?.aturGetar(nilai)
        .catchError((Object _) {});
  }
}

/// Sakelar "Getar".
final sakelarGetarProvider = NotifierProvider<SakelarGetar, bool>(
  SakelarGetar.new,
);

/// GD6: gerak penuh hanya bila sakelarnya menyala dan sistem tidak meminta
/// gerak dikurangi.
bool gerakPenuh(BuildContext context, WidgetRef ref) {
  final sakelar = ref.watch(sakelarGerakPenuhProvider);
  return !MediaQuery.disableAnimationsOf(context) && sakelar;
}

/// GD5: `ref.read(getarProvider)(JenisGetar.pilih)`. Dipanggil saat keadaan
/// berubah, tidak dari pendengar animasi per frame.
final getarProvider = Provider<void Function(JenisGetar)>(
  (ref) => (jenis) {
    if (!ref.read(sakelarGetarProvider)) return;
    unawaited(switch (jenis) {
      JenisGetar.pilih => HapticFeedback.selectionClick(),
      JenisGetar.jadi => HapticFeedback.lightImpact(),
      JenisGetar.tangkap => HapticFeedback.mediumImpact(),
      JenisGetar.sukses => HapticFeedback.successNotification(),
    });
  },
);
