/// Zoom tampilan seluruh app (percobaan, permintaan Ikhsan 27 Nov 2026):
/// semua isi diperbesar seimbang. Diatur lewat tombol di baris tab atau
/// Ctrl + / Ctrl − / Ctrl 0, dan tersimpan di komputer ini.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pilihan zoom. USULAN.
const List<double> pilihanZoom = [1, 1.15, 1.25, 1.35, 1.5];

/// Zoom saat pertama dipakai dan saat Ctrl 0. USULAN.
const double zoomBawaan = 1.25;

/// Ruang logis yang harus tersisa sesudah diperbesar: lebar area klien pada
/// jendela minimum (K9), dan tinggi 640. USULAN.
const Size ruangMinimumZoom = Size(1264, 640);

/// Zoom yang benar-benar dipakai: [pilihan], dibatasi supaya jendela
/// [jendela] masih menyisakan [ruangMinimumZoom]. Tidak pernah di bawah 1.
double zoomEfektif(double pilihan, Size jendela) => math.max(
  1,
  [
    pilihan,
    jendela.width / ruangMinimumZoom.width,
    jendela.height / ruangMinimumZoom.height,
  ].reduce(math.min),
);

/// Zoom saat app dibuka. Bawaan 1 (tes); `main` memasang nilai tersimpan.
final zoomAwalProvider = Provider<double>((_) => 1);

/// Penyimpan pilihan zoom. Bawaan tidak menyimpan; `main` memasang yang asli.
final simpanZoomProvider = Provider<void Function(double)>((_) => (_) {});

/// Pilihan zoom pengguna.
final zoomProvider = NotifierProvider<ZoomNotifier, double>(ZoomNotifier.new);

/// Menaikkan, menurunkan, dan mengembalikan zoom.
class ZoomNotifier extends Notifier<double> {
  @override
  double build() => ref.watch(zoomAwalProvider);

  /// Satu tingkat lebih besar.
  void perbesar() =>
      _pasang(pilihanZoom.firstWhere((z) => z > state, orElse: () => state));

  /// Satu tingkat lebih kecil.
  void perkecil() =>
      _pasang(pilihanZoom.lastWhere((z) => z < state, orElse: () => state));

  /// Kembali ke [zoomBawaan].
  void kembalikan() => _pasang(zoomBawaan);

  void _pasang(double z) {
    if (z == state) return;
    state = z;
    ref.read(simpanZoomProvider)(z);
  }
}

/// Zoom yang sedang dipakai, untuk ditampilkan di tombol.
class ZoomTerpakai extends InheritedWidget {
  /// Membuat penanda.
  const ZoomTerpakai({required this.faktor, required super.child, super.key});

  /// Faktor efektif.
  final double faktor;

  /// Faktor efektif di [context]; null di luar [ZyZoom].
  static double? cari(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ZoomTerpakai>()?.faktor;

  @override
  bool updateShouldNotify(ZoomTerpakai lama) => lama.faktor != faktor;
}

/// Membungkus seluruh app: isinya disusun pada ukuran jendela dibagi faktor,
/// lalu digambar sebesar jendela. Pintasan papan ketik ada di sini.
class ZyZoom extends ConsumerWidget {
  /// Membuat pembungkus zoom untuk [child].
  const ZyZoom({required this.child, super.key});

  /// Isi app.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pilihan = ref.watch(zoomProvider);
    final zoom = ref.read(zoomProvider.notifier);
    final media = MediaQuery.of(context);
    return CallbackShortcuts(
      bindings: {
        for (final tombol in const [
          LogicalKeyboardKey.equal,
          LogicalKeyboardKey.add,
          LogicalKeyboardKey.numpadAdd,
        ]) ...{
          SingleActivator(tombol, control: true): zoom.perbesar,
          SingleActivator(tombol, control: true, shift: true): zoom.perbesar,
        },
        const SingleActivator(LogicalKeyboardKey.minus, control: true):
            zoom.perkecil,
        const SingleActivator(LogicalKeyboardKey.numpadSubtract, control: true):
            zoom.perkecil,
        const SingleActivator(LogicalKeyboardKey.digit0, control: true):
            zoom.kembalikan,
        const SingleActivator(LogicalKeyboardKey.numpad0, control: true):
            zoom.kembalikan,
      },
      child: LayoutBuilder(
        builder: (context, batas) {
          final faktor = zoomEfektif(pilihan, batas.biggest);
          final ukuran = batas.biggest / faktor;
          // Susunan pohonnya sama pada faktor berapa pun, supaya mengganti
          // zoom tidak mereset halaman.
          return FittedBox(
            fit: BoxFit.fill,
            alignment: Alignment.topLeft,
            child: SizedBox.fromSize(
              size: ukuran,
              child: MediaQuery(
                data: media.copyWith(
                  size: ukuran,
                  devicePixelRatio: media.devicePixelRatio * faktor,
                  padding: media.padding / faktor,
                  viewPadding: media.viewPadding / faktor,
                  viewInsets: media.viewInsets / faktor,
                ),
                child: ZoomTerpakai(faktor: faktor, child: child),
              ),
            ),
          );
        },
      ),
    );
  }
}
