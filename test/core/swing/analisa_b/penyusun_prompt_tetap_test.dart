// Penjaga keluaran `susunPromptB`: harus sama PERSIS, huruf demi huruf, dengan
// rekaman di folder `acuan_prompt/`. Direkam 23 Des 2026 sebelum blok-blok
// teksnya dibuat publik untuk dipakai chat (D1).
//
// Rekam ulang HANYA bila prompt analisa B memang sengaja diubah:
//   TULIS_ACUAN=1 flutter test test/core/swing/analisa_b/penyusun_prompt_tetap_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/indikator_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/penyusun_prompt.dart';

import 'berkas_contoh.dart';

const _folder = 'test/core/swing/analisa_b/acuan_prompt';

Map<KelompokBrokerB, NetBrokerB> _net(double? beli, double? jual) => {
  KelompokBrokerB.bigPlayer: NetBrokerB(netBeliLot: beli, netJualLot: jual),
  KelompokBrokerB.ritel: const NetBrokerB(netBeliLot: 7700, netJualLot: 82200),
  KelompokBrokerB.belumDiklasifikasi: const NetBrokerB(),
};

DataPromptB _lengkap() {
  final bar = barDariPrompt('BBCA');
  final akhir = bar.last.tanggal;
  return DataPromptB(
    kode: 'bbca',
    bar: bar,
    ml: PrediksiMlB(
      modelVersion: 'ml-uji',
      tanggal: akhir,
      horizonHariBursa: 10,
      probUp: 0.2721,
      baseRate: 0.2722,
      sinyal: 'netral',
      jarakAtas: 0.0727,
      jarakBawah: 0.0678,
    ),
    broker: RingkasanBrokerB(
      tanggalMulai: akhir.subtract(const Duration(days: 6)),
      tanggalAkhir: akhir,
      semuaInvestor: _net(953328, 881000),
      asing: _net(1044588, 640353),
      kualitas: 'perlu_cek',
    ),
    denganGap: true,
  );
}

DataPromptB _tanpaPendukung() {
  final bar = barDariPrompt('COCO');
  return DataPromptB(
    kode: 'COCO',
    bar: bar,
    ml: PrediksiMlB(modelVersion: 'ml-uji', tanggal: bar.first.tanggal),
  );
}

DataPromptB _barPendek() {
  final semua = barDariPrompt('CBRE').sublist(0, 30);
  final a = semua.last;
  final bar = [
    ...semua.sublist(0, 29),
    BarHargaB(
      tanggal: a.tanggal,
      buka: a.buka,
      tinggi: a.tinggi,
      rendah: a.rendah,
      tutup: a.tutup,
      volumeLembar: null,
    ),
  ];
  return DataPromptB(
    kode: 'CBRE',
    bar: bar,
    broker: RingkasanBrokerB(
      tanggalMulai: a.tanggal.subtract(const Duration(days: 40)),
      tanggalAkhir: a.tanggal,
      semuaInvestor: _net(null, 0),
      asing: _net(0, 0),
    ),
  );
}

void main() {
  final kasus = <String, DataPromptB Function()>{
    'lengkap': _lengkap,
    'tanpa_pendukung': _tanpaPendukung,
    'bar_pendek': _barPendek,
  };
  for (final MapEntry(key: nama, value: data) in kasus.entries) {
    test('susunPromptB tetap sama persis: $nama', () {
      final berkas = File('$_folder/$nama.txt');
      final hasil = susunPromptB(data());
      if (Platform.environment['TULIS_ACUAN'] == '1') {
        Directory(_folder).createSync(recursive: true);
        berkas.writeAsStringSync(hasil);
      }
      expect(hasil, berkas.readAsStringSync().replaceAll('\r\n', '\n'));
    });
  }
}
