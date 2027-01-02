/// Merangkai data saham yang sedang dibahas menjadi teks untuk chat (CH8).
///
/// Sumbernya repositori dan provider yang sudah dipakai panel lain. Satu sumber
/// yang gagal ditulis "-" dengan statusnya; tidak menggagalkan chat.
library;

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/jam.dart';
import '../../core/chat/konstanta_chat.dart';
import '../../core/chat/penyusun_data_chat.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/analisa_b/penyusun_prompt.dart';
import '../../core/swing/analisa_b/tanggal_acuan.dart';
import '../../core/teknikal/tren_pasar.dart';
import '../../data/models/broker_models.dart';
import '../../data/models/price_bar.dart';
import '../../data/repositories/providers.dart';
import '../swing/analisa_b/data_pendukung_analisa_b.dart';
import '../swing/analisa_b/pemetaan_data_analisa_b.dart';
import '../utama/chart/data_chart.dart';
import '../utama/chart/level_tampil.dart';
import '../utama/chart/scene_chart.dart' show srJendelaChart;

/// Status satu sumber data, untuk ditampilkan (aturan e).
class SumberDataChat {
  /// Membuat status.
  const SumberDataChat(this.nama, this.status, {this.keterangan});

  /// Nama tampilan.
  final String nama;

  /// Status.
  final FreshnessStatus status;

  /// Penjelasan pendek, mis. "gagal dibaca".
  final String? keterangan;
}

/// Data satu saham (atau IHSG) yang siap dikirim.
class KonteksChat {
  /// Membuat konteks.
  const KonteksChat({
    required this.kode,
    required this.data,
    required this.sumber,
    this.basi = false,
  });

  /// Kode saham atau `^JKSE`.
  final String kode;

  /// Teks data.
  final DataChatTersusun data;

  /// Status tiap sumber.
  final List<SumberDataChat> sumber;

  /// CH8: data harga bukan yang terbaru.
  final bool basi;
}

/// Penyusun konteks; tes menimpanya.
final penyusunKonteksChatProvider =
    Provider<Future<KonteksChat> Function(String kode)>(
      (ref) =>
          (kode) => susunKonteksChat(ref, kode),
    );

const String _gagal = 'gagal dibaca';

