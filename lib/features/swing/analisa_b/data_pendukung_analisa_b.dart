/// Data pendukung (ML dan broker 7D) analisa B. SATU pemilihan data untuk alur
/// yang mengirim prompt dan untuk dialog konfirmasi, supaya "Data yang
/// dipakai" di dialog sama dengan yang benar-benar dikirim ke Claude.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/top5_kelompok.dart' show KelompokBroker;
import '../../../core/swing/analisa_b/penyusun_prompt.dart';
import '../../../core/swing/analisa_b/tanggal_acuan.dart';
import '../../../data/models/broker_models.dart';
import '../../../data/models/ml_prediction.dart';
import '../../../data/repositories/providers.dart';
import '../../utama/data_utama.dart';
import '../../utama/ml/data_ml.dart';
import 'jam_analisa_b.dart';
import 'pemetaan_data_analisa_b.dart';

/// Jumlah bar harga yang diminta untuk satu analisa. Cukup panjang agar
/// deret rekursif (EMA di MACD, Wilder di RSI) sudah konvergen (selisih ke
/// riwayat penuh di bawah 1e-9 setelah sekitar 300 bar), dan masih satu
/// halaman permintaan (batas 1.000 baris), jadi tidak menambah beban besar.
/// B2 mencatat 120 bar saja membuat MACD dan RSI sedikit meleset.
const int jumlahBarAmbilAnalisaB = 500;

/// Skor ML model produksi untuk [tanggal]; null bila tidak ada baris bertanggal
/// itu. Melempar bila gagal dibaca (pemanggil yang memutuskan).
Future<PrediksiMlB?> bacaMlAnalisaB(
  Ref ref,
  String ticker,
  DateTime tanggal,
) async {
  // Dibaca langsung dari repositori, bukan lewat kelompokModelProvider:
  // provider itu memakai pengulangan bawaan Riverpod, jadi pembacaan yang
  // gagal menahan alur puluhan detik (tanpa pendengar: tidak selesai).
  final model = await ref.read(mlRepositoryProvider).semuaModel();
  final versi = kelompokkanModel(model).produksi?.version;
  if (versi == null) return null;
  final List<MlPrediction> daftar = await ref
      .read(mlRepositoryProvider)
      .prediksi(ticker, batas: 30, modelVersion: versi);
  return petaMlKePrediksiB(daftar, tanggal);
}

/// Ringkasan broker 7D yang berakhir di [tanggal]; null bila batchnya tidak
/// ada. Melempar bila gagal dibaca.
Future<RingkasanBrokerB?> bacaBrokerAnalisaB(
  Ref ref,
  String ticker,
  DateTime tanggal,
) async => (await bacaBrokerDanBatchB(ref, ticker, tanggal)).ringkasan;

/// Sama dengan [bacaBrokerAnalisaB], ditambah batch semua investor yang
/// dipakai (untuk daftar broker teratas di chat).
Future<({RingkasanBrokerB? ringkasan, BrokerRingkasan? batch})>
bacaBrokerDanBatchB(Ref ref, String ticker, DateTime tanggal) async {
  final repo = ref.read(brokerRepositoryProvider);
  final semua = await repo.ringkasan(ticker, rentang: '7D', investor: 'all');
  if (semua == null) return (ringkasan: null, batch: null);
  final asing = await repo.ringkasan(
    ticker,
    rentang: '7D',
    investor: 'foreign',
  );
  Map<String, KelompokBroker> kelompok;
  try {
    kelompok = await ref.read(brokerLanjutanRepositoryProvider).kelompok();
  } on Object {
    // Tanpa peta kelompok semua broker "belum diklasifikasi".
    kelompok = const {};
  }
  return (
    ringkasan: petaBrokerKeRingkasanB(
      semua: semua,
      asing: asing,
      kelompok: kelompok,
      tanggalAcuan: tanggal,
    ),
    batch: semua,
  );
}

/// Data pendukung yang akan dikirim bila analisa dijalankan sekarang.
class PendukungAnalisaB {
  /// Membuat hasil.
  const PendukungAnalisaB({
    this.tanggalAcuan,
    this.ml,
    this.broker,
    this.mlGagal = false,
    this.brokerGagal = false,
  });

  /// Tanggal acuan; null bila data harga tidak memenuhi syarat (alur akan
  /// menolak sebelum Claude dipanggil).
  final DateTime? tanggalAcuan;

  /// Skor ML yang dikirim; null = tidak dikirim.
  final PrediksiMlB? ml;

  /// Broker 7D yang dikirim; null = tidak dikirim.
  final RingkasanBrokerB? broker;

  /// Skor ML gagal dibaca.
  final bool mlGagal;

  /// Broker gagal dibaca.
  final bool brokerGagal;
}

/// Isi dialog konfirmasi untuk satu saham. Dibaca ulang tiap dialog dibuka.
final pendukungAnalisaBProvider = FutureProvider.autoDispose
    .family<PendukungAnalisaB, String>((ref, kode) async {
      final jam = ref.watch(jamAnalisaBProvider);
      final harga = ref.watch(hargaRepositoryProvider);
      DateTime? refDate;
      try {
        refDate = (await ref.read(kesegaranProvider(kode).future))?.refDate;
      } on Object {
        // Sama dengan alur: tanpa ref_date, basi diputuskan dari jam.
      }
      final bar = petaBarKeBarB(
        await harga.bar(kode, jumlah: jumlahBarAmbilAnalisaB),
      );
      final acuan = tentukanTanggalAcuan(
        tanggalBar: [for (final b in bar) b.tanggal],
        sekarang: jam.sekarang(),
        refDate: refDate,
        refTerpercaya: refDate != null,
      );
      if (acuan is! TanggalAcuanSiap) return const PendukungAnalisaB();
      final tanggal = acuan.tanggal;
      PrediksiMlB? ml;
      var mlGagal = false;
      try {
        ml = await bacaMlAnalisaB(ref, kode, tanggal);
      } on Object {
        mlGagal = true;
      }
      RingkasanBrokerB? broker;
      var brokerGagal = false;
      try {
        broker = await bacaBrokerAnalisaB(ref, kode, tanggal);
      } on Object {
        brokerGagal = true;
      }
      return PendukungAnalisaB(
        tanggalAcuan: tanggal,
        ml: ml,
        broker: broker,
        mlGagal: mlGagal,
        brokerGagal: brokerGagal,
      );
    }, retry: (_, _) => null);
