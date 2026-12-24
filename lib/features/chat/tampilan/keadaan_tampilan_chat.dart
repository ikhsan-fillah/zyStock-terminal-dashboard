/// Keadaan tampilan chat: terbuka atau tidak, letak tombol, draf, dan data
/// yang dibaca hanya untuk ditampilkan.
///
/// Semuanya hidup di provider, jadi menutup kotak tidak menghilangkannya.
library;

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chat/gambar_chat.dart';
import '../../../core/chat/letak_chat.dart';
import '../../../core/chat/panel_chat.dart';
import '../../../core/chat/teks_tampilan_chat.dart';
import '../../../data/chat/olah_gambar_chat.dart';
import '../../../data/chat/providers_chat.dart';
import '../../../data/chat/sumber_gambar_chat.dart';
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
    this.kode = kodeChatUmum,
    this.terbuka = false,
    this.riwayat = false,
    this.jawabanBaru = false,
    this.gambar = const {},
    this.galatGambar = const {},
    this.panel = const {},
  });

  /// CH8: subjek chat yang tampil: [kodeChatUmum] atau kode saham.
  final String kode;

  /// Lampiran yang belum dikirim, per saham (CH12).
  final Map<String, LampiranKirim> gambar;

  /// Sebab gambar terakhir ditolak, per saham.
  final Map<String, String> galatGambar;

  /// Chip panel dari tombol "Tanya", per saham.
  final Map<String, PanelChat> panel;

  /// Kotak terbuka.
  final bool terbuka;

  /// Daftar riwayat menggantikan percakapan.
  final bool riwayat;

  /// Ada jawaban yang selesai selagi kotak tertutup.
  final bool jawabanBaru;

  /// Salinan dengan nilai baru.
  TampilanChat dengan({
    String? kode,
    bool? terbuka,
    bool? riwayat,
    bool? jawabanBaru,
    Map<String, LampiranKirim>? gambar,
    Map<String, String>? galatGambar,
    Map<String, PanelChat>? panel,
  }) => TampilanChat(
    kode: kode ?? this.kode,
    terbuka: terbuka ?? this.terbuka,
    riwayat: riwayat ?? this.riwayat,
    jawabanBaru: jawabanBaru ?? this.jawabanBaru,
    gambar: gambar ?? this.gambar,
    galatGambar: galatGambar ?? this.galatGambar,
    panel: panel ?? this.panel,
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

  /// Membuka kotak dari tombol mengambang: chat umum (CH8). Kecuali ada
  /// jawaban yang sedang ditulis atau belum dilihat; chat itu yang dibuka.
  void buka() {
    final menjawab = ref.read(chatProvider).kodeMenjawab;
    state = state.dengan(
      terbuka: true,
      jawabanBaru: false,
      kode: menjawab ?? (state.jawabanBaru ? state.kode : kodeChatUmum),
    );
  }

  /// Membahas [kode] di kotak yang sedang terbuka.
  void bahas(String kode) => state = state.dengan(kode: kode, riwayat: false);

  /// Tombol "Tanya" di kepala panel Chart: chat terakhir saham itu.
  void bukaSaham(String kode) => state = state.dengan(
    kode: kode,
    terbuka: true,
    riwayat: false,
    jawabanBaru: false,
  );

  /// CH17: menutup tidak menghentikan jawaban.
  void tutup() => state = state.dengan(terbuka: false, riwayat: false);

  /// Ganti antara percakapan dan riwayat.
  void alihRiwayat() => state = state.dengan(riwayat: !state.riwayat);

  /// Kembali ke percakapan.
  void lihatPercakapan() => state = state.dengan(riwayat: false);

  /// Jawaban chat [kode] selesai selagi tertutup.
  void tandaiSelesai(String kode) =>
      state = state.dengan(jawabanBaru: true, kode: kode);

  /// Tulisan yang belum dikirim di saham [kode].
  String draf(String kode) => _draf[kode] ?? '';

  /// Menyimpan tulisan yang belum dikirim.
  void simpanDraf(String kode, String teks) => _draf[kode] = teks;

  static Map<String, T> _isi<T>(Map<String, T> peta, String kode, T? nilai) {
    final hasil = {...peta};
    if (nilai == null) {
      hasil.remove(kode);
    } else {
      hasil[kode] = nilai;
    }
    return hasil;
  }

  /// Membuka kotak dari tombol "Tanya": chat baru dengan chip [panel].
  /// USULAN: memulai chat baru, supaya saran pertanyaan panel itu tampil.
  void bukaPanel(String kode, PanelChat panel) {
    ref.read(chatProvider.notifier).chatBaru(kode);
    state = state.dengan(
      kode: kode,
      terbuka: true,
      riwayat: false,
      jawabanBaru: false,
      panel: _isi(state.panel, kode, panel),
    );
  }

  /// Melepas chip panel.
  void lepasPanel(String kode) =>
      state = state.dengan(panel: _isi(state.panel, kode, null));

  /// Melepas lampiran.
  void lepasGambar(String kode) => state = state.dengan(
    gambar: _isi(state.gambar, kode, null),
    galatGambar: _isi(state.galatGambar, kode, null),
  );

  /// CH12: "Sertakan data".
  void alihSertakanData(String kode) {
    final g = state.gambar[kode];
    if (g == null) return;
    state = state.dengan(
      gambar: _isi(
        state.gambar,
        kode,
        LampiranKirim(png: g.png, sertakanData: !g.sertakanData),
      ),
    );
  }

  /// Melepas lampiran dan chip sesudah dipakai mengirim.
  void terpakai(String kode) => state = state.dengan(
    gambar: _isi(state.gambar, kode, null),
    galatGambar: _isi(state.galatGambar, kode, null),
    panel: _isi(state.panel, kode, null),
  );

  void _galat(String kode, String pesan) =>
      state = state.dengan(galatGambar: _isi(state.galatGambar, kode, pesan));

  Future<void> _lampirkan(String kode, Uint8List byte) async {
    final hasil = await ref.read(pengolahGambarChatProvider)(byte);
    if (!ref.mounted) return;
    switch (hasil) {
      case GambarSiap(:final png):
        state = state.dengan(
          gambar: _isi(state.gambar, kode, LampiranKirim(png: png)),
          galatGambar: _isi(state.galatGambar, kode, null),
        );
      case GambarDitolak(:final pesan):
        _galat(kode, pesan);
    }
  }

  Future<void> _dariBerkas(String kode, String path) async {
    final Uint8List byte;
    try {
      byte = await ref.read(sumberGambarChatProvider).baca(path);
    } on Object {
      if (ref.mounted) _galat(kode, pesanBukanGambar);
      return;
    }
    if (!ref.mounted) return;
    if (!berkasGambarDidukung(byte)) return _galat(kode, pesanBukanGambar);
    await _lampirkan(kode, byte);
  }

  /// CH12: gambar di papan klip. Salah berarti tidak ada gambar, jadi teksnya
  /// ditempel seperti biasa.
  Future<bool> tempelGambar(String kode) async {
    final sumber = ref.read(sumberGambarChatProvider);
    try {
      final byte = await sumber.gambarPapanKlip();
      if (byte != null) {
        await _lampirkan(kode, byte);
        return true;
      }
      final berkas = await sumber.berkasPapanKlip();
      if (berkas.isNotEmpty) {
        await _dariBerkas(kode, berkas.first);
        return true;
      }
    } on Object {
      // Papan klip tidak terbaca: biarkan tempel teks biasa.
    }
    return false;
  }

  /// CH12: tombol lampirkan.
  Future<void> pilihGambar(String kode) async {
    final String? path;
    try {
      path = await ref.read(sumberGambarChatProvider).pilihBerkas();
    } on Object {
      if (ref.mounted) _galat(kode, 'Dialog pilih berkas tidak bisa dibuka.');
      return;
    }
    if (path != null && ref.mounted) await _dariBerkas(kode, path);
  }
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
