import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/ringkasan_malam.dart';
import 'package:zystock/core/seluler/teks_ringkasan.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/swing/status_sentuh.dart';

final jumat = DateTime.utc(2026, 12, 4);
final disusun = DateTime.utc(2026, 12, 4, 15);

const segar = KesegaranRingkasan(
  harga: FreshnessStatus.segar,
  ihsgMasuk: true,
  statusSwing: FreshnessStatus.segar,
  brokerMasuk: 2,
  brokerTotal: 2,
);

const basi = KesegaranRingkasan(
  harga: FreshnessStatus.basi,
  ihsgMasuk: false,
  statusSwing: FreshnessStatus.basi,
  brokerMasuk: 0,
  brokerTotal: 2,
);

final semuaBagian = BagianRingkasan.values.toSet();

({RingkasanMalam ringkasan, KeadaanMalam keadaan}) susun({
  List<AnalisaPantau> analisa = const [],
  List<SahamPantau> saham = const [],
  KesegaranRingkasan kesegaran = segar,
  KeadaanMalam? sebelum = const KeadaanMalam(),
  Set<String> dibisukan = const {},
  Set<BagianRingkasan>? aktif,
}) => susunRingkasan(
  tanggal: jumat,
  disusunPada: disusun,
  analisa: analisa,
  saham: saham,
  kesegaran: kesegaran,
  aktif: aktif ?? semuaBagian,
  dibisukan: dibisukan,
  sebelum: sebelum,
);

AnalisaPantau analisa(
  String id,
  String kode,
  StatusSentuh? status, {
  bool mendekati = false,
  double? tutup,
  int? bar,
  bool digantikan = false,
  bool tp1Sudah = false,
}) => AnalisaPantau(
  id: id,
  kode: kode,
  status: status,
  mendekati: mendekati,
  tutup: tutup,
  zonaBawah: 9000,
  zonaAtas: 9100,
  sl: 8800,
  tp1: 9400,
  tp2: 9700,
  tp1SudahTersentuh: tp1Sudah,
  barSetelahAcuan: bar,
  digantikan: digantikan,
);

