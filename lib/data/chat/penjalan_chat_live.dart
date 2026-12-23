/// Penjalan chat nyata: menjalankan `claude.exe` lokal milik pengguna.
///
/// App tidak memanggil API Anthropic; ia hanya menjalankan program yang sudah
/// login memakai langganan pengguna (CLAUDE.md aturan c, pengecualian chat
/// 23 Des 2026). Isi pesan, jawaban, dan gambar tidak pernah dicatat (CH16).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../core/chat/konstanta_chat.dart';
import '../../core/chat/pembaca_stream.dart';
import '../../core/chat/penjalan_chat.dart';
import '../../core/swing/analisa_b/lingkungan_claude.dart';
import '../../core/swing/analisa_b/penyebab_gagal.dart';
import '../analisa_b/cari_claude.dart';
import '../analisa_b/proses_claude.dart';

/// Banyak karakter stderr yang ditahan untuk mengenali penyebab gagal.
const int _ekorStderr = 4000;

enum _Cara { keluar, waktuHabis, dibatalkan }

/// Menjalankan `claude` sebagai proses anak, satu per satu.
class PenjalanChatLive implements PenjalanChat {
  /// Membuat penjalan. Parameternya sama artinya dengan penjalan analisa B.
  PenjalanChatLive({
    Future<String?> Function()? pathPengaturan,
    Map<String, String>? lingkunganInduk,
    Directory? akarData,
    Future<String?> Function()? cariClaude,
    PembunuhProses? pembunuh,
  }) : _induk = lingkunganInduk ?? Platform.environment,
       _pembunuh = pembunuh ?? bunuhPohonProses {
    final induk = _induk;
    _akar = akarData ?? akarDataClaude(induk);
    _cari =
        cariClaude ??
        () async => cariClaudeExe(
          pathPengaturan: await pathPengaturan?.call(),
          env: induk,
        );
  }

  final Map<String, String> _induk;
  final PembunuhProses _pembunuh;
  late final Directory _akar;
  late final Future<String?> Function() _cari;

  // CH4: kunci satu jawaban; dijaga di sini dan di notifier.
  TokenBatalClaude? _aktif;
  Future<void> _selesai = Future<void>.value();

  /// CH3: folder kerja tetap. Sesi claude terikat padanya, jadi tidak pernah
  /// dikosongkan.
  Directory get folderKerja =>
      Directory(gabungJalur(_akar.path, folderKerjaChat));

  @override
  Stream<KejadianChat> jalankan(
    PermintaanChat permintaan, {
    TokenBatalClaude? batal,
  }) {
    final keluar = StreamController<KejadianChat>();
    final dalam = TokenBatalClaude();
    Future<void>? jalan;
    keluar.onListen = () {
      if (_aktif != null) {
        keluar.add(const ChatGagal(rincian: 'Jawaban lain masih berjalan.'));
        unawaited(keluar.close());
        return;
      }
      _aktif = dalam;
      jalan = _selesai = _jalan(permintaan, keluar, dalam, batal);
    };
    // Berhenti berlangganan = berhenti: tunggu prosesnya mati.
    keluar.onCancel = () {
      dalam.batal();
      return jalan;
    };
    return keluar.stream;
  }

  @override
  Future<void> hentikanSemua() async {
    _aktif?.batal();
    await _selesai.timeout(const Duration(seconds: 15), onTimeout: () {});
  }

