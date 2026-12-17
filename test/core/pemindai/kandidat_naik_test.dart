import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/pemindai/kandidat_naik.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';

final _hari = DateTime.utc(2026, 12, 16);

const _bigAkum = [
  AlasanPerhatian(JenisAlasan.big, 'BIG ▲', arah: ArahKategori.akumulasi),
];

SinyalSaham _naik(int skor, int maks) =>
    SinyalSaham(label: LabelSinyal.naik, skor: skor, maks: maks);

BarisPemindai _b(
  String kode, {
  SinyalSaham? sinyal,
  List<AlasanPerhatian>? alasan = _bigAkum,
  DateTime? tanggal,
  double? tutup = 1000,
  double? volumeRasio,
}) => BarisPemindai(
  kode: kode,
  tanggal: tanggal ?? _hari,
  tutup: tutup,
  volumeRasio: volumeRasio,
  sinyal: sinyal ?? _naik(5, 6),
  alasanServer: alasan,
);

List<String> _kode(PilihanKandidatNaik p) => [
  for (final b in p.terpilih) b.kode,
];

void main() {
  group('lolosKriteriaNaik', () {
    test('Big akum dan sinyal NAIK terhitung: lolos', () {
      expect(lolosKriteriaNaik(_b('AAAA')), isTrue);
    });

    test('tanpa alasan Big akum: tidak lolos', () {
      expect(lolosKriteriaNaik(_b('AAAA', alasan: const [])), isFalse);
    });

    test('Big distribusi bukan akumulasi', () {
      expect(
        lolosKriteriaNaik(
          _b(
            'AAAA',
            alasan: const [
              AlasanPerhatian(
                JenisAlasan.big,
                'BIG ▼',
                arah: ArahKategori.distribusi,
              ),
            ],
          ),
        ),
        isFalse,
      );
    });

    test('sinyal netral, turun, atau belum terhitung: tidak lolos', () {
      for (final s in [
        const SinyalSaham(label: LabelSinyal.netral, skor: 0, maks: 6),
        const SinyalSaham(label: LabelSinyal.turun, skor: -4, maks: 6),
        const SinyalSaham(),
        const SinyalSaham(label: LabelSinyal.naik),
      ]) {
        expect(lolosKriteriaNaik(_b('AAAA', sinyal: s)), isFalse, reason: '$s');
      }
    });

    test('tanpa harga tutup: tidak lolos (tidak ada angka pengganti)', () {
      expect(lolosKriteriaNaik(_b('AAAA', tutup: null)), isFalse);
    });
  });

  group('pilihKandidatNaik', () {
    test('urut rasio skor terbesar dulu, lalu skor, volume, kode', () {
      final p = pilihKandidatNaik([
        _b('CCCC', sinyal: _naik(4, 6)), // 0,67
        _b('AAAA', sinyal: _naik(6, 6)), // 1,00
        _b('BBBB', sinyal: _naik(7, 8)), // 0,875
        _b('DDDD', sinyal: _naik(4, 6), volumeRasio: 2), // 0,67, volume ada
        _b('EEEE', sinyal: _naik(4, 6), volumeRasio: 3), // 0,67, volume lebih
        _b('FFFF', sinyal: _naik(4, 6)), // 0,67, tanpa volume, kode F
      ]);
      expect(_kode(p), ['AAAA', 'BBBB', 'EEEE', 'DDDD', 'CCCC']);
      expect(p.lolosSemua, 6);
    });

    test('rasio sama, skor lebih besar didahulukan', () {
      final p = pilihKandidatNaik([
        _b('AAAA', sinyal: _naik(4, 6)),
        _b('BBBB', sinyal: _naik(8, 12)),
      ]);
      expect(_kode(p), ['BBBB', 'AAAA']);
    });

    test('paling banyak lima, sisanya hanya terhitung di lolosSemua', () {
      final p = pilihKandidatNaik([
        for (var i = 0; i < 8; i++) _b('K${i}XX', sinyal: _naik(6 - i % 3, 6)),
      ]);
      expect(p.terpilih, hasLength(5));
      expect(p.lolosSemua, 8);
    });

    test('maks bisa diubah', () {
      final p = pilihKandidatNaik([_b('AAAA'), _b('BBBB')], maks: 1);
      expect(p.terpilih, hasLength(1));
    });

    test(
      'saham yang sudah dianalisa dilewati dan diganti peringkat berikutnya',
      () {
        final p = pilihKandidatNaik(
          [
            _b('AAAA', sinyal: _naik(6, 6)),
            _b('BBBB', sinyal: _naik(5, 6)),
            _b('CCCC', sinyal: _naik(4, 6)),
          ],
          sudahDianalisa: {'AAAA'},
          maks: 2,
        );
        expect(_kode(p), ['BBBB', 'CCCC']);
        expect(p.dilewati, ['AAAA']);
        expect(p.lolosSemua, 3);
      },
    );

    test('saham yang datanya tertinggal dari tanggal terbaru tidak ikut', () {
      final p = pilihKandidatNaik([
        _b('AAAA'),
        _b('BBBB', tanggal: DateTime.utc(2026, 12, 15)),
        const BarisPemindai(
          kode: 'CCCC',
          tutup: 1000,
          sinyal: SinyalSaham(label: LabelSinyal.naik, skor: 5, maks: 6),
          alasanServer: _bigAkum,
        ), // tanpa tanggal: tidak diketahui, tidak ikut
      ]);
      expect(_kode(p), ['AAAA']);
      expect(p.tanggalData, _hari);
    });

    test('tanggal dengan jam berbeda pada hari sama dianggap sama', () {
      final p = pilihKandidatNaik([
        _b('AAAA', tanggal: DateTime(2026, 12, 16, 17)),
        _b('BBBB', tanggal: DateTime(2026, 12, 16)),
      ]);
      expect(_kode(p), hasLength(2));
    });

    test(
      'tidak ada yang lolos: kosong dengan alasan hitungan, bukan galat',
      () {
        final p = pilihKandidatNaik([_b('AAAA', alasan: const [])]);
        expect(p.kosong, isTrue);
        expect(p.lolosSemua, 0);
        expect(p.tanggalData, _hari);
      },
    );

    test('daftar kosong atau tanpa satu pun tanggal: kosong, tanggal null', () {
      expect(pilihKandidatNaik(const []).tanggalData, isNull);
      expect(pilihKandidatNaik(const []).kosong, isTrue);
      final tanpaTanggal = pilihKandidatNaik([
        const BarisPemindai(kode: 'AAAA'),
      ]);
      expect(tanpaTanggal.tanggalData, isNull);
      expect(tanpaTanggal.kosong, isTrue);
    });
  });
}
