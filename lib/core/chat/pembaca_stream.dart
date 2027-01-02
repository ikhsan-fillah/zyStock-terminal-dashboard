/// Membaca keluaran `stream-json` claude menjadi kejadian (CH7). Murni Dart.
library;

import 'dart:convert';

import '../swing/analisa_b/baca_keluaran.dart'
    show cocokBatasLangganan, cocokBelumLogin;
import '../swing/analisa_b/penyebab_gagal.dart';

/// Kejadian selama satu jawaban.
sealed class KejadianChat {
  const KejadianChat();
}

/// Proses claude sudah siap.
final class ChatMulai extends KejadianChat {
  /// Membuat kejadian.
  const ChatMulai(this.idSesi);

  /// Nomor sesi menurut claude.
  final String? idSesi;
}

/// Potongan teks jawaban.
final class ChatPotongan extends KejadianChat {
  /// Membuat kejadian.
  const ChatPotongan(this.teks);

  /// Potongan (belum tentu satu kata utuh).
  final String teks;
}

/// Jawaban lengkap.
final class ChatSelesai extends KejadianChat {
  /// Membuat kejadian.
  const ChatSelesai(this.teks, {this.idSesi});

  /// Teks akhir.
  final String teks;

  /// Nomor sesi menurut claude.
  final String? idSesi;
}

/// Jawaban gagal.
final class ChatGagal extends KejadianChat {
  /// Membuat kejadian.
  const ChatGagal({
    required this.rincian,
    this.penyebab,
    this.sesiTidakAda = false,
  });

  /// Penyebab yang dikenali; null bila tidak.
  final PenyebabGagal? penyebab;

  /// Rincian teknis untuk log. Tidak memuat isi pesan atau jawaban (CH16).
  final String rincian;

  /// CH6: sesi yang di-`--resume` tidak ada.
  final bool sesiTidakAda;
}

// CH6: dua tanda "sesi tidak ada" (laporan D0).
const String _alasanSesiTidakAda = 'resume_target_not_found';
const String _teksSesiTidakAda = 'No conversation found with session ID';

/// Byte stdout menjadi baris. Huruf UTF-8 yang terpotong antar paket tetap
/// utuh; byte rusak diganti, tidak melempar (CH7).
Stream<String> barisDariByte(Stream<List<int>> byte) =>
    const Utf8Decoder(allowMalformed: true)
        .bind(byte)
        .transform(const LineSplitter());

/// Pembaca satu jalannya claude: panggil [baca] per baris stdout, lalu
/// [akhiri] sekali setelah proses keluar.
class PembacaStreamChat {
  Map<String, dynamic>? _hasil;
  String? _idSesi;
  final StringBuffer _teks = StringBuffer();

  /// Teks yang sudah datang (dipakai bila dihentikan, CH5).
  String get teksSejauhIni => _teks.toString();

  /// Satu baris. Null bila tidak ada yang perlu ditampilkan. Baris rusak atau
  /// tidak dikenal dilewati (CH7).
  KejadianChat? baca(String baris) {
    final Object? json;
    try {
      json = jsonDecode(baris);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, dynamic>) return null;
    final id = json['session_id'];
    if (id is String) _idSesi = id;
    switch (json['type']) {
      case 'result':
        _hasil = json;
      case 'system' when json['subtype'] == 'init':
        return ChatMulai(_idSesi);
      case 'stream_event':
        // CH7: teks hanya dari content_block_delta berjenis text_delta.
        if (json['event'] case {
          'type': 'content_block_delta',
          'delta': {'type': 'text_delta', 'text': final String teks},
        }) {
          _teks.write(teks);
          return ChatPotongan(teks);
        }
    }
    return null;
  }

  /// Hasil akhir. Berhasil hanya bila [kodeKeluar] 0, ada baris `result`, dan
  /// `is_error` bukan true (CH7).
  KejadianChat akhiri({required int? kodeKeluar, String stderr = ''}) {
    final hasil = _hasil;
    final galat = hasil?['is_error'] == true;
    if (kodeKeluar == 0 && hasil != null && !galat) {
      final teks = hasil['result'];
      return ChatSelesai(
        teks is String ? teks : teksSejauhIni,
        idSesi: _idSesi,
      );
    }
    // Pesan galat saja; teks jawaban yang berhasil tidak ikut dicocokkan.
    final pesan = [
      stderr,
      if (galat) ...[
        if (hasil?['result'] case final String r) r,
        if (hasil?['errors'] case final List<dynamic> e) e.join(' '),
      ],
    ].join(' ');
    final sesiTidakAda =
        hasil?['startup_failure_reason'] == _alasanSesiTidakAda ||
        pesan.contains(_teksSesiTidakAda);
    return ChatGagal(
      sesiTidakAda: sesiTidakAda,
      penyebab: sesiTidakAda
          ? null
          : cocokBelumLogin(pesan)
          ? PenyebabGagal.login
          : cocokBatasLangganan(pesan)
          ? PenyebabGagal.langganan
          : null,
      rincian:
          'kode keluar ${kodeKeluar ?? '-'}, '
          '${hasil == null ? 'tanpa baris result' : 'result ${hasil['subtype']}'}',
    );
  }
}
