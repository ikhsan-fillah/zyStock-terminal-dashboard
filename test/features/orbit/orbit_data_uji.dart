import 'dart:math' as math;

import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/core/pemindai/sinyal.dart';

/// Sebelas sektor IDX-IC untuk uji.
const List<OrbitSektor> sektorUji = [
  OrbitSektor(id: 'A', nama: 'Energi', urut: 1),
  OrbitSektor(id: 'B', nama: 'Barang Baku', urut: 2),
  OrbitSektor(id: 'C', nama: 'Perindustrian', urut: 3),
  OrbitSektor(id: 'D', nama: 'Barang Konsumen Primer', urut: 4),
  OrbitSektor(id: 'E', nama: 'Barang Konsumen Non-Primer', urut: 5),
  OrbitSektor(id: 'F', nama: 'Kesehatan', urut: 6),
  OrbitSektor(id: 'G', nama: 'Keuangan', urut: 7),
  OrbitSektor(id: 'H', nama: 'Properti & Real Estat', urut: 8),
  OrbitSektor(id: 'I', nama: 'Teknologi', urut: 9),
  OrbitSektor(id: 'J', nama: 'Infrastruktur', urut: 10),
  OrbitSektor(id: 'K', nama: 'Transportasi & Logistik', urut: 11),
];

double _acak(int benih) {
  final x = math.sin(benih * 12.9898) * 43758.5453;
  return x - x.floorToDouble();
}

/// Kode empat huruf deterministik ke-[i].
String kodeUji(int i) {
  const h = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  return '${h[i % 26]}${h[(i ~/ 26) % 26]}${h[(i * 7) % 26]}${h[(i * 11 + 3) % 26]}';
}

/// Snapshot deterministik berisi [n] saham (seperti 100 saham sungguhan) dan
/// IHSG, 11 hari. [tanpaData] saham pertama tidak punya data hari ke-0.
OrbitSnapshot dataOrbitUji({int n = 100, int tanpaData = 0, DateTime? awal}) {
  final t0 = awal ?? DateTime.utc(2026, 11, 20);
  OrbitHari? hari(int benih, int k, {bool kosong = false}) {
    final tgl = t0.subtract(Duration(days: k + (k >= 5 ? 2 : 0)));
    if (kosong) {
      return OrbitHari(tanggal: tgl);
    }
    final vs20 = (_acak(benih * 3 + k) - 0.5) * 24;
    final ubah = (_acak(benih * 5 + k * 7) - 0.5) * 9;
    final vol = _acak(benih * 11 + k) * 3.2;
    final stoch = _acak(benih * 13 + k) * 100;
    final label = ubah > 1.5
        ? LabelSinyal.naik
        : (ubah < -1.5 ? LabelSinyal.turun : LabelSinyal.netral);
    final alasan = <String>[
      if (stoch > 95) 'stoch>95',
      if (stoch < 5) 'stoch<5',
      if (ubah.abs() >= 4) 'ubah>=4%',
      if (k == 0 && benih % 17 == 0) 'big_akum',
      if (k == 0 && benih % 19 == 0) 'big_dist',
    ].join('; ');
    return OrbitHari(
      tanggal: tgl,
      tutup: 1000 + benih * 10.0,
      ubahPct: ubah,
      ma20: 1000,
      ma50: 1000,
      vsMa20Pct: vs20,
      vsMa50Pct: vs20 * 0.6,
      stochK: stoch,
      stochD: stoch * 0.9,
      volRasio: vol,
      alasan: alasanDariServer(alasan, ubahPct: ubah),
      sinyal: SinyalSaham(
        label: label,
        skor: label == LabelSinyal.naik
            ? 4
            : (label == LabelSinyal.turun ? -4 : 0),
        maks: 6,
        adaBroker: false,
      ),
    );
  }

  final saham = <OrbitSaham>[
    for (var i = 0; i < n; i++)
      OrbitSaham(
        kode: kodeUji(i),
        adaB: i % 13 == 0,
        sektorId: sektorUji[i % sektorUji.length].id,
        kategori: i % 13 == 0
            ? KategoriBroker(
                big: KategoriKelompok.dariString('AAD'),
                ritel: KategoriKelompok.dariString('DDA'),
              )
            : null,
        hari: [
          for (var k = 0; k < jumlahHariOrbit; k++)
            hari(i + 1, k, kosong: i < tanpaData && k == 0),
        ],
      ),
  ]..sort((a, b) => a.kode.compareTo(b.kode));
  return OrbitSnapshot(
    matahari: OrbitSaham(
      kode: kodeIhsgOrbit,
      hari: [
        for (var k = 0; k < jumlahHariOrbit; k++)
          OrbitHari(
            tanggal: t0.subtract(Duration(days: k + (k >= 5 ? 2 : 0))),
            tutup: 7000 + k * 10.0,
            ubahPct: k.isEven ? -0.92 : 0.5,
            ma20: 7100,
            ma50: 7200,
            stochK: 71.6,
          ),
      ],
    ),
    saham: saham,
    sektor: sektorUji,
  );
}
