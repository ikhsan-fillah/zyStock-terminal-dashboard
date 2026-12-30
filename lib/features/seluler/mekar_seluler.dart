/// Sesi kartu yang mekar jadi halaman Detail (KM1, KM4, KM7). Geraknya
/// dikerjakan `WadahTab`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kunci bayangan kartu asal selama mekar.
const Key kunciBayanganKartu = Key('bayangan-kartu');

/// Satu Detail yang dibuka lewat kartu.
class SesiMekar {
  /// Membuat sesi.
  SesiMekar({required this.asal, required this.bayangan, required this.sumber});

  /// Kotak kartu asal saat diketuk, koordinat layar.
  final Rect asal;

  /// Isi kartu asal, digambar lagi sebagai bayangan.
  final Widget bayangan;

  /// Kartu asal.
  final SumberMekarState sumber;

  /// `WadahTab` sudah memulai geraknya.
  bool dimulai = false;
}

/// Sesi yang berjalan, atau null bila Detail tidak dibuka lewat kartu.
final mekarProvider = NotifierProvider<MekarNotifier, SesiMekar?>(
  MekarNotifier.new,
);

/// Pengatur sesi mekar.
class MekarNotifier extends Notifier<SesiMekar?> {
  /// Kartu yang terakhir disentuh.
  SumberMekarState? disentuh;

  /// Dipasang `WadahTab`: menjalankan mundur.
  VoidCallback? penjalanMundur;

  @override
  SesiMekar? build() => null;

  /// Menyiapkan sesi untuk [kode] sebelum pindah ke Detail. False = sedang ada
  /// sesi, ketukan ini diabaikan (KM7). Tanpa kartu sumber, pindah biasa.
  bool siapkan(String kode) {
    if (state != null) return false;
    final s = disentuh;
    if (s == null || !s.mounted || s.widget.kode != kode) return true;
    final asal = s.kotak();
    if (asal == null) return true;
    final sesi = SesiMekar(asal: asal, bayangan: s.widget.child, sumber: s);
    state = sesi;
    // Tidak dipakai wadah (mis. sudah di Detail): dibuang supaya perpindahan
    // tab berikutnya tidak ikut mekar.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.mounted && state == sesi && !sesi.dimulai) state = null;
    });
    return true;
  }

  /// Mundur ke kartu asal.
  void mundur() => penjalanMundur?.call();

  /// Menutup sesi; kartu asal tampil lagi.
  void akhiri() => state = null;
}

/// Kartu, baris, atau kotak yang bisa mekar jadi halaman.
class SumberMekar extends ConsumerStatefulWidget {
  /// Membuat sumber.
  const SumberMekar({required this.kode, required this.child, super.key});

  /// Kode saham kartu ini.
  final String kode;

  /// Isinya.
  final Widget child;

  @override
  ConsumerState<SumberMekar> createState() => SumberMekarState();
}

/// Keadaan [SumberMekar]; dipakai sesi untuk mengukur kotaknya.
class SumberMekarState extends ConsumerState<SumberMekar> {
  late final MekarNotifier _mekar;

  @override
  void initState() {
    super.initState();
    _mekar = ref.read(mekarProvider.notifier);
  }

  /// Kotak kartu di layar, atau null bila belum ditata.
  Rect? kotak() {
    final r = context.findRenderObject();
    if (r is! RenderBox || !r.attached || !r.hasSize) return null;
    return r.localToGlobal(Offset.zero) & r.size;
  }

  @override
  void dispose() {
    if (_mekar.disentuh == this) _mekar.disentuh = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mekar = ref.watch(
      mekarProvider.select((s) => identical(s?.sumber, this)),
    );
    return Listener(
      onPointerDown: (_) => _mekar.disentuh = this,
      // KM4: tempatnya tetap, hanya tidak digambar.
      child: Visibility(
        visible: !mekar,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: widget.child,
      ),
    );
  }
}
