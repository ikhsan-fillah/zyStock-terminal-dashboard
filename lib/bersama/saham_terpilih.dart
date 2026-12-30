import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/idx/kode_saham.dart';

/// Saham yang sedang dipilih. Awalnya IHSG ([kodeIhsgYahoo], tampil "IHSG").
/// Semua panel di Utama mengikuti saham terpilih (PUTUSAN).
class SahamTerpilihNotifier extends Notifier<String> {
  @override
  String build() => kodeIhsgYahoo;

  String? _terakhir;

  /// DD41. Saham (bukan indeks) terakhir yang dipilih selama app berjalan;
  /// null bila belum ada.
  String? get sahamTerakhir => _terakhir;

  /// Mengganti saham terpilih. [kode] diasumsikan sudah divalidasi.
  void pilih(String kode) {
    if (!isIndeks(state)) _terakhir = state;
    if (!isIndeks(kode)) _terakhir = kode;
    state = kode;
  }
}

/// Kode saham terpilih.
final sahamTerpilihProvider =
    NotifierProvider<SahamTerpilihNotifier, String>(SahamTerpilihNotifier.new);