  Future<void> _jalan(
    PermintaanChat p,
    StreamController<KejadianChat> keluar,
    TokenBatalClaude dalam,
    TokenBatalClaude? luar,
  ) async {
    bool dibatalkan() => dalam.dibatalkan || (luar?.dibatalkan ?? false);
    void kirim(KejadianChat k) {
      if (!dibatalkan() && !keluar.isClosed) keluar.add(k);
    }

    try {
      final path = await _cari();
      if (dibatalkan()) return;
      if (path == null) {
        kirim(
          const ChatGagal(
            penyebab: PenyebabGagal.tidakada,
            rincian: 'claude.exe tidak ditemukan.',
          ),
        );
        return;
      }
      await folderKerja.create(recursive: true);
      final sistem = File(gabungJalur(folderKerja.path, namaBerkasSistemChat));
      await sistem.writeAsString(p.teksSistem, encoding: utf8, flush: true);
      if (dibatalkan()) return;

      // CH1: argumen hanya dari konstanta. CH2: tanpa variabel kunci.
      final proses = await Process.start(
        path,
        p.argumen(sistem.path),
        workingDirectory: folderKerja.path,
        environment: saringLingkunganClaude(_induk),
        includeParentEnvironment: false,
        runInShell: false,
      );
      _kirimPesan(proses, p);

      // CH7: baris demi baris, diteruskan begitu datang.
      final pembaca = PembacaStreamChat();
      final Future<void> bacaKeluar = barisDariByte(proses.stdout)
          .forEach((baris) {
            final k = pembaca.baca(baris);
            if (k != null) kirim(k);
          })
          .then((_) {}, onError: (Object _) {});
      var galat = '';
      final Future<void> bacaGalat = const Utf8Decoder(allowMalformed: true)
          .bind(proses.stderr)
          .forEach((t) {
            galat += t;
            if (galat.length > _ekorStderr) {
              galat = galat.substring(galat.length - _ekorStderr);
            }
          })
          .then((_) {}, onError: (Object _) {});

      // Balapan: keluar sendiri, waktu habis (CH4), atau berhenti (CH5).
      final akhir = Completer<_Cara>();
      void selesaikan(_Cara c) {
        if (!akhir.isCompleted) akhir.complete(c);
      }

      int? kode;
      unawaited(
        proses.exitCode.then((k) {
          kode = k;
          selesaikan(_Cara.keluar);
        }),
      );
      final penjaga = Timer(p.batasWaktu, () => selesaikan(_Cara.waktuHabis));
      unawaited(dalam.saatBatal.then((_) => selesaikan(_Cara.dibatalkan)));
      unawaited(luar?.saatBatal.then((_) => selesaikan(_Cara.dibatalkan)));
      if (dibatalkan()) selesaikan(_Cara.dibatalkan);

      final cara = await akhir.future;
      penjaga.cancel();
      if (cara != _Cara.keluar) {
        await _pembunuh(proses);
        await proses.exitCode.timeout(
          const Duration(seconds: 5),
          onTimeout: () => -1,
        );
      }
      // Pipa bisa tertahan oleh proses cucu; jangan menunggu selamanya.
      await Future.wait([bacaKeluar, bacaGalat])
          .timeout(const Duration(seconds: 3), onTimeout: () => <void>[]);

      switch (cara) {
        case _Cara.keluar:
          kirim(pembaca.akhiri(kodeKeluar: kode, stderr: galat));
        case _Cara.waktuHabis:
          kirim(
            const ChatGagal(
              penyebab: PenyebabGagal.waktu,
              rincian: 'Batas waktu lewat.',
            ),
          );
        case _Cara.dibatalkan:
          break;
      }
    } on Object catch (e) {
      // Hanya jenis galatnya: pesan galat bisa memuat argumen atau isi.
      kirim(ChatGagal(rincian: 'claude gagal dijalankan (${e.runtimeType}).'));
    } finally {
      _aktif = null;
      unawaited(keluar.close());
    }
  }

  /// Satu baris JSON lewat stdin (bentuk dari contoh/uji_chat.dart). Galat
  /// tulis (proses keluar dini) ditelan: kode keluar tetap dilaporkan.
  void _kirimPesan(Process proses, PermintaanChat p) {
    final gambar = p.gambarPng;
    final baris = jsonEncode({
      'type': 'user',
      'message': {
        'role': 'user',
        'content': [
          {'type': 'text', 'text': p.teks},
          if (gambar != null)
            {
              'type': 'image',
              'source': {
                'type': 'base64',
                'media_type': 'image/png',
                'data': base64Encode(gambar),
              },
            },
        ],
      },
      'parent_tool_use_id': null,
    });
    unawaited(proses.stdin.done.then((_) {}, onError: (Object _) {}));
    unawaited(() async {
      try {
        proses.stdin.add(utf8.encode('$baris\n'));
        await proses.stdin.flush();
        await proses.stdin.close();
      } on Object {
        // Lihat komentar di atas.
      }
    }());
  }
}