/// Menyusun konteks [kode] dari data terbaru.
Future<KonteksChat> susunKonteksChat(Ref ref, String kode) async {
  final harga = ref.read(hargaRepositoryProvider);
  var bar = const <PriceBar>[];
  var hargaGagal = false;
  try {
    bar = await harga.bar(kode, jumlah: jumlahBarAmbilAnalisaB);
  } on Object {
    hargaGagal = true;
  }
  DateTime? refDate;
  try {
    refDate = (await harga.kesegaran(kode))?.refDate;
  } on Object {
    // Tanpa ref_date, basi diputuskan dari jam.
  }
  final barB = petaBarKeBarB(bar);
  // Aturan basi sama dengan analisa B, tetapi tanpa syarat jumlah bar, dan
  // data basi tetap boleh ditanya.
  final acuan = tentukanTanggalAcuan(
    tanggalBar: [for (final b in barB) b.tanggal],
    sekarang: ref.read(sumberJamProvider)(),
    refDate: refDate,
    refTerpercaya: refDate != null,
    minimumBar: 1,
  );
  final basi =
      acuan is TanggalAcuanDitolak && acuan.alasan == AlasanTolakAcuan.basi;
  final tanggal = barB.isEmpty
      ? null
      : barB.map((b) => b.tanggal).reduce((a, b) => a.isAfter(b) ? a : b);
  final sumber = <SumberDataChat>[
    tanggal == null
        ? SumberDataChat(
            'Harga',
            FreshnessStatus.kosong,
            keterangan: hargaGagal ? _gagal : null,
          )
        : SumberDataChat(
            'Harga',
            basi ? FreshnessStatus.basi : FreshnessStatus.segar,
          ),
  ];
  const berita = SumberDataChat(
    'Berita',
    FreshnessStatus.dimatikan,
    keterangan: 'tidak ikut ke chat',
  );

  if (isIndeks(kode)) {
    final arah = tanggal == null ? null : await _arah(ref, tanggal);
    return KonteksChat(
      kode: kode,
      basi: basi,
      data: susunDataIhsgChat(DataIhsgChat(bar: barB, basi: basi, arah: arah)),
      sumber: [
        ...sumber,
        SumberDataChat(
          'Arah',
          arah == null
              ? FreshnessStatus.kosong
              : arah.terisi < arah.total
              ? FreshnessStatus.sebagian
              : FreshnessStatus.segar,
        ),
        berita,
      ],
    );
  }

  PrediksiMlB? ml;
  RingkasanBrokerB? broker;
  BrokerRingkasan? batch;
  var mlGagal = false;
  var brokerGagal = false;
  if (tanggal != null) {
    try {
      ml = await bacaMlAnalisaB(ref, kode, tanggal);
    } on Object {
      mlGagal = true;
    }
    try {
      final b = await bacaBrokerDanBatchB(ref, kode, tanggal);
      broker = b.ringkasan;
      batch = b.batch;
    } on Object {
      brokerGagal = true;
    }
  }

  return KonteksChat(
    kode: kode,
    basi: basi,
    data: susunDataSahamChat(
      DataSahamChat(
        kode: kode,
        bar: barB,
        basi: basi,
        level: _level(ref, kode, bar, tanggal),
        ml: ml,
        broker: broker,
        brokerTeratas: batch,
      ),
    ),
    sumber: [
      ...sumber,
      SumberDataChat(
        'Skor ML',
        ml == null ? FreshnessStatus.kosong : FreshnessStatus.segar,
        keterangan: mlGagal ? _gagal : null,
      ),
      SumberDataChat(
        'Broker',
        broker == null
            ? FreshnessStatus.kosong
            : broker.kualitas == 'perlu_cek'
            ? FreshnessStatus.sebagian
            : FreshnessStatus.segar,
        keterangan: brokerGagal ? _gagal : null,
      ),
      berita,
    ],
  );
}

/// CH8: jendela chart yang tampil (atau terakhir); bila belum pernah, 90 bar
/// terakhir (USULAN). Bila chartnya sudah tertinggal dari data, jumlah bar yang
/// sama dipakai pada data terbaru dengan aturan S/R yang sama.
LevelTampilChat? _level(
  Ref ref,
  String kode,
  List<PriceBar> bar,
  DateTime? tanggal,
) {
  if (tanggal == null) return null;
  final tampil = ref.read(levelTampilProvider)[kode];
  if (tampil != null && _samaHari(tampil.tanggalAkhir, tanggal)) {
    return LevelTampilChat(
      jumlahBar: tampil.jumlahBar,
      sr: tampil.sr,
      disembunyikan: tampil.disembunyikan,
    );
  }
  final data = DataChart.dari(kode, bar);
  if (data.kosong) return null;
  final jumlah = math.min(
    tampil?.jumlahBar ?? jendelaLevelBawaanChat,
    data.jumlah,
  );
  return LevelTampilChat(
    jumlahBar: jumlah,
    sr: srJendelaChart(data, awal: data.jumlah - jumlah, jumlah: jumlah),
    disembunyikan: tampil?.disembunyikan ?? false,
  );
}

bool _samaHari(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Naik, turun, tetap saham yang dipantau pada [tanggal]. Baris bertanggal lain
/// dihitung sebagai belum ada data; bila tidak ada satu pun, null ("-").
Future<HitunganArah?> _arah(Ref ref, DateTime tanggal) async {
  try {
    final daftar = await ref.read(harianSahamRepositoryProvider).semua();
    final arah = hitungArahSaham([
      for (final b in daftar)
        if (b.tanggal != null && _samaHari(b.tanggal!, tanggal))
          b.ubahPct
        else
          null,
    ]);
    return arah.terisi == 0 ? null : arah;
  } on Object {
    return null;
  }
}
