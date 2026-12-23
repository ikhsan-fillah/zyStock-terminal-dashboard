/// Keadaan tampilan chat: terbuka atau tidak, letak tombol, draf, dan data
/// yang dibaca hanya untuk ditampilkan.
///
/// Semuanya hidup di provider, jadi menutup kotak tidak menghilangkannya.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chat/letak_chat.dart';
import '../../../data/chat/providers_chat.dart';
import '../chat_notifier.dart';
import '../konteks_chat.dart';

/// Letak saat app dibuka. Bawaan kanan bawah; `main` memasang yang tersimpan.
final letakChatAwalProvider = Provider<LetakChat>((_) => const LetakChat());

/// Penyimpan letak. Bawaan tidak menyimpan; `main` memasang yang asli.
final simpanLetakChatProvider = Provider<void Function(LetakChat)>(
  (_) => (_) {},
);

/// CH17: posisi dan ukuran terakhir.
final letakChatProvider = NotifierProvider<LetakChatNotifier, LetakChat>(
  LetakChatNotifier.new,
);

/// Notifier letak.
class LetakChatNotifier extends Notifier<LetakChat> {
  @override
  LetakChat build() => ref.watch(letakChatAwalProvider);

  /// Memakai dan menyimpan [letak].
  void pasang(LetakChat letak) {
    if (letak == state) return;
    state = letak;
    ref.read(simpanLetakChatProvider)(letak);
  }

  /// Perbesar atau kecilkan kotak.
  void alihBesar() => pasang(state.dengan(besar: !state.besar));
}

/// Keadaan tampilan.
class TampilanChat {
  /// Membuat keadaan.
  const TampilanChat({
    this.terbuka = false,
    this.riwayat = false,
    this.jawabanBaru = false,
  });

  /// Kotak terbuka.
  final bool terbuka;

  /// Daftar riwayat menggantikan percakapan.
  final bool riwayat;

  /// Ada jawaban yang selesai selagi kotak tertutup.
  final bool jawabanBaru;

  /// Salinan dengan nilai baru.
  TampilanChat dengan({bool? terbuka, bool? riwayat, bool? jawabanBaru}) =>
      TampilanChat(
        terbuka: terbuka ?? this.terbuka,
        riwayat: riwayat ?? this.riwayat,
        jawabanBaru: jawabanBaru ?? this.jawabanBaru,
      );
}

/// Keadaan tampilan chat.
final tampilanChatProvider =
    NotifierProvider<TampilanChatNotifier, TampilanChat>(
      TampilanChatNotifier.new,
    );

/// Notifier tampilan.
class TampilanChatNotifier extends Notifier<TampilanChat> {
  // Draf per saham. Di luar state: tiap ketikan tidak membangun ulang layar.
  final Map<String, String> _draf = {};

  @override
  TampilanChat build() => const TampilanChat();

  /// Membuka kotak.
  void buka() => state = state.dengan(terbuka: true, jawabanBaru: false);

  /// CH17: menutup tidak menghentikan jawaban.
  void tutup() => state = state.dengan(terbuka: false, riwayat: false);

  /// Ganti antara percakapan dan riwayat.
  void alihRiwayat() => state = state.dengan(riwayat: !state.riwayat);

  /// Kembali ke percakapan.
  void lihatPercakapan() => state = state.dengan(riwayat: false);

  /// Jawaban selesai selagi tertutup.
  void tandaiSelesai() => state = state.dengan(jawabanBaru: true);

  /// Tulisan yang belum dikirim di saham [kode].
  String draf(String kode) => _draf[kode] ?? '';

  /// Menyimpan tulisan yang belum dikirim.
  void simpanDraf(String kode, String teks) => _draf[kode] = teks;
}

/// Data [kode] untuk baris di atas chat. Dibaca ulang tiap kotak dibuka dan
/// tiap ada jawaban baru.
final pratinjauKonteksChatProvider = FutureProvider.autoDispose
    .family<KonteksChat, String>(
      (ref, kode) => ref.watch(penyusunKonteksChatProvider)(kode),
      retry: (_, _) => null,
    );

/// CH15: ukuran riwayat saham [kode]; null ditulis "-".
final ukuranChatProvider = FutureProvider.autoDispose.family<int?, String>((
  ref,
  kode,
) async {
  // Daftar dibaca ulang berarti berkasnya berubah.
  await ref.watch(daftarChatProvider(kode).future);
  return ref.watch(riwayatChatProvider).ukuran(kode);
}, retry: (_, _) => null);
