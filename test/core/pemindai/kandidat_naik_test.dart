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
  int skor = 5,
  List<AlasanPerhatian>? alasan = _bigAkum,
  DateTime? tanggal,
  double? tutup = 1000,
  double? volumeRasio,
}) => BarisPemindai(
  kode: kode,
  tanggal: tanggal ?? _hari,
  tutup: tutup,
  volumeRasio: volumeRasio,
  sinyal: sinyal ?? _naik(skor, 6),
  alasanServer: alasan,
);

List<String> _kode(PilihanKandidatNaik p) => [
  for (final b in p.terpilih) b.kode,
];

const _netral = SinyalSaham(label: LabelSinyal.netral, skor: 0, maks: 6);
const _turun = SinyalSaham(label: LabelSinyal.turun, skor: -4, maks: 6);

void main() {
  group('lolosKriteriaNaik (Big akum. ATAU sinyal NAIK)', () {
    test('keduanya: lolos, tingkat 2', () {
      final b = _b('AAAA');
      expect(lolosKriteriaNaik(b), isTrue);
      expect(tingkatKandidatNaik(b), 2);
    });

    test('NAIK saja (tanpa broker di-collect): lolos, tingkat 1', () {
      final b = _b('AAAA', alasan: const []);
      expect(lolosKriteriaNaik(b), isTrue);
      expect(tingkatKandidatNaik(b), 1);
    });

    test(
      'Big akum. saja (sinyal netral atau tanpa sinyal): lolos, tingkat 0',
      () {
        for (final s in [_netral, _turun, const SinyalSaham()]) {
          final b = _b('AAAA', sinyal: s);
          expect(lolosKriteriaNaik(b), isTrue, reason: '$s');
          expect(tingkatKandidatNaik(b), 0, reason: '$s');
        }
      },
    );

    test('Big distribusi bukan akumulasi dan sinyal netral: tidak lolos', () {
      final b = _b(
        'AAAA',
        sinyal: _netral,
        alasan: const [
          AlasanPerhatian(
            JenisAlasan.big,
            'BIG ▼',
            arah: ArahKategori.distribusi,
          ),
        ],
      );
      expect(lolosKriteriaNaik(b), isFalse);
    });

    test('tidak ada syarat yang terpenuhi: tidak lolos', () {
      expect(
        lolosKriteriaNaik(_b('AAAA', sinyal: _netral, alasan: const [])),
        isFalse,
      );
      expect(
        lolosKriteriaNaik(
          _b(
            'AAAA',
            sinyal: const SinyalSaham(label: LabelSinyal.naik),
            alasan: const [],
          ),
        ),
        isFalse,
        reason: 'sinyal belum terhitung',
      );
    });

    test('tanpa harga tutup: tidak lolos (tidak ada angka pengganti)', () {
      expect(lolosKriteriaNaik(_b('AAAA', tutup: null)), isFalse);
    });
  });

  group('pilihKandidatNaik', () {
    test('keduanya dulu, lalu NAIK saja, lalu Big akum. saja', () {
      final p = pilihKandidatNaik([
        _b('BIGX', sinyal: _netral), // tingkat 0
        _b('NAIK', alasan: const [], skor: 6), // tingkat 1, rasio 1,0
        _b('DUAA', skor: 4), // tingkat 2, rasio 0,67
        _b('NAIL', alasan: const [], skor: 3), // tingkat 1, rasio 0,5
        _b('BIGY', sinyal: const SinyalSaham()), // tingkat 0, tanpa sinyal
      ]);
      expect(_kode(p), ['DUAA', 'NAIK', 'NAIL', 'BIGX', 'BIGY']);
      expect(p.lolosSemua, 5);
    });

    test('dalam satu tingkat: rasio skor, lalu skor, volume, kode', () {
      final p = pilihKandidatNaik([
        _b('CCCC', skor: 4), // 0,67
        _b('AAAA', skor: 6), // 1,00
        _b('BBBB', skor: 5), // 0,83
        _b('DDDD', skor: 4, volumeRasio: 2),
        _b('EEEE', skor: 4, volumeRasio: 3),
        _b('FFFF', skor: 4),
      ]);
      expect(
        _kode(p),
        ['AAAA', 'BBBB', 'EEEE', 'DDDD', 'CCCC', 'FFFF'].take(5).toList(),
      );
    });

    test('rasio sama, skor lebih besar didahulukan', () {
      final p = pilihKandidatNaik([
        _b(
          'AAAA',
          sinyal: const SinyalSaham(label: LabelSinyal.naik, skor: 4, maks: 6),
        ),
        _b(
          'BBBB',
          sinyal: const SinyalSaham(label: LabelSinyal.naik, skor: 8, maks: 12),
        ),
      ]);
      expect(_kode(p), ['BBBB', 'AAAA']);
    });

    test('paling banyak lima, sisanya hanya terhitung di lolosSemua', () {
      final p = pilihKandidatNaik([
        for (var i = 0; i < 8; i++) _b('K${i}XX', skor: 6 - i % 3),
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
          [_b('AAAA', skor: 6), _b('BBBB', skor: 5), _b('CCCC', skor: 4)],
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

    test('tidak ada yang lolos: kosong dengan hitungan, bukan galat', () {
      final p = pilihKandidatNaik([
        _b('AAAA', sinyal: _netral, alasan: const []),
      ]);
      expect(p.kosong, isTrue);
      expect(p.lolosSemua, 0);
      expect(p.tanggalData, _hari);
    });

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
