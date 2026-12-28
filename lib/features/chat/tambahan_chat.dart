/// Data tambahan chat umum (CH8c): saham yang disebut di pertanyaan, ringkasan
/// watchlist, dan fundamental. Semua hanya membaca (aturan b). Claude tetap
/// tanpa tool; app yang memilih datanya.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/chat/konstanta_chat.dart';
import '../../core/chat/konteks_umum.dart';
import '../../core/chat/penyusun_data_chat.dart';
import '../../core/chat/penyusun_tambahan_chat.dart';
import '../../core/chat/teks_tampilan_chat.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/pemindai.dart';
import '../../data/models/watchlist_item.dart';
import '../../data/repositories/providers.dart';
import '../fundamental/data_fundamental.dart';
import '../utama/data_utama.dart';
import 'konteks_chat.dart';

/// Satu potong data tambahan.
class TambahanChat {
  /// Membuat potongan.
  const TambahanChat(this.nama, this.teks, {this.angka = const {}});

  /// Nama pendek untuk ditampilkan, mis. "MMIX".
  final String nama;

  /// Teks yang dikirim.
  final String teks;

  /// CH9: nilai berlabel (S1, MA20, `tutup`) untuk cek angka.
  final Map<String, List<double>> angka;
}

/// Penyusun data tambahan; tes menimpanya.
final penyusunTambahanChatProvider =
    Provider<
      Future<List<TambahanChat>> Function(String tanya, String kodeChat)
    >(
      (ref) =>
          (tanya, kodeChat) => susunTambahanChat(ref, tanya, kodeChat),
    );

Map<String, List<double>> _angka(DataChatTersusun d) => {
  if (d.tutup case final t?) 'tutup': [t],
  for (final e in d.angkaLevel.entries) e.key: [e.value],
  ...d.kolom,
};

Future<T?> _coba<T>(Future<T> Function() baca) async {
  try {
    return await baca();
  } on Object {
    return null;
  }
}

/// Menyusun data tambahan untuk [tanya] di chat saham [kodeChat].
Future<List<TambahanChat>> susunTambahanChat(
  Ref ref,
  String tanya,
  String kodeChat,
) async {
  final daftar = await _coba(() => ref.read(watchlistProvider.future));
  final watchlist = <String>[
    for (final w in daftar ?? const <WatchlistItem>[])
      if (w.aktif) w.ticker,
  ];
  final harian = await _coba(
    () => ref.read(harianSahamRepositoryProvider).semua(),
  );
  final disebut = kodeDisebut(
    tanya,
    dikenal: {
      ...watchlist,
      for (final b in harian ?? const <BarisPemindai>[]) b.kode,
    },
    watchlist: watchlist.toSet(),
    kecuali: kodeChat,
  );
  final hasil = <TambahanChat>[];

  for (final kode in disebut) {
    final nama = labelKodeChat(kode);
    final k = await _coba(() => ref.read(penyusunKonteksChatProvider)(kode));
    final d = k?.data;
    hasil.add(
      d == null
          ? TambahanChat(nama, 'Data $nama gagal dibaca: -.')
          : TambahanChat(
              nama,
              [d.awal, ?d.level, d.akhir].join('\n\n'),
              angka: _angka(d),
            ),
    );
  }

  if (tanyaPasar(tanya)) {
    // USULAN. Ringkasan memakai Watchlist (saham berbintang). Kolom `pilihan`
    // belum ada (WL2): semua saham aktif. Pengenalan kode di pertanyaan tetap
    // memakai semua saham.
    final aktif = [
      for (final w in daftar ?? const <WatchlistItem>[])
        if (w.aktif) w,
    ];
    final adaKolom = aktif.any((w) => w.pilihan != null);
    final ringkas = [
      for (final w in aktif)
        if (!adaKolom || w.pilihan == true) w.ticker,
    ];
    hasil.add(
      TambahanChat(
        'Watchlist',
        daftar == null
            ? 'Ringkasan watchlist gagal dibaca: -.'
            : susunRingkasanWatchlist(
                ringkas,
                harian ?? const <BarisPemindai>[],
              ),
      ),
    );
  }

  if (tanyaFundamental(tanya) && ref.read(fundamentalAktifProvider)) {
    final saham = [
      for (final kode in [kodeChat, ...disebut])
        if (!isIndeks(kode) && kode != kodeChatUmum) kode,
    ].take(maksSahamDisebut);
    for (final kode in saham) {
      final data = await _coba(
        () => ref.read(fundamentalRepositoryProvider).baca(kode),
      );
      final bar = await _coba(
        () => ref.read(hargaRepositoryProvider).bar(kode, jumlah: 1),
      );
      hasil.add(
        TambahanChat(
          'Fundamental $kode',
          data == null
              ? 'Fundamental $kode gagal dibaca: -.'
              : susunFundamentalChat(
                  kode,
                  data,
                  tutup: (bar ?? const []).lastOrNull?.close,
                ),
        ),
      );
    }
  }
  return hasil;
}
