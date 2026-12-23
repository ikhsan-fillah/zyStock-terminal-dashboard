import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/detail_saham.dart';
import 'package:zystock/core/seluler/ringkasan_malam.dart';
import 'package:zystock/core/swing/keputusan_swing.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/swing_repository_live.dart';
import 'package:zystock/data/seluler/codec_cache.dart';
import 'package:zystock/features/seluler/data_analisa_hp.dart';
import 'package:zystock/features/swing/data_swing.dart';

Map<String, dynamic> _baris(String id, String ticker, String status) => {
  'swing_id': id,
  'ticker': ticker,
  'tanggal_acuan': '2026-12-17',
  'status': status,
};

/// Baris COCO, angkanya dari data nyata 22 Des 2026.
const Map<String, dynamic> _coco = {
  'swing_id': 'coco',
  'keputusan': 'berisiko_turun',
  'level': 'tp2',
  'tanggal': '2026-12-22',
  'closing': 69,
  'persen': -5.48,
  'rasio_volume': 6.42,
  'selesai_tanggal': '2026-12-22',
};

const Map<String, dynamic> _pack = {
  'swing_id': 'pack',
  'keputusan': 'menunggu_konfirmasi',
  'level': 'sl',
  'tanggal': '2026-12-22',
  'closing': null,
  'persen': null,
  'rasio_volume': null,
  'selesai_tanggal': null,
};

SwingAnalisa _analisa(String id, String ticker) =>
    SwingAnalisa(id: id, ticker: ticker, tanggal: DateTime.utc(2026, 12, 17));

