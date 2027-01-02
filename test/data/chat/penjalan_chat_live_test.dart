@Timeout(Duration(minutes: 5))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/konstanta_chat.dart';
import 'package:zystock/core/chat/lanjut_sesi.dart';
import 'package:zystock/core/chat/model_chat.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/chat/penjalan_chat.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/data/chat/penjalan_chat_live.dart';

import '../analisa_b/claude_palsu_kompilasi.dart';

/// Penjalan chat dengan "claude" palsu yang dikompilasi
/// (claude_palsu_chat.dart). Tidak ada claude sungguhan.

late Directory _tmp;
late String _exe;
final _s = Platform.pathSeparator;

PermintaanChat _minta(
  String mode, {
  String idSesi = '11111111-1111-4111-8111-111111111111',
  bool lanjutkan = false,
  Duration batas = const Duration(seconds: 30),
  List<int>? gambar,
}) => PermintaanChat(
  teks: 'MODE:$mode\nPertanyaan:\nTunggu −5?',
  teksSistem: 'Kamu asisten.',
  idSesi: idSesi,
  lanjutkan: lanjutkan,
  batasWaktu: batas,
  gambarPng: gambar,
);

PenjalanChatLive _buat({
  Map<String, String>? induk,
  Future<String?> Function()? cari,
}) => PenjalanChatLive(
  cariClaude: cari ?? () async => _exe,
  akarData: Directory('${_tmp.path}${_s}akar'),
  lingkunganInduk:
      induk ??
      {
        ...Platform.environment,
        'ANTHROPIC_FOO': 'jangan-bocor',
        'ZY_BIASA': '1',
      },
);

File _diSamping(String nama) => File('${File(_exe).parent.path}$_s$nama');

Map<String, dynamic> _laporan(String mode) =>
    jsonDecode(_diSamping('laporan_$mode.json').readAsStringSync())
        as Map<String, dynamic>;

bool _prosesHidup(int pid) {
  final r = Process.runSync('tasklist', ['/FI', 'PID eq $pid', '/NH']);
  return (r.stdout as String).contains('$pid');
}

String _norm(String s) => s.replaceAll('\\', '/').toLowerCase();

