/// Pemetaan data aplikasi ke tipe murni core analisa B (`lib/core/swing/
/// analisa_b/`). Fungsi murni: tanpa Riverpod dan tanpa jaringan, jadi bisa
/// diuji langsung.
///
/// Aturan d (nol sungguhan vs tidak ada data) dijaga di sini:
/// - bar dengan salah satu harga null DISINGKIRKAN, bukan diisi pengganti;
/// - volume null tetap null (bukan 0);
/// - ML atau broker yang tidak ada untuk tanggal acuan menjadi null ("-").
library;

import '../../../core/broker/top5_kelompok.dart' show KelompokBroker;
import '../../../core/swing/analisa_b/indikator_analisa_b.dart';
import '../../../core/swing/analisa_b/penyusun_prompt.dart';
import '../../../data/models/broker_models.dart';
import '../../../data/models/ml_prediction.dart';
import '../../../data/models/price_bar.dart';

/// Memetakan [bar] ke [BarHargaB]. Bar yang tidak lengkap (salah satu harga
/// OHLC null) dibuang SEBELUM `tentukanTanggalAcuan` dan `hitungIndikator
/// AnalisaB` (lihat dokumen [BarHargaB]). `volume` (lembar) null tetap null.
List<BarHargaB> petaBarKeBarB(Iterable<PriceBar> bar) => [
  for (final b in bar)
    if (b.lengkap)
      BarHargaB(
        tanggal: b.tradeDate,
        buka: b.open!,
        tinggi: b.high!,
        rendah: b.low!,
        tutup: b.close!,
        volumeLembar: b.volume?.toDouble(),
      ),
];

bool _samaHari(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Skor ML baris pertama dari [daftar] yang `trade_date`-nya sama dengan
/// [tanggalAcuan]; null bila tidak ada (analisa lanjut dengan bagian ML "-";
/// USULAN, jawaban bawaan laporan-b0 nomor 9).
///
/// `upper_pct` dan `lower_pct` diteruskan apa adanya sebagai jarak batas;
/// tanda dan satuannya belum diverifikasi (PERLU DICEK, lihat dokumen
/// [PrediksiMlB]).
PrediksiMlB? petaMlKePrediksiB(
  Iterable<MlPrediction> daftar,
  DateTime tanggalAcuan,
) {
  for (final p in daftar) {
    if (!_samaHari(p.tradeDate, tanggalAcuan)) continue;
    return PrediksiMlB(
      modelVersion: p.modelVersion,
      tanggal: p.tradeDate,
      horizonHariBursa: p.horizonDays,
      probUp: p.probUp,
      baseRate: p.baseRate,
      sinyal: p.signal?.name,
      jarakAtas: p.upperPct,
      jarakBawah: p.lowerPct,
    );
  }
  return null;
}

/// Kelompok broker core dari kelompok broker aplikasi.
KelompokBrokerB petaKelompokBrokerB(KelompokBroker k) => switch (k) {
  KelompokBroker.big => KelompokBrokerB.bigPlayer,
  KelompokBroker.ritel => KelompokBrokerB.ritel,
  KelompokBroker.belum => KelompokBrokerB.belumDiklasifikasi,
};

List<BarisBrokerB> _barisBroker(
  BrokerRingkasan r,
  Map<String, KelompokBroker> kelompok, {
  bool? asing,
}) => [
  for (final b in [...r.beli, ...r.jual])
    BarisBrokerB(
      kelompok: petaKelompokBrokerB(
        kelompok[b.kodeBroker] ?? KelompokBroker.belum,
      ),
      sisi: b.sisi == SisiBroker.beli ? SisiBrokerB.beli : SisiBrokerB.jual,
      lot: b.lot,
      asing: asing,
    ),
];

/// Teks kualitas untuk prompt dari [KualitasBroker]. Hanya `perlu_cek` yang
/// bisa disimpulkan (broker terbaca kurang dari yang seharusnya); selain itu
/// null (ditulis "-"): kolom `quality` batch tidak dibaca repositori broker,
/// jadi "ok" tidak diklaim. USULAN, PERLU DICEK.
String? teksKualitasBroker(KualitasBroker k) {
  final terbaca = k.brokerTerbaca;
  final total = k.brokerTotal;
  if (terbaca != null && total != null && terbaca < total) return 'perlu_cek';
  return null;
}

/// Ringkasan broker 7D untuk prompt, atau null ("-") bila batch semua
/// investor tidak ada atau tidak berakhir di [tanggalAcuan].
///
/// - [semua]: batch 7D investor `all`; [asing]: batch 7D investor `foreign`
///   (boleh null). Keduanya diagregasi TERPISAH supaya baris asing tidak
///   terhitung dua kali di total semua investor.
/// - [asing] null atau tidak berakhir di tanggal acuan: seluruh angka asing
///   null ("-"). Batch asing yang ada tetapi tanpa baris adalah nol sungguhan
///   (terminal melaporkan nol transaksi asing).
/// - [kelompok]: kode broker ke kelompok; kode yang tidak ada masuk "belum
///   diklasifikasi".
/// - 7D diperlakukan sebagai 7 hari kalender yang berakhir di tanggal acuan
///   bila `range_start` tidak ada (USULAN, PERLU DICEK).
RingkasanBrokerB? petaBrokerKeRingkasanB({
  required BrokerRingkasan? semua,
  required BrokerRingkasan? asing,
  required Map<String, KelompokBroker> kelompok,
  required DateTime tanggalAcuan,
}) {
  if (semua == null || !_samaHari(semua.tanggal, tanggalAcuan)) return null;

  final agregatSemua = agregasiBrokerB(_barisBroker(semua, kelompok));

  Map<KelompokBrokerB, NetBrokerB> peta;
  if (asing == null || !_samaHari(asing.tanggal, tanggalAcuan)) {
    peta = {for (final k in KelompokBrokerB.values) k: const NetBrokerB()};
  } else if (asing.beli.isEmpty && asing.jual.isEmpty) {
    peta = {
      for (final k in KelompokBrokerB.values)
        k: const NetBrokerB(netBeliLot: 0, netJualLot: 0),
    };
  } else {
    peta = agregasiBrokerB(_barisBroker(asing, kelompok, asing: true)).asing;
  }

  return RingkasanBrokerB(
    tanggalMulai:
        semua.tanggalMulai ?? tanggalAcuan.subtract(const Duration(days: 6)),
    tanggalAkhir: semua.tanggal,
    semuaInvestor: agregatSemua.semuaInvestor,
    asing: peta,
    kualitas: teksKualitasBroker(semua.kualitas),
  );
}
