import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/status/sumber_status.dart';
import 'package:zystock/core/swing/kalimat_permintaan.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/core/swing/umur_analisa.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/features/swing/data_swing.dart';

const _sembilan = [
  StatusSentuh.menungguEntry,
  StatusSentuh.entryTersentuh,
  StatusSentuh.tp1Tersentuh,
  StatusSentuh.tp2Tersentuh,
  StatusSentuh.slTersentuh,
  StatusSentuh.terlewat,
  StatusSentuh.batalSebelumEntry,
  StatusSentuh.ambigu,
  StatusSentuh.kedaluwarsa,
];

SwingAnalisa _analisa(
  String ticker,
  String tanggal, {
  String? id,
  String? menggantikanId,
}) => SwingAnalisa(
  ticker: ticker,
  tanggal: DateTime.parse(tanggal),
  id: id,
  menggantikanId: menggantikanId,
);

SwingStatus _status(String id, StatusSentuh s) => SwingStatus(
  swingId: id,
  ticker: 'XXXX',
  tanggalAcuan: DateTime.utc(2026, 11, 20),
  status: s,
);

void main() {
  group('StatusSentuh', () {
    test('sembilan status dipetakan dari teks database', () {
      const teks = {
        'menunggu_entry': StatusSentuh.menungguEntry,
        'entry_tersentuh': StatusSentuh.entryTersentuh,
        'tp1_tersentuh': StatusSentuh.tp1Tersentuh,
        'tp2_tersentuh': StatusSentuh.tp2Tersentuh,
        'sl_tersentuh': StatusSentuh.slTersentuh,
        'terlewat': StatusSentuh.terlewat,
        'batal_sebelum_entry': StatusSentuh.batalSebelumEntry,
        'ambigu': StatusSentuh.ambigu,
        'kedaluwarsa': StatusSentuh.kedaluwarsa,
      };
      teks.forEach((t, s) => expect(StatusSentuh.dariTeks(t), s, reason: t));
    });

    test('tiap status punya teks tag yang berbeda', () {
      final tag = [for (final s in _sembilan) s.tag];
      expect(tag.toSet().length, 9);
      expect(tag, [
        'MENUNGGU',
        'ENTRY',
        'TP1',
        'TP2',
        'SL',
        'TERLEWAT',
        'BATAL',
        'AMBIGU',
        'KEDALUWARSA',
      ]);
    });

    test('menuntutKeputusan: semua kecuali MENUNGGU dan ENTRY', () {
      for (final s in _sembilan) {
        final tidak =
            s == StatusSentuh.menungguEntry || s == StatusSentuh.entryTersentuh;
        expect(s.menuntutKeputusan, !tidak, reason: s.name);
      }
    });

    test('null menjadi tidakDikenal "-", bukan status lain dan bukan 0', () {
      final s = StatusSentuh.dariTeks(null);
      expect(s, StatusSentuh.tidakDikenal);
      expect(s.tag, '-');
      expect(s.tag, isNot('0'));
      expect(s.menuntutKeputusan, isFalse);
    });

    test('teks tak dikenal dan null dicatat di memori, bukan di log', () {
      CatatanStatusTakDikenal.kosongkan();
      addTearDown(CatatanStatusTakDikenal.kosongkan);
      StatusSentuh.dariTeks('rahasia');
      StatusSentuh.dariTeks(null);
      StatusSentuh.dariTeks('tp1_tersentuh');
      expect(CatatanStatusTakDikenal.daftar, ['"rahasia"', '(null)']);
      for (var i = 0; i < 80; i++) {
        StatusSentuh.dariTeks('x$i');
      }
      expect(CatatanStatusTakDikenal.daftar.length, CatatanStatusTakDikenal.batas);
    });

    test('teks tak dikenal tidak crash dan tidak menjadi status lain', () {
      for (final t in ['', 'tp3_tersentuh', 'TP1_TERSENTUH', 'selesai', '0']) {
        final s = StatusSentuh.dariTeks(t);
        expect(s, StatusSentuh.tidakDikenal, reason: '"$t"');
        expect(_sembilan, isNot(contains(s)));
      }
    });
  });

  group('SwingStatus.dariJson', () {
    test('status null atau tak dikenal tidak membuat baris gagal dibaca', () {
      final dasar = {
        'swing_id': 7,
        'ticker': 'BBCA',
        'tanggal_acuan': '2026-11-20',
      };
      final a = SwingStatus.dariJson({...dasar, 'status': null});
      expect(a.status, StatusSentuh.tidakDikenal);
      expect(a.swingId, '7');
      final b = SwingStatus.dariJson({...dasar, 'status': 'rahasia'});
      expect(b.status, StatusSentuh.tidakDikenal);
    });

    test('tanggal dan teks opsional bisa null; kolom eksplisit', () {
      final s = SwingStatus.dariJson({
        'swing_id': 'abc',
        'ticker': 'BBCA',
        'tanggal_acuan': '2026-11-20',
        'status': 'tp1_tersentuh',
        'tp1_tanggal': '2026-11-26',
        'gap_keterangan': 'buka_di_atas_tp1',
        'mendekati_level': false,
        'dievaluasi_pada': '2026-12-02T13:30:00Z',
      });
      expect(s.status, StatusSentuh.tp1Tersentuh);
      expect(s.tp1Tanggal, DateTime.utc(2026, 11, 26));
      expect(s.entryTanggal, isNull);
      expect(s.catatan, isNull);
      expect(s.mendekatiLevel, isFalse);
      expect(SwingStatus.kolomSelect, isNot(contains('*')));
    });
  });

  group('ArahSwing', () {
    test('label, simbol, dan teks kecil', () {
      expect(ArahSwing.naik.label, 'UP TREND');
      expect(ArahSwing.sideways.label, 'SIDEWAYS');
      expect(ArahSwing.turun.label, 'DOWN TREND');
      expect([for (final a in ArahSwing.values) a.simbol], ['▲', '◆', '▼']);
      expect(ArahSwing.turun.teksKecil, '▼ down trend');
    });

    test('dariTeks; null dan teks tak dikenal menjadi null', () {
      expect(ArahSwing.dariTeks('naik'), ArahSwing.naik);
      expect(ArahSwing.dariTeks('sideways'), ArahSwing.sideways);
      expect(ArahSwing.dariTeks('turun'), ArahSwing.turun);
      expect(ArahSwing.dariTeks(null), isNull);
      expect(ArahSwing.dariTeks('menunggu_konfirmasi'), isNull);
    });

    test('arah sideways bukan hasil sideways', () {
      expect(ArahSwing.sideways.label, 'SIDEWAYS');
      expect(HasilSwing.sideways.label, 'SIDEWAYS');
      // Dua enum berbeda: jangan dicampur.
      expect(ArahSwing.sideways, isNot(equals(HasilSwing.sideways)));
    });
  });

  group('kalimatRincianStatus', () {
    final d = DateTime.utc(2026, 11, 26);
    String k(StatusSentuh s, {double? levelBatal, String? gap, String? catatan}) =>
        kalimatRincianStatus(
          status: s,
          entryTanggal: d,
          tp1Tanggal: d,
          tp2Tanggal: d,
          slTanggal: d,
          gapTanggal: d,
          gapKeterangan: gap,
          levelBatal: levelBatal,
          catatan: catatan,
        );

    test('kalimat tiap status', () {
      expect(k(StatusSentuh.menungguEntry), 'Menunggu harga masuk zona entry.');
      expect(
        k(StatusSentuh.entryTersentuh, levelBatal: 330),
        'Zona entry tersentuh 26 Nov.',
      );
      expect(
        k(StatusSentuh.tp1Tersentuh),
        'TP1 tersentuh 26 Nov.',
      );
      expect(k(StatusSentuh.tp2Tersentuh), 'TP2 tersentuh 26 Nov.');
      expect(k(StatusSentuh.slTersentuh), 'SL tersentuh 26 Nov.');
      expect(
        k(StatusSentuh.terlewat),
        'TP1 tersentuh 26 Nov. Zona entry tidak pernah tersentuh.',
      );
      expect(
        k(StatusSentuh.batalSebelumEntry),
        'SL tersentuh 26 Nov sebelum masuk zona entry.',
      );
      expect(
        k(StatusSentuh.ambigu),
        'SL dan target tersentuh di hari yang sama; urutan tidak diketahui '
        'dari data harian.',
      );
      expect(
        k(StatusSentuh.kedaluwarsa),
        'Zona entry tidak tersentuh dalam 10 bar bursa.',
      );
    });

    test('ENTRY tanpa level batal menambah peringatan', () {
      expect(
        k(StatusSentuh.entryTersentuh),
        'Zona entry tersentuh 26 Nov. Syarat batal belum dicek otomatis.',
      );
    });

    test('BATAL karena penutupan di bawah level batal', () {
      final t = kalimatRincianStatus(
        status: StatusSentuh.batalSebelumEntry,
        batalTanggal: d,
        levelBatal: 330,
      );
      expect(t, 'Penutupan di bawah 330 pada 26 Nov sebelum masuk zona entry.');
    });

    test('TERLEWAT memakai TP pertama yang berisi tanggal', () {
      final t = kalimatRincianStatus(
        status: StatusSentuh.terlewat,
        tp2Tanggal: d,
      );
      expect(t, startsWith('TP2 tersentuh 26 Nov.'));
    });

    test('gap menambah satu kalimat pendek; tanggal tak ada ditulis "-"', () {
      expect(
        k(StatusSentuh.slTersentuh, gap: 'buka_di_bawah_sl'),
        'SL tersentuh 26 Nov. Buka di bawah SL 26 Nov.',
      );
      expect(
        k(StatusSentuh.tp1Tersentuh, gap: 'buka_di_atas_tp1'),
        endsWith('Buka di atas TP1 26 Nov.'),
      );
      expect(
        k(StatusSentuh.tp1Tersentuh, gap: 'gap_aneh'),
        'TP1 tersentuh 26 Nov.',
      );
      expect(
        kalimatRincianStatus(status: StatusSentuh.slTersentuh),
        'SL tersentuh -.',
      );
    });

    test('catatan ikut di AMBIGU bila ada', () {
      expect(
        k(StatusSentuh.ambigu, catatan: 'Cek manual.'),
        endsWith('data harian. Cek manual.'),
      );
    });

    test('kalimat harga: simbol, tanda, minus sebenarnya', () {
      expect(
        kalimatHargaSejakAnalisa(
          const UmurAnalisa(hariBursa: 7, persenGerak: 8.8),
        ),
        'Harga ▲ +8,8% sejak analisa (7 hari bursa).',
      );
      expect(
        kalimatHargaSejakAnalisa(
          const UmurAnalisa(hariBursa: 2, persenGerak: -1.5),
        ),
        'Harga ▼ −1,5% sejak analisa (2 hari bursa).',
      );
      expect(
        kalimatHargaSejakAnalisa(
          const UmurAnalisa(hariBursa: 0, persenGerak: 3),
        ),
        isNull,
      );
      expect(kalimatHargaSejakAnalisa(null), isNull);
    });
  });

  group('antrean perlu keputusan', () {
    test('menyingkirkan analisa yang sudah punya pengganti', () {
      final lama = _analisa('MMIX', '2026-11-10', id: 'a');
      final baru = _analisa(
        'MMIX',
        '2026-11-24',
        id: 'b',
        menggantikanId: 'a',
      );
      final lain = _analisa('BBCA', '2026-11-20', id: 'c');
      final status = petaStatusPerId([
        _status('a', StatusSentuh.terlewat),
        _status('b', StatusSentuh.tp1Tersentuh),
        _status('c', StatusSentuh.batalSebelumEntry),
      ]);
      final antrean = susunAntrean([baru, lain, lama], status);
      expect([for (final a in antrean) a.id], ['b', 'c']);
    });

    test('MENUNGGU, ENTRY, tanpa baris status, dan tanpa id tidak masuk', () {
      final semua = [
        _analisa('AAAA', '2026-11-20', id: '1'),
        _analisa('BBBB', '2026-11-20', id: '2'),
        _analisa('CCCC', '2026-11-20', id: '3'),
        _analisa('DDDD', '2026-11-20'),
        _analisa('EEEE', '2026-11-20', id: '5'),
      ];
      final status = petaStatusPerId([
        _status('1', StatusSentuh.menungguEntry),
        _status('2', StatusSentuh.entryTersentuh),
        _status('3', StatusSentuh.kedaluwarsa),
        _status('5', StatusSentuh.tidakDikenal),
      ]);
      final antrean = susunAntrean(semua, status);
      expect([for (final a in antrean) a.ticker], ['CCCC']);
    });
  });

  group('kalimat antrean', () {
    final tanggal = DateTime.utc(2026, 12, 2);

    test('memuat semua kode (urut, tanpa kembar) dan tanggal baru', () {
      final t = bangunKalimatAntrean(['mmix', 'BBCA', 'MMIX', 'cuan'], tanggal);
      expect(t, contains('untuk BBCA, CUAN, MMIX dari data zyStock'));
      expect(t, contains('per penutupan 2 Des 2026'));
      expect(t, contains('tanggal baru, jangan menimpa yang lama'));
      expect(t, contains('arah (naik, sideways, atau turun)'));
      expect(t, contains('syarat batal'));
      expect(t, contains('Simpan hasilnya ke $targetSimpanSwing'));
      expect(t, contains(rincianSimpanSwing));
    });

    test('antrean kosong menghasilkan teks kosong', () {
      expect(bangunKalimatAntrean(const [], tanggal), '');
    });
  });

  group('statusSwing (footer)', () {
    // Selasa 1 Des 2026 21:30 WIB = 14:30 UTC; acuan Rabu 2 Des 2026.
    final acuan = DateTime.utc(2026, 12, 2);

    test('kosong bila tabel terbaca tanpa baris', () {
      final s = statusSwing(
        adaBaris: false,
        dievaluasiTerakhir: null,
        acuan: acuan,
      );
      expect(s.status, FreshnessStatus.kosong);
    });

    test('segar bila evaluasi mencakup hari bursa terakhir', () {
      final s = statusSwing(
        adaBaris: true,
        dievaluasiTerakhir: DateTime.utc(2026, 12, 2, 13, 30),
        acuan: acuan,
      );
      expect(s.status, FreshnessStatus.segar);
      expect(s.keterangan, 'dievaluasi 2 Des');
    });

    test('sebagian bila tertinggal satu hari bursa, basi bila lebih', () {
      final satu = statusSwing(
        adaBaris: true,
        dievaluasiTerakhir: DateTime.utc(2026, 12, 1, 13, 30),
        acuan: acuan,
      );
      expect(satu.status, FreshnessStatus.sebagian);
      expect(satu.keterangan, contains('tertinggal 1 hari bursa'));
      final dua = statusSwing(
        adaBaris: true,
        dievaluasiTerakhir: DateTime.utc(2026, 11, 30, 13, 30),
        acuan: acuan,
      );
      expect(dua.status, FreshnessStatus.basi);
      expect(dua.keterangan, contains('tertinggal 2 hari bursa'));
    });

    test('acuan belum ada: sebagian, bukan segar', () {
      final s = statusSwing(
        adaBaris: true,
        dievaluasiTerakhir: DateTime.utc(2026, 12, 2, 13, 30),
        acuan: null,
      );
      expect(s.status, FreshnessStatus.sebagian);
    });
  });
}
