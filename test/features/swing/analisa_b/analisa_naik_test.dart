/// Alur analisa saham naik tinggi (17 Des 2026): 5 kandidat dianalisa tanpa
/// disimpan, pengguna memilih 0 sampai 5, hanya yang dipilih tersimpan.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/penjalan_claude.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_contoh.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/swing/analisa_b/analisa_b_notifier.dart';
import 'package:zystock/features/swing/analisa_b/analisa_naik_notifier.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_naik.dart';
import 'package:zystock/features/swing/analisa_b/kunci_batch_analisa_b.dart';

import 'fake_analisa_b.dart';

const _bigAkum = [
  AlasanPerhatian(JenisAlasan.big, 'BIG ▲', arah: ArahKategori.akumulasi),
];

/// [naik] false: sinyal netral, jadi tanpa alasan Big akum. tidak lolos.
BarisPemindai _b(
  String kode, {
  int skor = 5,
  bool naik = true,
  List<AlasanPerhatian>? alasan,
}) => BarisPemindai(
  kode: kode,
  tanggal: tanggalAcuanUji,
  tutup: 5700,
  sinyal: naik
      ? SinyalSaham(label: LabelSinyal.naik, skor: skor, maks: 6)
      : const SinyalSaham(label: LabelSinyal.netral, skor: 0, maks: 6),
  alasanServer: alasan ?? _bigAkum,
);

/// Tujuh saham lolos; peringkat: AAAA (6) ... GGGG (0 turun terus ke 5).
List<BarisPemindai> _banyak() => [
  _b('AAAA', skor: 6),
  _b('BBBB'),
  _b('CCCC', skor: 4),
  _b('DDDD', skor: 3),
  _b('EEEE', skor: 2),
  _b('FFFF', skor: 1),
  _b('GGGG', skor: 1),
  _b('XXXX', naik: false, alasan: const []),
];

PerlengkapanUji _p({
  int terpakai = 0,
  int sukses = 5,
  List<SwingAnalisa>? awal,
}) => PerlengkapanUji(
  toko: TokoAnalisaUji(terpakai: terpakai, awal: awal),
  penjalan: PenjalanClaudeContoh.urut([
    for (var i = 0; i < sukses; i++) hasilSukses(),
  ]),
);

ProviderContainer _k(PerlengkapanUji p, List<BarisPemindai> baris) {
  final k = p.kontainer([
    barisPemindaiProvider.overrideWith((ref) async => baris),
  ]);
  addTearDown(k.dispose);
  return k;
}

AnalisaNaikNotifier _n(ProviderContainer k) =>
    k.read(analisaNaikProvider.notifier);

KeadaanAnalisaNaik _s(ProviderContainer k) => k.read(analisaNaikProvider);