void main() {
  group('status level', () {
    const sebelum = KeadaanMalam(
      status: {'1': 'menunggu_entry', '2': 'entry_tersentuh'},
      idAnalisa: {'1', '2'},
    );

    test('hanya yang berubah, dengan tanda perlu keputusan', () {
      final r = susun(
        sebelum: sebelum,
        analisa: [
          analisa('1', 'MMIX', StatusSentuh.batalSebelumEntry),
          analisa('2', 'COCO', StatusSentuh.entryTersentuh),
        ],
      ).ringkasan;
      final berubah = r.bagian[BagianRingkasan.status]!;
      expect(berubah.single.kode, 'MMIX');
      expect(berubah.single.dari, StatusSentuh.menungguEntry);
      expect(berubah.single.ke, StatusSentuh.batalSebelumEntry);
      expect(berubah.single.perluKeputusan, isTrue);
      expect(r.jumlahPerluKeputusan, 1);
      expect(r.jumlahHal, 1);
    });

    test('ringkasan pertama: perubahan "-", bukan 0', () {
      final r = susun(
        sebelum: null,
        analisa: [analisa('1', 'MMIX', StatusSentuh.tp1Tersentuh)],
      ).ringkasan;
      expect(r.bagian[BagianRingkasan.status], isNull);
      expect(r.jumlahPerluKeputusan, 1);
      expect(judulRingkasan(r), 'Ringkasan pertama');
    });

    test('yang digantikan dan dibisukan tidak muncul', () {
      final hasil = susun(
        sebelum: sebelum,
        dibisukan: {'MMIX'},
        analisa: [
          analisa('1', 'MMIX', StatusSentuh.slTersentuh),
          analisa('2', 'COCO', StatusSentuh.slTersentuh, digantikan: true),
        ],
      );
      expect(hasil.ringkasan.bagian[BagianRingkasan.status], isEmpty);
      expect(hasil.ringkasan.jumlahPerluKeputusan, 0);
      // Catatan tetap diperbarui supaya tidak membanjir saat dibunyikan lagi.
      expect(hasil.keadaan.status['1'], 'sl_tersentuh');
    });

    test('data basi: "-" dan catatan lama dipertahankan', () {
      final hasil = susun(
        sebelum: sebelum,
        kesegaran: basi,
        analisa: [analisa('1', 'MMIX', StatusSentuh.slTersentuh)],
      );
      final r = hasil.ringkasan;
      expect(r.bagian[BagianRingkasan.status], isNull);
      expect(r.bagian[BagianRingkasan.mendekati], isNull);
      expect(r.jumlahPerluKeputusan, isNull);
      expect(hasil.keadaan.status['1'], 'menunggu_entry');
      expect(judulRingkasan(r), 'Data Jum, 4 Des belum masuk');
      expect(
        teksNotifikasi(r).singkat,
        'Data Jum, 4 Des belum lengkap: harga, status swing, broker',
      );
    });
  });

  group('mendekati level', () {
    test('memakai tanda server; jarak hanya untuk ditulis', () {
      final r = susun(
        analisa: [
          analisa(
            '1',
            'BBCA',
            StatusSentuh.entryTersentuh,
            mendekati: true,
            tutup: 9250,
          ),
          // Dekat secara angka tetapi server tidak menandai: tidak ikut.
          analisa('2', 'BMRI', StatusSentuh.entryTersentuh, tutup: 9399),
        ],
      ).ringkasan;
      final dekat = r.bagian[BagianRingkasan.mendekati]!;
      expect(dekat.single.kode, 'BBCA');
      expect(
        kalimatMendekati(dekat.single),
        '9.250, tinggal 1,6% ke TP1 9.400',
      );
    });

    test('sesudah TP1 targetnya TP2; tanpa harga tidak menebak jarak', () {
      final r = susun(
        analisa: [
          analisa(
            '1',
            'BBCA',
            StatusSentuh.tp1Tersentuh,
            mendekati: true,
            tutup: 9600,
            tp1Sudah: true,
          ),
          analisa('2', 'BMRI', StatusSentuh.entryTersentuh, mendekati: true),
        ],
      ).ringkasan;
      final dekat = r.bagian[BagianRingkasan.mendekati]!;
      expect(dekat.first.level, 'TP2');
      expect(kalimatMendekati(dekat.last), 'mendekati level');
    });
  });

  test('akan kedaluwarsa: tepat 9 bar sesudah acuan dan masih menunggu', () {
    final r = susun(
      analisa: [
        analisa('1', 'AAAA', StatusSentuh.menungguEntry, bar: 8),
        analisa('2', 'BBBB', StatusSentuh.menungguEntry, bar: 9),
        analisa('3', 'CCCC', StatusSentuh.entryTersentuh, bar: 9),
        analisa('4', 'DDDD', StatusSentuh.menungguEntry),
      ],
    ).ringkasan;
    expect(r.bagian[BagianRingkasan.kedaluwarsaBesok]!.map((b) => b.kode), [
      'BBBB',
    ]);
  });

  group('BIG, RITEL, dan perhatian', () {
    const sebelum = KeadaanMalam(
      big: {'MMIX': ArahKelompok.tidak, 'COCO': ArahKelompok.akum},
      ritel: {'MMIX': ArahKelompok.dist},
      perhatian: {
        'MMIX': {JenisPerhatianBaru.stochAtas},
        'COCO': {},
      },
    );
    const mmix = SahamPantau(
      kode: 'MMIX',
      adaB: true,
      angkaTerbaru: true,
      brokerMasuk: true,
      big: ArahKelompok.dist,
      ritel: ArahKelompok.dist,
      perhatian: {JenisPerhatianBaru.stochAtas, JenisPerhatianBaru.naik4},
    );

    test('hanya saat berubah menjadi konsisten', () {
      final r = susun(sebelum: sebelum, saham: const [mmix]).ringkasan;
      final broker = r.bagian[BagianRingkasan.bigRitel]!;
      expect(broker.single.kelompok, 'BIG');
      expect(kalimatBroker(broker.single), 'BIG kini konsisten distribusi');
      expect(
        r.bagian[BagianRingkasan.perhatian]!.single.perhatian,
        JenisPerhatianBaru.naik4,
      );
    });

    test('broker belum masuk: catatan lama dipertahankan', () {
      final hasil = susun(
        sebelum: sebelum,
        saham: const [
          SahamPantau(kode: 'COCO', adaB: true, angkaTerbaru: true),
        ],
      );
      expect(hasil.ringkasan.bagian[BagianRingkasan.bigRitel], isNull);
      expect(hasil.keadaan.big['COCO'], ArahKelompok.akum);
    });

    test('saham yang baru dipantau tidak dianggap berubah', () {
      final r = susun(
        sebelum: const KeadaanMalam(),
        saham: const [mmix],
      ).ringkasan;
      expect(r.bagian[BagianRingkasan.bigRitel], isEmpty);
      expect(r.bagian[BagianRingkasan.perhatian], isEmpty);
    });

    test('bukan saham B tidak ikut BIG dan RITEL', () {
      const bukanB = SahamPantau(
        kode: 'MMIX',
        angkaTerbaru: true,
        brokerMasuk: true,
        big: ArahKelompok.akum,
      );
      // Tanpa saham B bagian ini tidak berlaku: "-", bukan 0.
      expect(
        susun(
          sebelum: sebelum,
          saham: const [bukanB],
        ).ringkasan.bagian[BagianRingkasan.bigRitel],
        isNull,
      );
      expect(
        susun(
          sebelum: sebelum,
          saham: const [
            bukanB,
            SahamPantau(
              kode: 'BBCA',
              adaB: true,
              angkaTerbaru: true,
              brokerMasuk: true,
            ),
          ],
        ).ringkasan.bagian[BagianRingkasan.bigRitel],
        isEmpty,
      );
    });
  });

  group('teks', () {
    test('saklar status mati: tidak mengklaim "tidak ada perubahan"', () {
      final r = susun(aktif: {...semuaBagian}..remove(BagianRingkasan.status))
          .ringkasan;
      expect(judulRingkasan(r), 'Tidak ada hal baru');
    });

    test('ringkasan pertama yang basi tetap mencatat garis dasar', () {
      final lama = [analisa('1', 'MMIX', StatusSentuh.slTersentuh)];
      final pertama = susun(sebelum: null, kesegaran: basi, analisa: lama);
      final kedua = susun(sebelum: pertama.keadaan, analisa: lama).ringkasan;
      expect(kedua.bagian[BagianRingkasan.status], isEmpty);
    });

    test('umur bar tidak diketahui: kedaluwarsa ditulis "-", bukan 0', () {
      final r = susun(
        analisa: [analisa('1', 'MMIX', StatusSentuh.menungguEntry)],
      ).ringkasan;
      expect(r.bagian[BagianRingkasan.kedaluwarsaBesok], isNull);
    });

    test('tanpa perubahan tetap ada ringkasan', () {
      final r = susun().ringkasan;
      expect(judulRingkasan(r), 'Tidak ada perubahan status');
      final t = teksNotifikasi(r);
      expect(t.judul, 'Ringkasan malam: tidak ada perubahan status');
      expect(
        t.singkat,
        'Tidak ada perubahan status; data harga segar (data Jum, 4 Des)',
      );
      expect(t.panjang, contains('Dari bar harian, data Jum, 4 Des.'));
      expect(t.panjang, isNot(contains('hari ini')));
    });

    test('baris singkat menyebut saham', () {
      final r = susun(
        sebelum: const KeadaanMalam(idAnalisa: {'1', '2'}),
        analisa: [
          analisa('1', 'MMIX', StatusSentuh.batalSebelumEntry),
          analisa(
            '2',
            'BBCA',
            StatusSentuh.entryTersentuh,
            mendekati: true,
            tutup: 9250,
          ),
        ],
      ).ringkasan;
      expect(judulRingkasan(r), '3 hal perlu dilihat');
      expect(
        teksNotifikasi(r).singkat,
        'MMIX batal, BBCA masuk zona entry, BBCA 1,6% ke TP1',
      );
    });

    test('status level yang berubah muncul di baris singkat', () {
      final r = susun(
        sebelum: const KeadaanMalam(
          status: {'1': 'menunggu_entry'},
          idAnalisa: {'1'},
        ),
        analisa: [analisa('1', 'MMIX', StatusSentuh.batalSebelumEntry)],
      ).ringkasan;
      expect(teksNotifikasi(r).singkat, 'MMIX batal');
    });

    test('hanya perhatian: baris singkat menyebut saham, sekali saja', () {
      final r = susun(
        sebelum: const KeadaanMalam(perhatian: {'MMIX': {}}),
        saham: const [
          SahamPantau(
            kode: 'MMIX',
            angkaTerbaru: true,
            perhatian: {JenisPerhatianBaru.stochAtas, JenisPerhatianBaru.naik4},
          ),
        ],
      ).ringkasan;
      final t = teksNotifikasi(r);

      // Dua jenis perhatian pada satu saham tetap satu hal.
      expect(judulRingkasan(r), '1 hal perlu dilihat');
      expect(t.singkat, 'MMIX perhatian baru');
      // Teks lengkap tetap memakai rincian, tanpa baris pendek tambahan.
      expect(
        t.panjang,
        startsWith(
          'MMIX: ${JenisPerhatianBaru.stochAtas.teks}\n'
          'MMIX: ${JenisPerhatianBaru.naik4.teks}\n',
        ),
      );
      expect(t.panjang, isNot(contains('perhatian baru')));
    });

    test('baris singkat tetap tiga potongan, soal level lebih dulu', () {
      final r = susun(
        sebelum: const KeadaanMalam(
          status: {'1': 'menunggu_entry', '2': 'menunggu_entry'},
          idAnalisa: {'1', '2'},
          perhatian: {'CUAN': {}, 'COCO': {}},
        ),
        analisa: [
          analisa('1', 'MMIX', StatusSentuh.batalSebelumEntry),
          analisa('2', 'BBCA', StatusSentuh.entryTersentuh),
        ],
        saham: const [
          SahamPantau(
            kode: 'CUAN',
            angkaTerbaru: true,
            perhatian: {JenisPerhatianBaru.naik4},
          ),
          SahamPantau(
            kode: 'COCO',
            angkaTerbaru: true,
            perhatian: {JenisPerhatianBaru.turun4},
          ),
        ],
      ).ringkasan;
      final t = teksNotifikasi(r);

      expect(judulRingkasan(r), '4 hal perlu dilihat');
      expect(
        t.singkat,
        'MMIX batal, BBCA masuk zona entry, CUAN perhatian baru',
      );
      expect(t.panjang, isNot(contains('lainnya')));
    });

    test('saklar status mati: perhatian tetap dihitung di judul', () {
      final r = susun(
        aktif: {...semuaBagian}..remove(BagianRingkasan.status),
        sebelum: const KeadaanMalam(perhatian: {'CUAN': {}}),
        saham: const [
          SahamPantau(
            kode: 'CUAN',
            angkaTerbaru: true,
            perhatian: {JenisPerhatianBaru.stochAtas},
          ),
        ],
      ).ringkasan;
      final t = teksNotifikasi(r);
      expect(t.judul, 'Ringkasan malam: 1 hal perlu dilihat');
      expect(t.singkat, 'CUAN perhatian baru');
    });

    test('saklar mati: bagian tidak disimpan, kesegaran tidak ditulis', () {
      final r = susun(aktif: {BagianRingkasan.status}).ringkasan;
      expect(r.bagian.keys, [BagianRingkasan.status]);
      expect(r.tampilKesegaran, isFalse);
      expect(teksNotifikasi(r).panjang, isNot(contains('Data harga segar')));
    });
  });

  group('penyimpanan', () {
    test('ringkasan dan catatan selamat lewat JSON, "-" tetap "-"', () {
      final hasil = susun(
        sebelum: const KeadaanMalam(),
        saham: const [SahamPantau(kode: 'COCO', adaB: true)],
        analisa: [
          analisa(
            '1',
            'BBCA',
            StatusSentuh.entryTersentuh,
            mendekati: true,
            tutup: 9250,
          ),
        ],
      );
      final r = RingkasanMalam.dariJson(hasil.ringkasan.keJson())!;
      expect(r.keJson(), hasil.ringkasan.keJson());
      expect(r.bagian[BagianRingkasan.bigRitel], isNull);
      expect(r.bagian[BagianRingkasan.perhatian], isNull);
      expect(r.bagian[BagianRingkasan.kedaluwarsaBesok], isEmpty);
      final k = KeadaanMalam.dariJson(hasil.keadaan.keJson());
      expect(k.keJson(), hasil.keadaan.keJson());
    });

    test('menyimpan 10 terakhir, satu per tanggal', () {
      var daftar = <RingkasanMalam>[];
      for (var i = 1; i <= 12; i++) {
        daftar = tambahRiwayat(
          daftar,
          susunRingkasan(
            tanggal: DateTime.utc(2026, 11, i),
            disusunPada: disusun,
            analisa: const [],
            saham: const [],
            kesegaran: segar,
            aktif: semuaBagian,
          ).ringkasan,
        );
      }
      expect(daftar.length, 10);
      expect(daftar.first.tanggal, DateTime.utc(2026, 11, 12));
      daftar = tambahRiwayat(daftar, daftar.first);
      expect(daftar.length, 10);
    });
  });
}
