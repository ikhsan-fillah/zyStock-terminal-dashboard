/// Ringkasan contoh untuk mode sample (mengikuti artboard 9). Angka karangan
/// dan selalu diberi penanda "Data contoh" di layar.
library;

import '../../core/seluler/ringkasan_malam.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/status_sentuh.dart';

const KesegaranRingkasan _segar = KesegaranRingkasan(
  harga: FreshnessStatus.segar,
  ihsgMasuk: true,
  statusSwing: FreshnessStatus.segar,
  brokerMasuk: 7,
  brokerTotal: 10,
);

RingkasanMalam _kosong(DateTime tanggal) => RingkasanMalam(
  tanggal: tanggal,
  disusunPada: tanggal.add(const Duration(hours: 15)),
  bagian: const {
    BagianRingkasan.status: [],
    BagianRingkasan.mendekati: [],
    BagianRingkasan.bigRitel: [],
    BagianRingkasan.kedaluwarsaBesok: [],
    BagianRingkasan.perhatian: [],
  },
  jumlahPerluKeputusan: 0,
  kesegaran: _segar,
);

/// Lima ringkasan contoh, terbaru dulu.
final List<RingkasanMalam> ringkasanContoh = [
  RingkasanMalam(
    tanggal: DateTime.utc(2026, 12, 4),
    disusunPada: DateTime.utc(2026, 12, 4, 15),
    bagian: const {
      BagianRingkasan.status: [
        ButirRingkasan(
          kode: 'MMIX',
          dari: StatusSentuh.menungguEntry,
          ke: StatusSentuh.batalSebelumEntry,
          perluKeputusan: true,
        ),
        ButirRingkasan(
          kode: 'COCO',
          dari: StatusSentuh.menungguEntry,
          ke: StatusSentuh.terlewat,
          perluKeputusan: true,
        ),
      ],
      BagianRingkasan.mendekati: [
        ButirRingkasan(
          kode: 'BBCA',
          ke: StatusSentuh.entryTersentuh,
          tutup: 9250,
          persen: 1.62,
          level: 'TP1',
          nilaiLevel: 9400,
        ),
      ],
      BagianRingkasan.bigRitel: [
        ButirRingkasan(kode: 'MMIX', kelompok: 'BIG', arah: ArahKelompok.dist),
      ],
      BagianRingkasan.kedaluwarsaBesok: [],
      BagianRingkasan.perhatian: [],
    },
    jumlahPerluKeputusan: 2,
    kesegaran: _segar,
  ),
  _kosong(DateTime.utc(2026, 12, 3)),
  _kosong(DateTime.utc(2026, 12, 2)),
  _kosong(DateTime.utc(2026, 12, 1)),
  _kosong(DateTime.utc(2026, 11, 30)),
];