void main() {
  setUpAll(() async {
    _tmp = await Directory.systemTemp.createTemp('zy_chat_');
    _exe = await kompilasiClaudePalsu(
      Directory('${_tmp.path}${_s}palsu'),
      sumber: 'test/data/chat/claude_palsu_chat.dart',
    );
  });

  tearDownAll(() async {
    try {
      await _tmp.delete(recursive: true);
    } on FileSystemException {
      // Berkas .exe kadang masih dipegang antivirus.
    }
  });

  test('jawaban datang bertahap lalu selesai', () async {
    final waktu = <KejadianChat, int>{};
    final jam = Stopwatch()..start();
    final k = await _buat().jalankan(_minta('sukses')).map((e) {
      waktu[e] = jam.elapsedMilliseconds;
      return e;
    }).toList();
    expect(k.first, isA<ChatMulai>());
    final potongan = k.whereType<ChatPotongan>().toList();
    expect(potongan.map((p) => p.teks).join(), 'Satu dua tiga');
    expect((k.last as ChatSelesai).teks, 'Satu dua tiga');
    // Potongan pertama sampai jauh sebelum yang terakhir: tidak ditampung.
    expect(waktu[potongan.last]! - waktu[potongan.first]!, greaterThan(150));
  });

  test('berkas sistem tersendiri bila diminta (CP10)', () async {
    final penjalan = _buat();
    await penjalan
        .jalankan(
          const PermintaanChat(
            teks: 'MODE:sukses\nPertanyaan:\nx',
            teksSistem: 'Dari HP.',
            idSesi: '11111111-1111-4111-8111-111111111111',
            lanjutkan: false,
            namaBerkasSistem: namaBerkasSistemChatHp,
          ),
        )
        .drain<void>();
    final l = _laporan('sukses');
    final args = (l['args'] as List).cast<String>();
    final sistem = args[args.indexOf('--system-prompt-file') + 1];
    expect(sistem, endsWith(namaBerkasSistemChatHp));
    expect(l['sistem'], 'Dari HP.');
  });

  test('argumen, folder kerja, prompt sistem, dan bentuk stdin', () async {
    final penjalan = _buat();
    await penjalan.jalankan(_minta('sukses')).drain<void>();
    final l = _laporan('sukses');
    final args = (l['args'] as List).cast<String>();
    final sistem = args[args.indexOf('--system-prompt-file') + 1];
    expect(args, _minta('sukses').argumen(sistem));
    expect(_norm(l['cwd'] as String), _norm(penjalan.folderKerja.path));
    expect(_norm(l['cwd'] as String), endsWith(_norm(folderKerjaChat)));
    expect(_norm(sistem), startsWith(_norm(penjalan.folderKerja.path)));
    expect(l['sistem'], 'Kamu asisten.');
    final stdin0 = l['stdin'] as String;
    expect(stdin0.trimRight().split('\n'), hasLength(1));
    expect(stdin0, endsWith('\n'));
    expect(jsonDecode(stdin0), {
      'type': 'user',
      'message': {
        'role': 'user',
        'content': [
          {'type': 'text', 'text': 'MODE:sukses\nPertanyaan:\nTunggu −5?'},
        ],
      },
      'parent_tool_use_id': null,
    });
  });

  test('gambar ikut sebagai base64 sesudah teks', () async {
    await _buat().jalankan(_minta('sukses', gambar: [1, 2, 3])).drain<void>();
    final isi =
        (jsonDecode(_laporan('sukses')['stdin'] as String)
                as Map)['message']['content']
            as List;
    expect(isi, hasLength(2));
    expect(isi[1], {
      'type': 'image',
      'source': {'type': 'base64', 'media_type': 'image/png', 'data': 'AQID'},
    });
  });

  test('variabel terlarang tidak diteruskan (CH2)', () async {
    await _buat().jalankan(_minta('sukses')).drain<void>();
    final env = (_laporan('sukses')['env'] as List).cast<String>();
    expect(env, contains('ZY_BIASA'));
    expect(env.where((n) => n.toUpperCase().startsWith('ANTHROPIC_')), isEmpty);
  });

  test('folder kerja tidak dikosongkan (CH3)', () async {
    final penjalan = _buat();
    final tanda = File('${penjalan.folderKerja.path}${_s}tanda.txt');
    await tanda.create(recursive: true);
    await penjalan.jalankan(_minta('sukses')).drain<void>();
    expect(tanda.existsSync(), isTrue);
  });

  test('huruf yang terpotong antar paket tetap utuh', () async {
    final k = await _buat().jalankan(_minta('utf8')).toList();
    expect(k.whereType<ChatPotongan>().single.teks, 'turun −2 ▲');
  });

  test(
    'berhenti: potongan sudah datang, proses cucu mati, tanpa gagal (CH5)',
    () async {
      final token = TokenBatalClaude();
      final k = <KejadianChat>[];
      await for (final e in _buat().jalankan(
        _minta('gantung_anak'),
        batal: token,
      )) {
        k.add(e);
        if (e is ChatPotongan) token.batal();
      }
      expect(k.whereType<ChatPotongan>().single.teks, 'setengah');
      expect(k.whereType<ChatSelesai>(), isEmpty);
      expect(k.whereType<ChatGagal>(), isEmpty);
      final pid = int.parse(_diSamping('anak.pid').readAsStringSync());
      expect(_prosesHidup(pid), isFalse);
    },
  );

  test('berhenti berlangganan juga mematikan proses', () async {
    _diSamping('anak.pid').writeAsStringSync('0');
    final penjalan = _buat();
    final datang = Completer<void>();
    final langganan = penjalan.jalankan(_minta('gantung_anak')).listen((e) {
      if (e is ChatPotongan && !datang.isCompleted) datang.complete();
    });
    await datang.future;
    await langganan.cancel();
    final pid = int.parse(_diSamping('anak.pid').readAsStringSync());
    expect(_prosesHidup(pid), isFalse);
  });

  test('hentikanSemua menunggu proses mati', () async {
    final penjalan = _buat();
    final datang = Completer<void>();
    final selesai = penjalan.jalankan(_minta('gantung_anak')).listen((e) {
      if (e is ChatPotongan && !datang.isCompleted) datang.complete();
    }).asFuture<void>();
    await datang.future;
    await penjalan.hentikanSemua();
    final pid = int.parse(_diSamping('anak.pid').readAsStringSync());
    expect(_prosesHidup(pid), isFalse);
    await selesai;
  });

  test('waktu habis: gagal dengan penyebab waktu (CH4)', () async {
    final k = await _buat()
        .jalankan(_minta('gantung', batas: const Duration(seconds: 2)))
        .toList();
    expect((k.last as ChatGagal).penyebab, PenyebabGagal.waktu);
  });

  test('keluar bukan 0, belum login, dan tanpa result', () async {
    Future<ChatGagal> akhir(String mode) async =>
        (await _buat().jalankan(_minta(mode)).toList()).last as ChatGagal;
    expect((await akhir('keluar3')).penyebab, isNull);
    expect((await akhir('keluar3')).rincian, contains('3'));
    expect((await akhir('login')).penyebab, PenyebabGagal.login);
    expect((await akhir('tanpa_result')).penyebab, isNull);
  });

  test('claude.exe tidak ada: tidakada', () async {
    final k = await _buat(cari: () async => null)
        .jalankan(_minta('sukses'))
        .toList();
    expect((k.single as ChatGagal).penyebab, PenyebabGagal.tidakada);
  });

  test(
    'claude gagal dimulai: gagal, tidak melempar, lalu bebas lagi',
    () async {
      var path = '${_tmp.path}${_s}tidak-ada.exe';
      final penjalan = _buat(cari: () async => path);
      final k = await penjalan.jalankan(_minta('sukses')).toList();
      expect(k.single, isA<ChatGagal>());
      path = _exe;
      final lagi = await penjalan.jalankan(_minta('sukses')).toList();
      expect(lagi.last, isA<ChatSelesai>());
    },
  );

  test('hanya satu jawaban dalam satu waktu (CH4)', () async {
    final penjalan = _buat();
    final datang = Completer<void>();
    final token = TokenBatalClaude();
    final pertama = penjalan.jalankan(_minta('gantung'), batal: token).listen((
      e,
    ) {
      if (e is ChatPotongan && !datang.isCompleted) datang.complete();
    }).asFuture<void>();
    await datang.future;
    final kedua = await penjalan.jalankan(_minta('sukses')).toList();
    expect((kedua.single as ChatGagal).rincian, contains('masih berjalan'));
    token.batal();
    await pertama;
    final ketiga = await penjalan.jalankan(_minta('sukses')).toList();
    expect(ketiga.last, isA<ChatSelesai>());
  });

  group('sesi tidak ada (CH6)', () {
    const lama = '22222222-2222-4222-8222-222222222222';
    const baru = '33333333-3333-4333-8333-333333333333';
    final chat = Chat.baru(
      id: '44444444-4444-4444-8444-444444444444',
      kode: 'BBCA',
      waktu: DateTime.utc(2026, 12, 23),
    ).sahkanSesi(lama);

    Future<(List<String>, KejadianChat)> jalan(String mode) async {
      final penjalan = _buat();
      final dipakai = <String>[];
      KeputusanSesi keputusan = tentukanSesi(chat, idBaru: baru);
      while (true) {
        dipakai.add(
          '${keputusan.lanjutkan ? 'resume' : 'baru'} '
          '${keputusan.idSesi}',
        );
        final akhir =
            (await penjalan
                    .jalankan(
                      _minta(
                        mode,
                        idSesi: keputusan.idSesi,
                        lanjutkan: keputusan.lanjutkan,
                      ),
                    )
                    .toList())
                .last;
        if (akhir is! ChatGagal) return (dipakai, akhir);
        final pulih = pulihkanSesi(
          sebelumnya: keputusan,
          gagal: akhir,
          chat: chat,
          idBaru: baru,
        );
        if (pulih == null) return (dipakai, akhir);
        keputusan = pulih;
      }
    }

    test('pulih satu kali dengan sesi baru', () async {
      final (dipakai, akhir) = await jalan('sesi_hilang');
      expect(dipakai, ['resume $lama', 'baru $baru']);
      expect(akhir, isA<ChatSelesai>());
    });

    test('tidak berulang walau sesi baru juga gagal', () async {
      final (dipakai, akhir) = await jalan('selalu_hilang');
      expect(dipakai, ['resume $lama', 'baru $baru']);
      expect((akhir as ChatGagal).sesiTidakAda, isTrue);
    });
  });
}
