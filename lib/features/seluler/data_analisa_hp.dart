/// Data tab Analisa HP: pengelompokan daftar, antrean "perlu keputusan" (aturan
/// yang sama dengan desktop), dan hitungan satu analisa untuk Rincian. Tidak
/// ada status yang dihitung di sini; semuanya dari `swing_status`.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/swing/status_sentuh.dart';
import '../../core/swing/umur_analisa.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/models/swing_status.dart';
import '../swing/data_swing.dart';
import '../utama/chart/data_chart.dart';

/// Satu analisa di daftar atau riwayat.
class BarisAnalisaHp {
  /// Membuat baris.
  const BarisAnalisaHp({
    required this.analisa,
    required this.status,
    this.terbaru = true,
  });

  /// Analisanya.
  final SwingAnalisa analisa;

  /// Status sentuhan yang terlihat.
  final LihatStatusSwing status;

  /// Apakah ini analisa terbaru saham itu (yang dibuka di Rincian).
  final bool terbaru;

  /// Baris `swing_status`, bila ada.
  SwingStatus? get baris => switch (status) {
    StatusSwingAda(:final status) => status,
    _ => null,
  };
}

/// Isi segmen Analisa.
class DaftarAnalisaHp {
  /// Membuat daftar.
  const DaftarAnalisaHp({
    this.perlu = const [],
    this.berjalan = const [],
    this.lainnya = const [],
    this.saham = 0,
    this.statusTerbaca = true,
  });

  /// Perlu keputusan, satu per saham (aturan antrean desktop).
  final List<BarisAnalisaHp> perlu;

  /// Analisa terbaru yang masih menunggu entry atau sudah entry.
  final List<BarisAnalisaHp> berjalan;

  /// Analisa terbaru tanpa status yang bisa dipakai: belum dievaluasi, tidak
  /// dikenal, atau statusnya belum atau gagal dibaca.
  final List<BarisAnalisaHp> lainnya;

  /// Banyak saham yang punya analisa ("analisa aktif", USULAN: dihitung satu
  /// per saham, seperti angka di artboard 4).
  final int saham;

  /// Apakah `swing_status` sudah terbaca. Bila belum, jumlah yang bergantung
  /// pada status ditulis "-", bukan 0.
  final bool statusTerbaca;

  /// Banyak analisa yang ditandai server `mendekati_level`; null bila status
  /// belum terbaca. Tidak dihitung ulang dari harga.
  int? get mendekati => statusTerbaca
      ? [
          ...perlu,
          ...berjalan,
        ].where((b) => b.baris?.mendekatiLevel ?? false).length
      : null;
}

LihatStatusSwing _lihat(
  SwingAnalisa a,
  Map<String, SwingStatus>? peta,
  bool galat,
) {
  if (galat) return const StatusSwingGalat();
  if (peta == null) return const StatusSwingMemuat();
  final s = a.id == null ? null : peta[a.id];
  return s == null ? const StatusSwingBelum() : StatusSwingAda(s);
}

/// Mengelompokkan [semua] (terbaru dulu, dari `swingSemuaProvider`).
/// [status] null berarti belum terbaca; [galat] berarti gagal dibaca.
DaftarAnalisaHp susunDaftarAnalisa(
  List<SwingAnalisa> semua, {
  required List<SwingStatus>? status,
  bool galat = false,
}) {
  final peta = status == null || galat ? null : petaStatusPerId(status);
  final digantikan = <String>{for (final a in semua) ?a.menggantikanId};
  final terbaru = <String, SwingAnalisa>{};
  for (final a in semua) {
    if (a.id != null && digantikan.contains(a.id)) continue;
    terbaru.putIfAbsent(a.ticker, () => a);
  }

  BarisAnalisaHp baris(SwingAnalisa a) => BarisAnalisaHp(
    analisa: a,
    status: _lihat(a, peta, galat),
    terbaru: identical(terbaru[a.ticker], a),
  );

  final perlu = <String, BarisAnalisaHp>{};
  if (peta != null) {
    for (final a in susunAntrean(semua, peta)) {
      perlu.putIfAbsent(a.ticker, () => baris(a));
    }
  }
  final berjalan = <BarisAnalisaHp>[];
  final lainnya = <BarisAnalisaHp>[];
  for (final a in terbaru.values) {
    final b = baris(a);
    final s = b.baris?.status;
    if (s == StatusSentuh.menungguEntry || s == StatusSentuh.entryTersentuh) {
      berjalan.add(b);
    } else if (s == null || s == StatusSentuh.tidakDikenal) {
      lainnya.add(b);
    }
    // Status lain menuntut keputusan dan sudah ada di antrean (atau tidak
    // punya id, sehingga tidak bisa dipasangkan dengan status).
  }
  return DaftarAnalisaHp(
    perlu: perlu.values.toList(),
    berjalan: berjalan,
    lainnya: lainnya,
    saham: terbaru.length,
    statusTerbaca: peta != null,
  );
}

/// Daftar segmen Analisa dari data yang sudah ada.
final daftarAnalisaHpProvider = Provider<AsyncValue<DaftarAnalisaHp>>((ref) {
  final status = ref.watch(swingStatusDasarProvider);
  return ref
      .watch(swingSemuaProvider)
      .whenData(
        (semua) => susunDaftarAnalisa(
          semua,
          status: status.value,
          galat: status.hasError,
        ),
      );
});

/// Semua analisa satu saham, terbaru dulu, dengan statusnya (riwayat Rincian).
final riwayatAnalisaHpProvider = Provider.family<List<BarisAnalisaHp>, String>((
  ref,
  kode,
) {
  final semua = ref.watch(swingSemuaProvider).value ?? const [];
  final status = ref.watch(swingStatusDasarProvider);
  final peta = status.value == null || status.hasError
      ? null
      : petaStatusPerId(status.value!);
  final hasil = <BarisAnalisaHp>[];
  for (final a in semua) {
    if (a.ticker != kode) continue;
    hasil.add(
      BarisAnalisaHp(
        analisa: a,
        status: _lihat(a, peta, status.hasError),
        terbaru: hasil.isEmpty,
      ),
    );
  }
  return hasil;
});

/// Umur analisa dari bar yang sama dengan chart; null bila harga acuan tidak
/// diketahui.
UmurAnalisa? umurDari(DataChart? data, SwingAnalisa a) =>
    data == null || data.kosong
    ? null
    : hitungUmurAnalisa(
        tanggalAnalisa: a.tanggal,
        bar: [
          for (final b in data.bar)
            if (b.close != null) (tanggal: b.tradeDate, close: b.close!),
        ],
      );

/// Harga tutup terakhir, null bila tidak ada.
double? tutupDari(DataChart? data) =>
    data == null || data.kosong ? null : data.bar.last.close;

/// Jumlah analisa yang perlu keputusan untuk badge tab Analisa (UX1d).
/// Memakai daftar yang sama dengan bagian "Perlu keputusan" di tab itu (satu
/// per saham), jadi angkanya selalu cocok dengan isi tab. Null selama belum
/// terbaca atau status swing gagal dibaca: tanpa badge, bukan 0.
final lencanaAnalisaProvider = Provider<int?>((ref) {
  final daftar = ref.watch(daftarAnalisaHpProvider).value;
  if (daftar == null || !daftar.statusTerbaca) return null;
  return daftar.perlu.length;
});
