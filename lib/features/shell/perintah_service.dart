import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/idx/kode_saham.dart';
import '../../core/perintah/perintah.dart';
import '../../data/repositories/providers.dart';
import 'rute.dart';
import '../../bersama/saham_terpilih.dart';

/// Hasil menjalankan satu perintah dari bar perintah.
sealed class HasilPerintah {
  const HasilPerintah();
}

/// Perintah berhasil; pengguna dibawa ke [rute]. Bila masukannya kosong
/// [rute] null (tidak ada yang dilakukan).
final class PerintahBerhasil extends HasilPerintah {
  /// Membuat hasil berhasil.
  const PerintahBerhasil(this.rute);

  /// Rute tujuan, atau null bila tidak ada.
  final String? rute;
}

/// Perintah gagal dengan [pesan] siap tampil.
final class PerintahGagal extends HasilPerintah {
  /// Membuat hasil gagal.
  const PerintahGagal(this.pesan);

  /// Pesan galat.
  final String pesan;
}

/// Pesan bila pemeriksaan data gagal karena galat jaringan atau server.
const String pesanGagalMemeriksaData = 'Gagal memeriksa data saham. Coba lagi.';

/// Menjalankan perintah bar perintah (tata bahasa USULAN, lihat
/// `uraiPerintah`). Kode valid yang belum punya data harga ditolak dengan
/// [pesanTidakAdaData]; saham yang boleh dibuka hanya yang punya data.
class PerintahService {
  /// Membuat layanan perintah.
  const PerintahService(this._ref);

  final Ref _ref;

  /// Menjalankan [masukan]. Tidak melempar.
  Future<HasilPerintah> jalankan(String masukan) async {
    final perintah = uraiPerintah(masukan);
    switch (perintah) {
      case PerintahKosong():
        return const PerintahBerhasil(null);
      case PerintahSalah(:final pesan):
        return PerintahGagal(pesan);
      case BukaTeknikal():
        // Teknikal berisi DATA CONTOH: saham terpilih tidak diubah.
        return const PerintahBerhasil(rutTeknikal);
      case PilihSaham(:final kode):
        // Utama tidak lagi tujuan perintah (N11): saham ke Detail, IHSG ke
        // tab IHSG.
        return _buka(kode, kode == kodeIhsgYahoo ? rutIhsg : rutDetail);
      case BukaHalaman(:final halaman, :final kode):
        // IHSG indeks, bukan saham: tidak punya halaman Detail (21 Nov 2026).
        if (halaman == HalamanPerintah.detail && kode == kodeIhsgYahoo) {
          return const PerintahGagal(pesanDetailHanyaSaham);
        }
        return _buka(
          kode,
          switch (halaman) {
            HalamanPerintah.detail => rutDetail,
            HalamanPerintah.swing => rutSwing,
            HalamanPerintah.berita => rutBerita,
          },
        );
    }
  }

  /// Membuka satu kode dari kolom "Cari kode" (Detail): 4 huruf atau IHSG,
  /// dan harus punya data harga. Berhasil memilih saham dan mengembalikan
  /// [rute]; selain itu [PerintahGagal] dengan pesan siap tampil. Tidak melempar.
  ///
  /// [pesanTanpaData] menyusun pesan untuk kode yang belum punya data harga
  /// (bawaan [pesanTidakAdaData]; Analisa swing memakai kalimatnya sendiri).
  /// [pesanTolakIhsg] non-null menolak "IHSG" dengan pesan itu (swing hanya
  /// untuk saham).
  Future<HasilPerintah> pilihKode(
    String masukan, {
    String rute = rutDetail,
    String Function(String kode) pesanTanpaData = pesanTidakAdaData,
    String? pesanTolakIhsg,
  }) async {
    final bersih = masukan.trim();
    if (bersih.isEmpty) return const PerintahBerhasil(null);
    if (bersih.toUpperCase() == labelIhsg) {
      return pesanTolakIhsg == null
          ? _buka(kodeIhsgYahoo, rute, pesanTanpaData)
          : PerintahGagal(pesanTolakIhsg);
    }
    return switch (validasiKode(bersih)) {
      KodeValid(:final kode) => await _buka(kode, rute, pesanTanpaData),
      KodeTidakValid(:final pesan) => PerintahGagal(pesan),
    };
  }

  Future<HasilPerintah> _buka(
    String kode,
    String rute, [
    String Function(String kode) pesanTanpaData = pesanTidakAdaData,
  ]) async {
    // IHSG selalu ada di aplikasi; saham lain harus punya data harga.
    if (kode != kodeIhsgYahoo) {
      try {
        final bar = await _ref.read(hargaRepositoryProvider).bar(kode, jumlah: 1);
        if (bar.isEmpty) return PerintahGagal(pesanTanpaData(kode));
      } catch (_) {
        return const PerintahGagal(pesanGagalMemeriksaData);
      }
    }
    _ref.read(sahamTerpilihProvider.notifier).pilih(kode);
    return PerintahBerhasil(rute);
  }
}

/// Layanan perintah untuk bar perintah.
final perintahServiceProvider =
    Provider<PerintahService>(PerintahService.new);