void main() {
  test('5 teratas dianalisa tanpa menyimpan, lalu menunggu pilihan', () async {
    final p = _p();
    final k = _k(p, _banyak());
    await _n(k).mulai();

    final s = _s(k);
    expect(s, isA<NaikHasil>());
    final h = s as NaikHasil;
    expect(
      [for (final i in h.item) i.kode],
      ['AAAA', 'BBBB', 'CCCC', 'DDDD', 'EEEE'],
    );
    expect(h.lolosSemua, 7);
    expect(h.sisaKuota, batasHarianAnalisaB);
    expect(h.item.every((i) => i.status == StatusItemNaik.lolos), isTrue);
    expect(h.dipilih, isEmpty);
    expect(h.fase, FaseNaik.memilih);
    // Lima kali Claude, nol insert.
    expect(p.penjalan.permintaanDiterima, hasLength(5));
    expect(p.toko.disimpan, isEmpty);
    expect(k.read(kunciBatchAnalisaBProvider), isFalse);
    expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
  });

  test(
    'centang dibatasi sisa kuota; yang dicentang saja yang tersimpan',
    () async {
      final p = _p(terpakai: batasHarianAnalisaB - 2);
      final k = _k(p, _banyak());
      await _n(k).mulai();

      var h = _s(k) as NaikHasil;
      expect(h.sisaKuota, 2);
      expect(h.batasPilih, 2);
      _n(k)
        ..alih('BBBB')
        ..alih('DDDD')
        ..alih('AAAA'); // lewat batas: diabaikan
      h = _s(k) as NaikHasil;
      expect(h.dipilih, {'BBBB', 'DDDD'});
      _n(k).alih('BBBB'); // lepas centang
      expect((_s(k) as NaikHasil).dipilih, {'DDDD'});
      _n(k).alih('AAAA');
      expect((_s(k) as NaikHasil).dipilih, {'DDDD', 'AAAA'});

      await _n(k).simpanTerpilih();

      final akhir = _s(k) as NaikHasil;
      expect(akhir.fase, FaseNaik.selesai);
      expect([for (final a in p.toko.disimpan) a.ticker], ['AAAA', 'DDDD']);
      expect(
        [
          for (final i in akhir.item)
            if (i.simpan is AnalisaBSelesai) i.kode,
        ],
        ['AAAA', 'DDDD'],
      );
      expect(k.read(kunciBatchAnalisaBProvider), isFalse);
    },
  );

  test(
    '0 dipilih: tutup membuang semuanya, tidak ada yang tersimpan',
    () async {
      final p = _p();
      final k = _k(p, _banyak());
      await _n(k).mulai();

      await _n(k).simpanTerpilih(); // tanpa centang: diabaikan
      expect(_s(k), isA<NaikHasil>());
      expect(p.toko.disimpan, isEmpty);

      _n(k).tutup();
      expect(_s(k), isA<NaikSiap>());
      expect(p.toko.disimpan, isEmpty);
    },
  );

  test('kuota penuh: tidak dimulai dan Claude tidak dipanggil', () async {
    final p = _p(terpakai: batasHarianAnalisaB);
    final k = _k(p, _banyak());
    await _n(k).mulai();

    final s = _s(k) as NaikTidakJalan;
    expect(s.alasan, AlasanNaikTidakJalan.kuotaPenuh);
    expect(p.penjalan.permintaanDiterima, isEmpty);
    expect(k.read(kunciBatchAnalisaBProvider), isFalse);
  });

  test('tidak ada kandidat: pesan beralasan, bukan daftar kosong', () async {
    final p = _p();
    final k = _k(p, [_b('XXXX', naik: false, alasan: const [])]);
    await _n(k).mulai();

    final s = _s(k) as NaikTidakJalan;
    expect(s.alasan, AlasanNaikTidakJalan.tidakAdaKandidat);
    expect(s.pilihan?.lolosSemua, 0);
    expect(p.penjalan.permintaanDiterima, isEmpty);
  });

  test(
    'saham yang sudah dianalisa pada tanggal itu diganti peringkat berikutnya',
    () async {
      final p = _p(
        awal: [
          SwingAnalisa(
            ticker: 'AAAA',
            tanggal: tanggalAcuanUji,
            id: 'sudah',
            ruleVersion: ruleVersionAnalisaB,
          ),
        ],
      );
      final k = _k(p, _banyak());
      await _n(k).mulai();

      final h = _s(k) as NaikHasil;
      expect(
        [for (final i in h.item) i.kode],
        ['BBBB', 'CCCC', 'DDDD', 'EEEE', 'FFFF'],
      );
    },
  );

  test(
    'satu saham gagal: tampil gagal, tidak bisa dicentang, tidak diganti',
    () async {
      final p = PerlengkapanUji(
        penjalan: PenjalanClaudeContoh.urut([
          hasilSukses(),
          hasilSukses(),
          const HasilMentahClaude(akhir: AkhirJalanClaude.waktuHabis),
          hasilSukses(),
          hasilSukses(),
        ]),
      );
      final k = _k(p, _banyak());
      await _n(k).mulai();

      final h = _s(k) as NaikHasil;
      expect(h.item, hasLength(5));
      expect(h.item[2].status, StatusItemNaik.gagal);
      expect(h.item[2].alasan, isA<AnalisaBGagal>());
      expect(h.batasPilih, 4);
      _n(k).alih('CCCC');
      expect((_s(k) as NaikHasil).dipilih, isEmpty);
    },
  );

  test('batal saat berjalan: kembali siap, tidak ada yang tersimpan', () async {
    final gerbang = Completer<void>();
    final p = PerlengkapanUji(
      penjalan: PenjalanClaudeContoh(
        penangan: (_, _) async {
          await gerbang.future;
          return hasilSukses();
        },
      ),
    );
    final k = _k(p, _banyak());
    final f = _n(k).mulai();
    for (var i = 0; i < 500 && _s(k) is! NaikBerjalan; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(_s(k), isA<NaikBerjalan>());
    _n(k).batal();
    gerbang.complete();
    await f;

    expect(_s(k), isA<NaikSiap>());
    expect(p.toko.disimpan, isEmpty);
    expect(k.read(kunciBatchAnalisaBProvider), isFalse);
  });

  test('selama putaran, analisa tunggal tidak bisa menyelip (G4)', () async {
    final gerbang = Completer<void>();
    final p = PerlengkapanUji(
      penjalan: PenjalanClaudeContoh(
        penangan: (_, _) async {
          await gerbang.future;
          return hasilSukses();
        },
      ),
    );
    final k = _k(p, _banyak());
    final f = _n(k).mulai();
    for (var i = 0; i < 500 && _s(k) is! NaikBerjalan; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(k.read(kunciBatchAnalisaBProvider), isTrue);
    await k.read(analisaBProvider.notifier).ajukan('BBCA');
    expect(k.read(analisaBProvider), isNot(isA<AnalisaBKonfirmasi>()));
    gerbang.complete();
    await f;
  });

  test('analisa tunggal berjalan: putaran tidak dimulai', () async {
    final p = _p();
    final k = _k(p, _banyak());
    final tunggal = k.read(analisaBProvider.notifier).mulai('BBCA');
    await _n(k).mulai();

    expect(
      (_s(k) as NaikTidakJalan).alasan,
      AlasanNaikTidakJalan.adaAnalisaLain,
    );
    await tunggal;
  });
}
