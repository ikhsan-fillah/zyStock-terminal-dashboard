import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../core/watchlist/riwayat.dart';
import '../shell/saham_terpilih.dart';
import '../watchlist/belum_ada_riwayat.dart';
import '../watchlist/data_watchlist.dart';
import 'panel_chart.dart';
import 'panel_watchlist.dart';
import 'tabel_pemindai.dart';

/// Ukuran tata letak Utama (PUTUSAN, Lampiran C.3), dalam piksel logis.
abstract final class UkuranUtama {
  /// Tinggi baris 1 (watchlist | chart | analisa swing).
  static const double tinggiBaris1 = 580;

  /// Tinggi baris 2 (ringkasan teknikal | ML | berita).
  static const double tinggiBaris2 = 340;

  /// Lebar kolom watchlist dan ringkasan teknikal.
  static const double kolomKiri = 290;

  /// Lebar kolom analisa swing.
  static const double lebarSwing = 370;

  /// Lebar kolom ML.
  static const double lebarMl = 560;

  /// Jarak antarpanel.
  static const double jarak = 6;
}

/// Layar Utama, dibuka pada IHSG. Semua panel mengikuti saham terpilih.
///
/// Baris 1 (580): watchlist 290 | chart fleksibel | analisa swing 370.
/// Baris 2 (340): ringkasan teknikal 290 | ML 560 | berita fleksibel.
/// Baris 3: pemindai watchlist. Layar boleh panjang dan digulir.
class LayarUtama extends ConsumerWidget {
  /// Membuat layar Utama.
  const LayarUtama({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final nama = labelKode(kode);
    const j = UkuranUtama.jarak;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(j),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: UkuranUtama.tinggiBaris1,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(width: UkuranUtama.kolomKiri, child: PanelWatchlist()),
                const SizedBox(width: j),
                const Expanded(child: PanelChart()),
                const SizedBox(width: j),
                SizedBox(
                  width: UkuranUtama.lebarSwing,
                  child: _PanelFase(
                    judul: 'Analisa swing',
                    nama: nama,
                    judulKosong: 'Belum ada analisa swing untuk $nama',
                    penjelasan: 'Analisa swing dijalankan manual di Claude Code; '
                        'tombol dan hasilnya dibuat di P12.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: j),
          SizedBox(
            height: UkuranUtama.tinggiBaris2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: UkuranUtama.kolomKiri,
                  child: _PanelFase(
                    judul: 'Ringkasan teknikal',
                    nama: nama,
                    judulKosong: 'Ringkasan teknikal $nama belum tersedia',
                    penjelasan: 'Tujuh indikator (MA, RSI, MACD, ATR, volume, '
                        'support/resist) dibuat di P9.',
                  ),
                ),
                const SizedBox(width: j),
                SizedBox(
                  width: UkuranUtama.lebarMl,
                  child: _PanelMl(kode: kode, nama: nama),
                ),
                const SizedBox(width: j),
                Expanded(
                  child: _PanelFase(
                    judul: 'Berita',
                    nama: nama,
                    judulKosong: 'Pengambilan berita dimatikan',
                    penjelasan: 'Pengambilan berita dimatikan (market-ml v7), '
                        'jadi tabel berita kosong. Panel diisi di P13.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: j),
          const TabelPemindai(),
        ],
      ),
    );
  }
}

/// Panel yang isinya dikerjakan di tahap berikutnya: status kosong dengan
/// alasan spesifik dan tag FASE BERIKUTNYA (hanya selama pengembangan).
class _PanelFase extends StatelessWidget {
  const _PanelFase({
    required this.judul,
    required this.nama,
    required this.judulKosong,
    required this.penjelasan,
  });

  final String judul;
  final String nama;
  final String judulKosong;
  final String penjelasan;

  @override
  Widget build(BuildContext context) => ZyPanel(
        judul: '$judul · $nama',
        child: ZyEmptyState(
          judul: judulKosong,
          penjelasan: penjelasan,
          status: FreshnessStatus.kosong,
          tag: const ZyTag(ZyTagVarian.faseBerikutnya),
        ),
      );
}

/// Panel ML. Saham yang riwayatnya belum cukup (< 60 bar) menampilkan
/// "BELUM ADA RIWAYAT" dengan tombol salin permintaan backfill; selain itu
/// isinya dikerjakan di P10.
class _PanelMl extends ConsumerWidget {
  const _PanelMl({required this.kode, required this.nama});

  final String kode;
  final String nama;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backfill = !isIndeks(kode) &&
        ref.watch(statusRiwayatProvider(kode)) == StatusRiwayat.backfill;
    if (!backfill) {
      return _PanelFase(
        judul: 'ML',
        nama: nama,
        judulKosong: 'Belum ada prediksi ML untuk $nama',
        penjelasan: 'Prediksi dan rekam jejak model dibuat di P10.',
      );
    }
    return ZyPanel(
      judul: 'ML · $nama',
      child: BelumAdaRiwayat(kode: kode),
    );
  }
}
