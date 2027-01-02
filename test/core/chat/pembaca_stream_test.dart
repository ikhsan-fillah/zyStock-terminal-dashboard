import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';

// Bentuk baris disalin dari keluaran claude 2.1.357 (laporan-d0).
const _init =
    '{"type":"system","subtype":"init","session_id":"s-1","tools":[]}';

String _delta(String teks) => jsonEncode({
  'type': 'stream_event',
  'event': {
    'type': 'content_block_delta',
    'index': 1,
    'delta': {'type': 'text_delta', 'text': teks},
  },
});

String _result({
  String? teks = 'Halo dunia',
  bool galat = false,
  String subtype = 'success',
  Map<String, Object?> tambahan = const {},
}) => jsonEncode({
  'type': 'result',
  'subtype': subtype,
  'is_error': galat,
  'result': ?teks,
  'session_id': 's-1',
  ...tambahan,
});

const _sesiHilang =
    '{"type":"result","subtype":"error_during_execution","is_error":true,'
    '"num_turns":0,"session_id":"x","errors":["No conversation found with '
    'session ID: x"],"startup_failure_reason":"resume_target_not_found"}';

ChatGagal _gagal(List<String> baris, {int? kode = 1, String stderr = ''}) {
  final p = PembacaStreamChat();
  for (final b in baris) {
    p.baca(b);
  }
  return p.akhiri(kodeKeluar: kode, stderr: stderr) as ChatGagal;
}

void main() {
  test('init menjadi ChatMulai, text_delta menjadi potongan', () {
    final p = PembacaStreamChat();
    expect((p.baca(_init)! as ChatMulai).idSesi, 's-1');
    expect((p.baca(_delta('Halo '))! as ChatPotongan).teks, 'Halo ');
    expect((p.baca(_delta('dunia'))! as ChatPotongan).teks, 'dunia');
    expect(p.teksSejauhIni, 'Halo dunia');
  });

  test('selain text_delta tidak menghasilkan teks (CH7)', () {
    final p = PembacaStreamChat();
    for (final b in [
      '{"type":"stream_event","event":{"type":"content_block_delta",'
          '"delta":{"type":"thinking_delta","thinking":"rahasia"}}}',
      '{"type":"assistant","message":{"content":[{"type":"text","text":"x"}]}}',
      '{"type":"rate_limit_event"}',
      '{"type":"system","subtype":"hook_started"}',
      '',
      'bukan json',
      '{"type":"stream_event","event":',
      '[1,2,3]',
      '{"type":"stream_event","event":"teks"}',
      '{"type":"stream_event","event":{"type":"content_block_delta",'
          '"delta":{"type":"text_delta","text":5}}}',
    ]) {
      expect(p.baca(b), isNull, reason: b);
    }
    expect(p.teksSejauhIni, '');
  });

  test('berhasil: teks akhir dari result.result', () {
    final p = PembacaStreamChat()
      ..baca(_delta('potongan'))
      ..baca('baris rusak')
      ..baca(_result(teks: 'Teks akhir'));
    final s = p.akhiri(kodeKeluar: 0) as ChatSelesai;
    expect(s.teks, 'Teks akhir');
    expect(s.idSesi, 's-1');
  });

  test('tanpa baris result: gagal walau kode 0', () {
    final g = _gagal([_delta('Halo')], kode: 0);
    expect(g.penyebab, isNull);
    expect(g.sesiTidakAda, isFalse);
  });

  test('kode keluar bukan 0: gagal walau ada result sukses', () {
    expect(_gagal([_result()], kode: 1).penyebab, isNull);
  });

  test('is_error: batas langganan dan belum login dikenali', () {
    expect(
      _gagal([_result(galat: true, teks: 'Claude usage limit reached')])
          .penyebab,
      PenyebabGagal.langganan,
    );
    expect(
      _gagal(const [], stderr: 'Not logged in · Please run /login').penyebab,
      PenyebabGagal.login,
    );
  });

  test('sesi tidak ada: dari startup_failure_reason (CH6)', () {
    final g = _gagal([_sesiHilang]);
    expect(g.sesiTidakAda, isTrue);
    expect(g.penyebab, isNull);
  });

  test('sesi tidak ada: cadangan teks di stderr atau errors', () {
    expect(
      _gagal(
        const [],
        stderr: 'No conversation found with session ID: x',
      ).sesiTidakAda,
      isTrue,
    );
    expect(
      _gagal([
        _result(
          galat: true,
          teks: null,
          subtype: 'error_during_execution',
          tambahan: {
            'errors': ['No conversation found with session ID: x'],
          },
        ),
      ]).sesiTidakAda,
      isTrue,
    );
  });

  test('jawaban yang menyebut kalimat itu bukan "sesi tidak ada"', () {
    final p = PembacaStreamChat()
      ..baca(_result(teks: 'No conversation found with session ID'));
    expect(p.akhiri(kodeKeluar: 0), isA<ChatSelesai>());
  });

  test('rincian gagal tidak memuat isi jawaban (CH16)', () {
    final g = _gagal([_delta('isi rahasia'), _result(teks: 'isi rahasia')]);
    expect(g.rincian, isNot(contains('rahasia')));
    expect(g.rincian, contains('1'));
  });

  test('huruf UTF-8 yang terpotong antar paket tetap utuh', () async {
    final byte = utf8.encode('${_delta('turun −2,5% · ▲')}\n${_result()}');
    final baris = await barisDariByte(
      Stream.fromIterable([
        for (final b in byte) [b],
      ]),
    ).toList();
    expect(baris, hasLength(2));
    final p = PembacaStreamChat();
    expect((p.baca(baris.first)! as ChatPotongan).teks, 'turun −2,5% · ▲');
  });

  test('byte rusak tidak melempar', () async {
    final baris = await barisDariByte(
      Stream.value([0xff, 0xfe, 0x0a, ...utf8.encode(_init)]),
    ).toList();
    expect(baris, hasLength(2));
  });
}
