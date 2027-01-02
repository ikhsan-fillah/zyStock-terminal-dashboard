/// Data tab Analisa HP: pengelompokan daftar, antrean "perlu keputusan" (aturan
/// yang sama dengan desktop), dan hitungan satu analisa untuk Rincian. Tidak
/// ada status yang dihitung di sini; semuanya dari `swing_status`.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/seluler/ambang_mendekati.dart';
import '../../core/seluler/ringkasan_malam.dart' show levelTerdekat;
import '../../core/swing/status_sentuh.dart';
import '../../core/swing/umur_analisa.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/models/swing_status.dart';
import '../swing/data_swing.dart';
import '../utama/chart/data_chart.dart';
import 'data_detail.dart' show dataDetailProvider, pantauDetail;
import 'keadaan_notifikasi.dart';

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

/// Daftar yang bisa dibuka di lembar tab Analisa.
enum DaftarLembar {
  /// Kartu "Perlu keputusan".
  perlu('Perlu keputusan'),

  /// Kartu "analisa aktif" dan "Lihat semua" di Berjalan.
  aktif('Aktif'),

  /// Kartu "mendekati level".
  mendekati('Mendekati level'),

  /// "Lihat semua" di bagian tanpa status; chipnya hanya ada bila dibuka dari
  /// sana.
  tanpaStatus('Tanpa status');

  const DaftarLembar(this.label);

  /// Tulisan chip.
  final String label;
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
    this.ambang = ambangBawaan,
    this.tutup = const {},
  });

  /// Ambang "mendekati level" pilihan (JR8).
  final double ambang;

  /// Harga tutup per kode; hanya perlu bila [ambang] bukan bawaan.
  final Map<String, double?> tutup;

  /// Salinan untuk ambang pilihan.
  DaftarAnalisaHp denganAmbang(double a, Map<String, double?> t) =>
      DaftarAnalisaHp(
        perlu: perlu,
        berjalan: berjalan,
        lainnya: lainnya,
        saham: saham,
        statusTerbaca: statusTerbaca,
        ambang: a,
        tutup: t,
      );

  /// Perlu keputusan, satu per saham (aturan antrean desktop).
  final List<BarisAnalisaHp> perlu;

  /// Analisa terbaru yang masih menunggu entry atau sudah entry.
  final List<BarisAnalisaHp> berjalan;

  /// Analisa terbaru tanpa status yang bisa dipakai: belum dievaluasi, tidak
  /// dikenal, atau statusnya belum atau gagal dibaca.
  final List<BarisAnalisaHp> lainnya;

  /// Banyak saham yang punya analisa; dipakai untuk keadaan "belum ada".
  final int saham;

  /// Apakah `swing_status` sudah terbaca. Bila belum, jumlah yang bergantung
  /// pada status ditulis "-", bukan 0.
  final bool statusTerbaca;

  /// Banyak analisa aktif, yaitu isi [berjalan]; null bila status belum
  /// terbaca. Analisa yang perlu keputusan tidak pernah ada di [berjalan].
  /// Saham yang punya analisa lama di [perlu] dan analisa baru yang berjalan
  /// tetap dihitung, supaya angka kartu sama dengan bagian Berjalan (putusan
  /// 14 Des 2026).
  int? get jumlahAktif => statusTerbaca ? berjalan.length : null;

  /// Analisa yang mendekati level. Di ambang bawaan persis penanda server.
  List<BarisAnalisaHp> get daftarMendekati => [
    for (final b in [...perlu, ...berjalan])
      if (barisMendekati(b, tutup[b.analisa.ticker], ambang)) b,
  ];

  /// Banyak [daftarMendekati]; null bila status belum terbaca.
  int? get mendekati => statusTerbaca ? daftarMendekati.length : null;

  /// Isi satu daftar lembar. Angka kartu dan chip dihitung dari sini juga.
  List<BarisAnalisaHp> isi(DaftarLembar daftar) => switch (daftar) {
    DaftarLembar.perlu => perlu,
    DaftarLembar.aktif => berjalan,
    DaftarLembar.mendekati => daftarMendekati,
    DaftarLembar.tanpaStatus => lainnya,
  };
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

/// JR8 untuk satu baris analisa.
bool barisMendekati(BarisAnalisaHp b, double? tutup, double ambang) =>
    mendekatiAmbang(
      penanda: b.baris?.mendekatiLevel ?? false,
      persen: ambang == ambangBawaan ? null : jarakMendesak(b, tutup)?.persen,
      ambang: ambang,
    );

