import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/json_helper.dart';
import '../../data/repositories/providers.dart';

/// Hasil memuat bar satu saham, untuk uji "tidak terpotong di 1.000".
class RingkasanMuat {
  /// Membuat ringkasan.
  const RingkasanMuat({
    required this.ticker,
    required this.jumlahBar,
    this.tanggalAwal,
    this.tanggalAkhir,
    this.nBarsView,
  });

  /// Kode yang dimuat.
  final String ticker;

  /// Jumlah bar yang berhasil dimuat.
  final int jumlahBar;

  /// Tanggal bar tertua.
  final DateTime? tanggalAwal;

  /// Tanggal bar terbaru.
  final DateTime? tanggalAkhir;

  /// `n_bars` dari `v_price_freshness` sebagai pembanding, null bila tidak ada.
  final int? nBarsView;

  /// Apakah lebih dari satu halaman (batas 1.000 baris) terambil.
  bool get lebihDariSatuHalaman => jumlahBar > 1000;
}

/// State tombol "Muat 5 tahun".
sealed class StateMuat {
  const StateMuat();
}

/// Belum dijalankan.
final class MuatBelum extends StateMuat {
  /// Membuat state awal.
  const MuatBelum();
}

/// Sedang berjalan.
final class MuatBerjalan extends StateMuat {
  /// Membuat state berjalan.
  const MuatBerjalan();
}

/// Selesai.
final class MuatSelesai extends StateMuat {
  /// Membuat state selesai.
  const MuatSelesai(this.ringkasan);

  /// Hasil.
  final RingkasanMuat ringkasan;
}

/// Gagal dengan [pesan] singkat (tanpa kunci atau token).
final class MuatGagal extends StateMuat {
  /// Membuat state gagal.
  const MuatGagal(this.pesan);

  /// Pesan galat.
  final String pesan;
}

/// Memuat bar 5 tahun lewat [HargaRepository] dan membandingkannya dengan
/// `n_bars` dari `v_price_freshness`.
class MuatHargaController extends Notifier<StateMuat> {
  @override
  StateMuat build() => const MuatBelum();

  /// Memuat bar [ticker] (bawaan sekitar 5 tahun = 1.300 bar).
  Future<void> muat(String ticker, {int jumlah = 1300}) async {
    if (state is MuatBerjalan) return;
    state = const MuatBerjalan();
    try {
      final repo = ref.read(hargaRepositoryProvider);
      final bar = await repo.bar(ticker, jumlah: jumlah);
      final segar = await repo.kesegaran(ticker);
      if (!ref.mounted) return;
      state = MuatSelesai(RingkasanMuat(
        ticker: ticker,
        jumlahBar: bar.length,
        tanggalAwal: bar.isEmpty ? null : bar.first.tradeDate,
        tanggalAkhir: bar.isEmpty ? null : bar.last.tradeDate,
        nBarsView: segar?.nBars,
      ));
    } on PostgrestException catch (e) {
      if (ref.mounted) state = MuatGagal('${e.code ?? '-'}: ${e.message}');
    } on ParsingGalat catch (e) {
      if (ref.mounted) state = MuatGagal(e.toString());
    } catch (e) {
      if (ref.mounted) state = MuatGagal('Gagal memuat (${e.runtimeType})');
    }
  }
}

/// Controller tombol "Muat 5 tahun BBCA" di /cek.
final muatHargaControllerProvider =
    NotifierProvider<MuatHargaController, StateMuat>(MuatHargaController.new);