void main() {
  final status = SwingRepositoryLive.gabungKeputusan(
    [
      _baris('coco', 'COCO', 'tp2_tersentuh'),
      _baris('pack', 'PACK', 'sl_tersentuh'),
      _baris('ptro', 'PTRO', 'tp1_tersentuh'),
    ],
    [_coco, _pack],
  );

  test('label dipetakan dari teks database, tak dikenal jadi "-"', () {
    for (final l in LabelKeputusan.values) {
      if (l.teksDb != null) expect(LabelKeputusan.dariTeks(l.teksDb), l);
    }
    for (final t in [null, 'label_baru']) {
      expect(LabelKeputusan.dariTeks(t), LabelKeputusan.tidakDikenal);
    }
    expect(LabelKeputusan.tidakDikenal.nama, '-');
    expect(LabelKeputusan.berisikoTurun.nama, 'Berisiko turun');
  });

  test('keputusan ditempelkan per swing_id; tanpa baris tetap null', () {
    expect(status[0].keputusan!.label, LabelKeputusan.berisikoTurun);
    expect(status[0].selesai, isTrue);
    expect(status[0].perluKeputusan, isFalse);
    expect(status[1].selesai, isFalse);
    expect(status[1].perluKeputusan, isTrue);
    expect(status[2].keputusan, isNull);
    expect(status[2].perluKeputusan, isTrue);
  });

  test('tabel belum ada (tanpa baris): perilaku lama', () {
    final lama = SwingRepositoryLive.gabungKeputusan([
      _baris('coco', 'COCO', 'tp2_tersentuh'),
    ], const []);
    expect(lama.single.keputusan, isNull);
    expect(lama.single.perluKeputusan, isTrue);
  });

  test('antrean desktop dan daftar HP tidak memuat analisa yang selesai', () {
    final semua = [
      _analisa('coco', 'COCO'),
      _analisa('pack', 'PACK'),
      _analisa('ptro', 'PTRO'),
    ];
    final antrean = susunAntrean(semua, petaStatusPerId(status));
    expect([for (final a in antrean) a.ticker], ['PACK', 'PTRO']);
    final hp = susunDaftarAnalisa(semua, status: status);
    expect([for (final b in hp.perlu) b.analisa.ticker], ['PACK', 'PTRO']);
    expect(hp.berjalan, isEmpty);
    expect(hp.lainnya, isEmpty);
    expect(hp.saham, 3);
  });

  test('cache HP menyimpan keputusan bolak-balik', () {
    for (final s in status) {
      final json = statusSwingKeJson(s);
      expect(statusSwingKeJson(SwingStatus.dariJson(json)), json);
    }
    final balik = SwingStatus.dariJson(statusSwingKeJson(status[0]));
    expect(balik.selesai, isTrue);
    expect(balik.keputusan!.rasioVolume, 6.42);
  });

  group('batas 3 hari bursa (PUTUSAN 23 Des 2026)', () {
    SwingStatus s(String status, String dinilai, Map<String, dynamic> lain) =>
        SwingStatus.dariJson({
          ..._baris('x', 'XXXX', status),
          'dievaluasi_pada': '${dinilai}T14:30:00Z',
          ...lain,
        });

    test('24 dan 25 Des libur bursa: hari ketiga adalah 29 Des', () {
      for (final (tgl, hari, perlu) in [
        ('2026-12-22', 0, true),
        ('2026-12-23', 1, true),
        ('2026-12-25', 1, true),
        ('2026-12-28', 2, true),
        ('2026-12-29', 3, false),
        ('2026-12-30', 4, false),
      ]) {
        final x = s('tp1_tersentuh', tgl, {
          'tp1_tanggal': '2026-12-22',
          // Sesudah TP1 bar_terakhir ikut maju; tidak boleh dipakai.
          'bar_terakhir': tgl,
        });
        expect(x.hariMenungguKeputusan, hari, reason: tgl);
        expect(x.perluKeputusan, perlu, reason: tgl);
        expect(x.selesai, isFalse);
      }
    });

    test('status yang berhenti memakai bar terakhirnya', () {
      final x = s('batal_sebelum_entry', '2026-12-22', {
        'bar_terakhir': '2026-11-30',
      });
      expect(x.lewatBatasKeputusan, isTrue);
      expect(x.perluKeputusan, isFalse);
    });

    test('label baru memulai hitungan dari awal', () {
      final x = s('sl_tersentuh', '2026-12-23', {
        'bar_terakhir': '2026-12-15',
        SwingStatus.kunciKeputusan: {
          'keputusan': 'pulih_sementara',
          'level': 'sl',
          'tanggal': '2026-12-22',
        },
      });
      expect(x.hariMenungguKeputusan, 1);
      expect(x.perluKeputusan, isTrue);
    });

    test('tanggal tidak diketahui: tidak pernah dikeluarkan', () {
      expect(s('kedaluwarsa', '2026-12-22', const {}).perluKeputusan, isTrue);
      expect(status[2].hariMenungguKeputusan, isNull);
      expect(status[2].perluKeputusan, isTrue);
    });

    test('masih berjalan: tidak ada hitungan', () {
      final x = s('entry_tersentuh', '2026-12-22', {
        'bar_terakhir': '2026-12-01',
      });
      expect(x.hariMenungguKeputusan, isNull);
    });
  });

  group('kalimatKeputusan', () {
    test('memakai angka sebenarnya', () {
      expect(
        kalimatKeputusan(status[0].keputusan!),
        'Closing turun 5,5% pada 22 Des dibanding hari TP2 tersentuh, volume '
        '6,4x rata-rata. Tekanan jualnya besar. Analisa selesai.',
      );
      expect(
        kalimatKeputusan(status[1].keputusan!),
        'SL tersentuh 22 Des; closing berikutnya belum ada.',
      );
    });

    test('naik, tetap, dan data yang tidak ada', () {
      String k(LabelKeputusan l, double? persen, double? rasio) =>
          kalimatKeputusan(
            KeputusanSwing(
              label: l,
              level: 'sl',
              tanggal: DateTime.utc(2026, 12, 23),
              persen: persen,
              rasioVolume: rasio,
            ),
          );
      expect(
        k(LabelKeputusan.pulihSementara, 2.2, 0.9),
        'Closing naik 2,2% pada 23 Des dibanding hari SL tersentuh, volume '
        '0,9x rata-rata. Harga kembali di atas SL, belum tentu bertahan. '
        'Analisa lanjut.',
      );
      expect(k(LabelKeputusan.targetTercapai, 0, 1), contains('Closing tetap'));
      expect(
        k(LabelKeputusan.belumJelas, null, null),
        allOf(contains('berubah -'), contains('rata-rata -')),
      );
    });
  });

  test('strip Detail dan ringkasan malam ikut tanda keluar', () {
    AnalisaPantau a({required bool keluar}) => AnalisaPantau(
      id: 'coco',
      kode: 'COCO',
      status: StatusSentuh.tp2Tersentuh,
      keluarAntrean: keluar,
    );
    expect(keteranganStripSwing(a(keluar: false)), 'Perlu keputusan');
    expect(keteranganStripSwing(a(keluar: true)), '-');
  });
}
