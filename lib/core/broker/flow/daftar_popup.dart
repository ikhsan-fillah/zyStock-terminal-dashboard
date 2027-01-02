/// Broker flow: isi popup pilih broker (D3). Murni Dart. USULAN sesuai dokumen
/// implementasi-tab-broker bagian 5.6.
///
/// Filter Asing belum punya definisi broker asing (Q5), jadi nonaktif
/// (PUTUSAN 25 Nov 2026). `bandar` tidak masuk Big: tampil bertanda BELUM.
library;

import 'dart:math' as math;

import '../top5_kelompok.dart' show KelompokBroker;
import 'pilihan_flow.dart';
import 'seri_flow.dart';

/// Filter daftar broker.
enum FilterFlow {
  /// Semua broker, termasuk bagian Kelompok.
  semua('Semua'),

  /// Broker big player.
  big('Big'),

  /// Broker ritel.
  ritel('Ritel'),

  /// Broker asing (belum bisa dipakai).
  asing('Asing');

  const FilterFlow(this.label);

  /// Teks pil.
  final String label;

  /// Apakah filter bisa dipilih.
  bool get tersedia => this != FilterFlow.asing;
}

/// Satu baris popup.
class BarisPopup {
  /// Membuat baris.
  const BarisPopup({
    required this.kunci,
    required this.label,
    required this.tag,
    required this.net,
  });

  /// Kunci garis (`G:big`, `G:rit`, `B:<kode>`).
  final String kunci;

  /// Kode broker atau nama kelompok.
  final String label;

  /// `BIG`, `RITEL`, `BELUM`, atau `GRUP`.
  final String tag;

  /// Net rentang; null = tidak ada data.
  final double? net;
}

/// Isi popup, sudah disaring.
class DaftarPopup {
  /// Membuat daftar.
  const DaftarPopup({
    required this.kelompok,
    required this.akumulasi,
    required this.distribusi,
    required this.maksMutlak,
  });

  /// Baris Big player dan Ritel (hanya pada filter Semua).
  final List<BarisPopup> kelompok;

  /// Net beli, dari yang terbesar.
  final List<BarisPopup> akumulasi;

  /// Net jual, dari yang paling negatif.
  final List<BarisPopup> distribusi;

  /// Net broker mutlak terbesar pada rentang (skala batang), 0 bila tidak ada.
  final double maksMutlak;

  /// Banyak baris broker (tanpa kelompok).
  int get jumlahBroker => akumulasi.length + distribusi.length;

  /// Tidak ada baris sama sekali.
  bool get kosong => kelompok.isEmpty && jumlahBroker == 0;
}

/// Menyusun daftar popup dari [seri] dengan kata cari [cari] dan [filter].
/// Kata cari mencocokkan kode broker (sebagian, tanpa peduli huruf besar), nama
/// sekuritasnya bila ada di [nama] (USULAN), dan nama kelompok untuk baris
/// kelompok.
DaftarPopup daftarPopup(
  SeriBrokerFlow seri, {
  String cari = '',
  FilterFlow filter = FilterFlow.semua,
  Map<String, String> nama = const {},
}) {
  final q = cari.trim().toLowerCase();
  final p = peringkatFlow(seri);

  var maks = 0.0;
  for (final b in [...p.akumulasi, ...p.distribusi]) {
    maks = math.max(maks, b.net.abs());
  }

  bool lolos(String kode) {
    if (q.isNotEmpty &&
        !kode.toLowerCase().contains(q) &&
        !(nama[kode]?.toLowerCase().contains(q) ?? false)) {
      return false;
    }
    return switch (filter) {
      FilterFlow.semua => true,
      FilterFlow.big => seri.grup[kode] == KelompokBroker.big,
      FilterFlow.ritel => seri.grup[kode] == KelompokBroker.ritel,
      FilterFlow.asing => false,
    };
  }

  BarisPopup broker(NetBrokerRentang b) => BarisPopup(
    kunci: GarisFlow.kunciBroker(b.kode),
    label: b.kode,
    tag: (seri.grup[b.kode] ?? KelompokBroker.belum).label,
    net: b.net,
  );

  final kelompok = <BarisPopup>[
    if (filter == FilterFlow.semua)
      for (final (k, nama) in const [
        (KelompokBroker.big, 'Big player'),
        (KelompokBroker.ritel, 'Ritel'),
      ])
        if (q.isEmpty || nama.toLowerCase().contains(q))
          BarisPopup(
            kunci: GarisFlow.kunciKelompok(k),
            label: nama,
            tag: 'GRUP',
            net: netRentang(seri.netKelompok(k)),
          ),
  ];

  return DaftarPopup(
    kelompok: kelompok,
    akumulasi: [
      for (final b in p.akumulasi)
        if (lolos(b.kode)) broker(b),
    ],
    distribusi: [
      for (final b in p.distribusi)
        if (lolos(b.kode)) broker(b),
    ],
    maksMutlak: maks,
  );
}
