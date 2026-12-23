/// Jawaban contoh bertahap untuk mode sample: tidak menjalankan apa pun dan
/// tidak mengarang angka saham.
library;

import 'dart:async';

import '../../core/chat/pembaca_stream.dart';
import '../../core/chat/penjalan_chat.dart';

const List<String> _potongan = [
  'Ini **jawaban contoh**. ',
  'Di mode contoh, Claude ',
  'tidak dijalankan ',
  'dan data saham tidak dikirim.\n\n',
  '- Potongan teks datang ',
  'bertahap seperti aslinya.\n',
  '- Tombol berhenti ',
  'tetap bekerja.',
];

/// Penjalan tiruan.
class PenjalanChatContoh implements PenjalanChat {
  /// [jeda] antarpotongan.
  PenjalanChatContoh({this.jeda = const Duration(milliseconds: 120)});

  /// Jeda antarpotongan.
  final Duration jeda;

  // CH4: satu jawaban dalam satu waktu.
  TokenBatalClaude? _aktif;

  @override
  Stream<KejadianChat> jalankan(
    PermintaanChat permintaan, {
    TokenBatalClaude? batal,
  }) async* {
    if (_aktif != null) {
      yield const ChatGagal(rincian: 'Jawaban lain masih berjalan.');
      return;
    }
    final dalam = _aktif = TokenBatalClaude();
    bool dibatalkan() => dalam.dibatalkan || (batal?.dibatalkan ?? false);
    try {
      yield ChatMulai(permintaan.idSesi);
      for (final p in _potongan) {
        await Future<void>.delayed(jeda);
        if (dibatalkan()) return;
        yield ChatPotongan(p);
      }
      if (dibatalkan()) return;
      yield ChatSelesai(_potongan.join(), idSesi: permintaan.idSesi);
    } finally {
      if (identical(_aktif, dalam)) _aktif = null;
    }
  }

  @override
  Future<void> hentikanSemua() async {
    _aktif?.batal();
    _aktif = null;
  }
}
