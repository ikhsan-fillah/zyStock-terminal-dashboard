/// Keadaan panel Arti label (DD44): tertutup, atau terbuka pada satu tab dan
/// (bila dibuka dari sel bar saham) satu entri.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/saham/arti_label.dart';

/// Panel yang sedang terbuka. [nomor] membedakan permintaan berulang supaya
/// panel menggulir lagi ke entrinya.
typedef ArtiLabelTerbuka = ({TabArti tab, String? entri, int nomor});

/// Membuka, menutup, dan memindah tab panel.
class ArtiLabelNotifier extends Notifier<ArtiLabelTerbuka?> {
  int _nomor = 0;

  @override
  ArtiLabelTerbuka? build() => null;

  /// Tombol "Arti label" di baris tab: buka, atau tutup bila sudah terbuka.
  void alihTombol() => state = state == null
      ? (tab: TabArti.label, entri: null, nomor: ++_nomor)
      : null;

  /// DD35. Sel bar saham: buka pada entri [id]; menekan sel yang sama lagi
  /// menutup.
  void alihEntri(String id) {
    final cari = cariEntriArti(id);
    if (cari == null) return;
    state = state?.entri == id
        ? null
        : (tab: cari.$1, entri: id, nomor: ++_nomor);
  }

  /// Pindah tab di dalam panel.
  void pilihTab(TabArti tab) =>
      state = (tab: tab, entri: null, nomor: ++_nomor);

  /// × atau Esc.
  void tutup() => state = null;
}

/// Panel Arti label; null = tertutup.
final artiLabelProvider =
    NotifierProvider<ArtiLabelNotifier, ArtiLabelTerbuka?>(
      ArtiLabelNotifier.new,
    );