/// Daftar segmen Analisa dari data yang sudah ada.
final daftarAnalisaHpProvider = Provider<AsyncValue<DaftarAnalisaHp>>((ref) {
  final status = ref.watch(swingStatusDasarProvider);
  final ambang = ref.watch(ambangMendekatiProvider);
  return ref.watch(swingSemuaProvider).whenData((semua) {
    final daftar = susunDaftarAnalisa(
      semua,
      status: status.value,
      galat: status.hasError,
    );
    if (ambang == ambangBawaan) return daftar;
    // Harga hanya dibaca bila ambang diubah.
    return daftar.denganAmbang(ambang, {
      for (final b in [...daftar.perlu, ...daftar.berjalan])
        b.analisa.ticker: tutupDari(
          ref.watch(dataDetailProvider(b.analisa.ticker)).value?.data,
        ),
    });
  });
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

/// Jarak persen harga [tutup] ke level terdekat yang dipantau: zona entry
/// selama menunggu, atau TP berikutnya dan SL. Sama dengan tanda "mendekati
/// level"; null bila statusnya tidak punya level atau harganya tidak ada.
({String nama, double nilai, double persen})? jarakMendesak(
  BarisAnalisaHp b,
  double? tutup,
) => levelTerdekat(pantauDetail((analisa: b.analisa, status: b.status), tutup));

/// Tanggal status berlaku, sama dengan kolom jurnal; null bila tidak tercatat.
DateTime? tanggalStatusDari(BarisAnalisaHp b) {
  final s = b.baris;
  return switch (s?.status) {
    StatusSentuh.entryTersentuh => s!.entryTanggal,
    StatusSentuh.tp1Tersentuh => s!.tp1Tanggal,
    StatusSentuh.tp2Tersentuh => s!.tp2Tanggal,
    StatusSentuh.slTersentuh => s!.slTanggal,
    StatusSentuh.terlewat => s!.tp1Tanggal ?? s.tp2Tanggal,
    StatusSentuh.batalSebelumEntry => s!.slTanggal ?? s.batalTanggal,
    StatusSentuh.ambigu || StatusSentuh.kedaluwarsa => s!.barTerakhir,
    StatusSentuh.menungguEntry || StatusSentuh.tidakDikenal || null => null,
  };
}

/// Urutan lembar, paling mendesak dulu: "perlu keputusan" dari tanggal status
/// terbaru, daftar lain dari jarak terkecil ke level. Yang tidak bisa dinilai
/// ditaruh paling belakang dengan urutan asalnya.
List<BarisAnalisaHp> urutMendesak(
  DaftarLembar daftar,
  List<BarisAnalisaHp> isi,
  Map<String, double?> tutup,
) {
  num? kunci(BarisAnalisaHp b) => daftar == DaftarLembar.perlu
      ? switch (tanggalStatusDari(b)) {
          null => null,
          final t => -t.millisecondsSinceEpoch,
        }
      : jarakMendesak(b, tutup[b.analisa.ticker])?.persen;

  final urut = isi.indexed.toList()
    ..sort((x, y) {
      final a = kunci(x.$2);
      final b = kunci(y.$2);
      final c = a == null
          ? (b == null ? 0 : 1)
          : (b == null ? -1 : a.compareTo(b));
      return c != 0 ? c : x.$1.compareTo(y.$1);
    });
  return [for (final (_, b) in urut) b];
}

/// Saham berjalan yang tampil di tab Analisa: satu paling dekat TP berikutnya
/// (TP1, atau TP2 bila TP1 sudah tersentuh), lalu satu paling dekat SL. [tutup] berisi harga tutup
/// terakhir per kode; jarak dihitung dari situ, sama dengan teks "tinggal X%".
/// Saham tanpa harga tutup tidak ikut diurutkan. Sisanya lewat "Lihat semua".
List<BarisAnalisaHp> pilihBerjalanTampil(
  List<BarisAnalisaHp> daftar,
  Map<String, double?> tutup, {
  int maks = 2,
}) {
  double? persen(double? harga, double? level) =>
      harga == null || level == null || harga <= 0
      ? null
      : (harga - level).abs() / harga * 100;

  double? jarakTp(BarisAnalisaHp b) => persen(
    tutup[b.analisa.ticker],
    b.baris?.tp1Tanggal == null ? b.analisa.tp1 : b.analisa.tp2,
  );

  double? jarakSl(BarisAnalisaHp b) =>
      persen(tutup[b.analisa.ticker], b.analisa.sl);

  List<BarisAnalisaHp> urut(double? Function(BarisAnalisaHp) jarak) => [
    for (final b in daftar)
      if (jarak(b) != null) b,
  ]..sort((x, y) => jarak(x)!.compareTo(jarak(y)!));

  final hasil = <BarisAnalisaHp>[];
  final tp = urut(jarakTp);
  if (tp.isNotEmpty) hasil.add(tp.first);
  final sl = urut(jarakSl).where((b) => !hasil.contains(b));
  if (sl.isNotEmpty) hasil.add(sl.first);
  for (final b in daftar) {
    if (hasil.length >= maks) break;
    if (!hasil.contains(b)) hasil.add(b);
  }
  return hasil.take(maks).toList();
}
