import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/keadaan_broker.dart';
import '../../core/ml/status_prediksi.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/teks_swing.dart';
import '../detail/broker/data_broker.dart';
import '../utama/data_utama.dart';
import '../utama/ml/data_ml.dart';
import '../../core/format/format_angka.dart';

/// Akibat yang hanya berlaku di desktop; app HP (tanpa tombol salin)
/// membuangnya dari keterangan.
const String akibatTanpaHarga = ' Permintaan tidak bisa disalin.';

/// Satu baris "Pemeriksaan data sebelum jalan".
class BarisPeriksa {
  /// Membuat baris.
  const BarisPeriksa({
    required this.label,
    required this.status,
    required this.keterangan,
    this.tagLabel,
  });

  /// Nama sumber, mis. "Harga (Yahoo)".
  final String label;

  /// Status enum tunggal (aturan e). Null selama masih memuat.
  final FreshnessStatus? status;

  /// Teks tag pengganti label bawaan status (mis. "DITUNDA"); null = bawaan.
  final String? tagLabel;

  /// Keterangan, diambil dari data nyata.
  final String keterangan;
}

/// Hasil pemeriksaan data sebelum meminta analisa satu saham.
class PemeriksaanSwing {
  /// Membuat hasil.
  const PemeriksaanSwing({
    required this.baris,
    required this.tanggalPenutupan,
    required this.hargaAda,
  });

  /// Baris centang: Harga, Skor ML, Broker summary, Berita, Fundamental.
  final List<BarisPeriksa> baris;

  /// Tanggal penutupan data terakhir (`ref_date`, bukan jam komputer). Null
  /// bila belum diketahui.
  final DateTime? tanggalPenutupan;

  /// Apakah saham ini punya data harga.
  final bool hargaAda;

  /// Apakah permintaan boleh disalin: harus ada data harga dan tanggal
  /// penutupan.
  bool get bisaSalin => hargaAda && tanggalPenutupan != null;
}

/// Pemeriksaan data [kode] dari provider yang sudah ada (harga, ML, broker).
/// Fundamental tidak dipakai (putusan Ikhsan 17 Des 2026). Baris Berita di
/// sini masih teks tetap "dimatikan": layar yang butuh berita sungguhan
/// memakai `pemeriksaanAnalisaBProvider`, yang menggantinya dengan data nyata.
final pemeriksaanSwingProvider = Provider.family<PemeriksaanSwing, String>((
  ref,
  kode,
) {
  final bar = ref.watch(barUtamaProvider(kode));
  final segar = ref.watch(kesegaranProvider(kode));
  final daftarBar = bar.value;
  final tanggal =
      segar.value?.refDate ??
      ((daftarBar == null || daftarBar.isEmpty)
          ? null
          : daftarBar.last.tradeDate);
  final hargaAda = daftarBar != null && daftarBar.isNotEmpty;

  final BarisPeriksa harga;
  if (bar.hasError) {
    harga = const BarisPeriksa(
      label: 'Harga harian (Yahoo)',
      status: FreshnessStatus.kosong,
      tagLabel: 'GAGAL DIBACA',
      keterangan: 'Harga gagal dibaca.$akibatTanpaHarga',
    );
  } else if (daftarBar == null) {
    harga = const BarisPeriksa(
      label: 'Harga harian (Yahoo)',
      status: null,
      keterangan: 'Memuat…',
    );
  } else if (daftarBar.isEmpty) {
    harga = BarisPeriksa(
      label: 'Harga harian (Yahoo)',
      status: FreshnessStatus.kosong,
      keterangan: 'Belum ada data harga $kode.$akibatTanpaHarga',
    );
  } else {
    final statusHarga = segar.value?.statusPanel ?? FreshnessStatus.sebagian;
    harga = BarisPeriksa(
      label: 'Harga harian (Yahoo)',
      status: statusHarga,
      keterangan: tanggal == null
          ? teksKosong
          : '${tanggalPendek(tanggal)} · '
                '${segar.value == null ? 'kesegaran tidak diketahui' : statusHarga.label.toLowerCase()}',
    );
  }

  final ml = ref.watch(prediksiMlProvider(kode));
  final BarisPeriksa skor;
  if (ml.hasError) {
    skor = const BarisPeriksa(
      label: 'Skor ML model aktif',
      status: FreshnessStatus.kosong,
      tagLabel: 'GAGAL DIBACA',
      keterangan: 'Skor gagal dibaca; analisa jalan tanpa skor.',
    );
  } else if (ml.value == null) {
    skor = const BarisPeriksa(
      label: 'Skor ML model aktif',
      status: null,
      keterangan: 'Memuat…',
    );
  } else if (ml.value!.isEmpty) {
    skor = const BarisPeriksa(
      label: 'Skor ML model aktif',
      status: FreshnessStatus.kosong,
      keterangan: 'Tidak tersedia; analisa jalan tanpa skor.',
    );
  } else {
    final terbaru = ml.value!.first.tradeDate;
    skor = BarisPeriksa(
      label: 'Skor ML model aktif',
      status:
          statusPrediksi(tanggalPrediksi: terbaru, refDate: tanggal) ??
          FreshnessStatus.sebagian,
      keterangan: '${tanggalPendek(terbaru)} · tersedia',
    );
  }

  final broker = ref.watch(infoBrokerProvider(kode));
  final BarisPeriksa brokerBaris;
  if (broker.hasError) {
    brokerBaris = const BarisPeriksa(
      label: 'Broker summary (Stockbit)',
      status: FreshnessStatus.kosong,
      tagLabel: 'GAGAL DIBACA',
      keterangan: 'Gagal dibaca; dilewati.',
    );
  } else if (broker.value == null) {
    brokerBaris = const BarisPeriksa(
      label: 'Broker summary (Stockbit)',
      status: null,
      keterangan: 'Memuat…',
    );
  } else {
    final info = broker.value!;
    brokerBaris = BarisPeriksa(
      label: 'Broker summary (Stockbit)',
      status: info.keadaan.status,
      keterangan: switch (info.keadaan) {
        KeadaanBroker.lengkap => 'lengkap · dipakai',
        KeadaanBroker.sebagian => 'sebagian · diabaikan',
        KeadaanBroker.basi =>
          'tertinggal ${info.hariTertinggal} hari bursa · diabaikan',
        KeadaanBroker.kosong => 'belum ada data · dilewati',
        KeadaanBroker.bukanWatchlist => 'bukan watchlist broker · tak masalah',
      },
    );
  }

  return PemeriksaanSwing(
    baris: [
      harga,
      skor,
      brokerBaris,
      const BarisPeriksa(
        label: 'Berita',
        status: FreshnessStatus.dimatikan,
        keterangan: 'dimatikan · dilewati',
      ),
      const BarisPeriksa(
        label: 'Fundamental',
        status: FreshnessStatus.dimatikan,
        tagLabel: 'TIDAK DIPAKAI',
        keterangan: 'tidak dipakai',
      ),
    ],
    tanggalPenutupan: tanggal,
    hargaAda: hargaAda,
  );
});
