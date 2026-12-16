/// Baris "Pemeriksaan data" untuk desktop: baris bersama
/// [pemeriksaanSwingProvider] dengan baris Berita diisi data nyata dan baris
/// Teknikal saham ditambahkan. App HP dan kalimat salin manual tetap memakai
/// baris bersama, jadi tidak berubah.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/status/freshness_status.dart';
import '../../../core/swing/analisa_b/bagian_berita.dart';
import '../../../core/swing/analisa_b/bagian_teknikal.dart';
import '../../teknikal_saham/data_teknikal_saham.dart';
import '../../teknikal_saham/domain/model_hasil.dart';
import '../pemeriksaan.dart';
import 'analisa_b_notifier.dart';
import 'data_berita_b.dart';
import 'pemetaan_teknikal_b.dart';

/// Tambahan keterangan selagi datanya belum masuk prompt (saklar mati).
const String keteranganBelumDipakaiB = ' · belum dipakai';

/// Berita satu saham untuk baris pemeriksaan.
final beritaPeriksaBProvider = FutureProvider.autoDispose
    .family<BeritaPromptB, ({String kode, DateTime tanggal})>(
      (ref, k) => bacaBeritaAnalisaB(ref, k.kode, k.tanggal),
      retry: (_, _) => null,
    );

/// Pemeriksaan data untuk panel dan dialog analisa desktop.
final pemeriksaanAnalisaBProvider = Provider.autoDispose
    .family<PemeriksaanSwing, String>((ref, kode) {
      final dasar = ref.watch(pemeriksaanSwingProvider(kode));
      final tanggal = dasar.tanggalPenutupan;
      final berita = tanggal == null
          ? null
          : ref.watch(beritaPeriksaBProvider((kode: kode, tanggal: tanggal)));
      final teknikal = ref.watch(hasilTeknikalSahamProvider(kode));
      final pakaiBerita = ref.watch(sertakanBeritaAnalisaBProvider);
      final pakaiTeknikal = ref.watch(sertakanTeknikalAnalisaBProvider);
      return PemeriksaanSwing(
        baris: [
          for (final b in dasar.baris)
            if (b.label == 'Berita') _barisBerita(berita, pakaiBerita) else b,
          _barisTeknikal(teknikal, pakaiTeknikal),
        ],
        tanggalPenutupan: tanggal,
        hargaAda: dasar.hargaAda,
      );
    });

BarisPeriksa _barisBerita(AsyncValue<BeritaPromptB>? baca, bool dipakai) {
  const label = 'Berita';
  if (baca != null && baca.isLoading && !baca.hasValue) {
    return const BarisPeriksa(
      label: label,
      status: null,
      keterangan: 'Memuat…',
    );
  }
  final data = baca?.value;
  if (data == null) {
    return const BarisPeriksa(
      label: label,
      status: FreshnessStatus.kosong,
      keterangan: '- · dilewati',
    );
  }
  final keterangan = switch (data.status) {
    FreshnessStatus.dimatikan => 'dimatikan · dilewati',
    FreshnessStatus.kosong => '- · dilewati',
    FreshnessStatus.segar ||
    FreshnessStatus.sebagian ||
    FreshnessStatus.basi => [
      ringkasanBeritaB(data),
      if (data.saham != null && !data.sahamLengkap) ' (minimal)',
      if (!dipakai) keteranganBelumDipakaiB,
    ].join(),
  };
  return BarisPeriksa(
    label: label,
    status: data.status,
    keterangan: keterangan,
  );
}

BarisPeriksa _barisTeknikal(AsyncValue<HasilTeknikalSaham> baca, bool dipakai) {
  const label = 'Teknikal saham';
  if (baca.isLoading && !baca.hasValue) {
    return const BarisPeriksa(
      label: label,
      status: null,
      keterangan: 'Memuat…',
    );
  }
  final hasil = baca.value;
  if (baca.hasError || hasil == null) {
    return const BarisPeriksa(
      label: label,
      status: FreshnessStatus.kosong,
      keterangan: '- · dilewati',
    );
  }
  final data = petakanTeknikalB(hasil);
  return BarisPeriksa(
    label: label,
    status: data.status,
    keterangan: [
      ringkasanTeknikalB(data),
      if (!dipakai) keteranganBelumDipakaiB,
    ].join(),
  );
}
