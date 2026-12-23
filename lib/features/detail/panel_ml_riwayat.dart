import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/ml/status_prediksi.dart';
import '../../core/status/freshness_status.dart';
import '../../core/watchlist/riwayat.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_text.dart';
import '../../bersama/saham_terpilih.dart';
import '../utama/data_utama.dart';
import '../utama/ml/data_ml.dart';
import '../utama/ml/format_ml.dart';
import '../utama/ml/panel_ml.dart';
import '../utama/ml/tabel_riwayat.dart';
import '../watchlist/belum_ada_riwayat.dart';
import '../watchlist/data_watchlist.dart';
import '../../core/chat/panel_chat.dart';
import '../chat/tampilan/tombol_tanya.dart';

/// Panel "ML · riwayat prediksi" (Detail, lebar 420): skor terbaru bersama
/// base rate, tabel 6 baris terakhir (Tanggal, Skor / base, Arah, Hasil 10H;
/// yang belum selesai "berjalan"), rekam jejak live, dan "Bukan saran
/// investasi." Memakai hasil P10. Skor tidak pernah tampil tanpa base rate.
/// IHSG: "-" (tidak ada model IHSG yang lolos gate).
class PanelMlRiwayat extends ConsumerWidget {
  /// Membuat panel untuk saham terpilih.
  const PanelMlRiwayat({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final nama = labelKode(kode);
    final judul = 'ML · riwayat prediksi · $nama';

    if (isIndeks(kode)) {
      return ZyPanel(
        judul: judul,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(teksKosong, style: ZyText.isiTabelAngka),
            SizedBox(height: 6),
            ZyEmptyState(
              judul: 'Belum ada model IHSG yang lolos gate',
              penjelasan: 'Tidak ada riwayat prediksi untuk IHSG. Semua angka '
                  'ditulis "-", bukan 0.',
              status: FreshnessStatus.kosong,
            ),
          ],
        ),
      );
    }

    final riwayat = ref.watch(statusRiwayatProvider(kode));
    final menunggu = riwayat == null &&
        (ref.watch(kesegaranProvider(kode)).isLoading ||
            ref.watch(barUtamaProvider(kode)).isLoading);
    if (menunggu) {
      return ZyPanel(
        judul: judul,
        child: const Padding(
          padding: EdgeInsets.all(4),
          child: Text('Memuat riwayat harga…', style: ZyText.catatan),
        ),
      );
    }
    if (riwayat == StatusRiwayat.backfill) {
      return ZyPanel(judul: judul, child: BelumAdaRiwayat(kode: kode));
    }

    final kelompok = ref.watch(kelompokModelProvider);
    final prediksi = ref.watch(prediksiMlProvider(kode));
    final acuan = ref.watch(tanggalAcuanProvider) ??
        ref.watch(kesegaranProvider(kode)).value?.refDate;
    final terbaru = prediksi.value?.firstOrNull;
    final status = prediksi.hasValue
        ? statusPrediksi(tanggalPrediksi: terbaru?.tradeDate, refDate: acuan)
        : null;

    return ZyPanel(
      judul: judul,
      aksi: AksiDenganTanya(
        PanelChat.skorMl,
        aksi: status == null
            ? null
            : ZyStatusTag(status, label: 'PREDIKSI ${status.label}'),
      ),
      child: kelompok.when(
        loading: () => const _Teks('Memuat model dan prediksi…'),
        error: (_, _) => const _Galat('Data ML gagal dibaca'),
        data: (k) {
          if (k.produksi == null) {
            return const ZyEmptyState(
              judul: 'Model produksi tidak ditemukan',
              penjelasan: 'Tidak ada model aktif berawalan ml-logit-ta-tb10 di '
                  'ml_model. Aplikasi tidak menebak model lain.',
              status: FreshnessStatus.kosong,
            );
          }
          return prediksi.when(
            loading: () => const _Teks('Memuat prediksi…'),
            error: (_, _) => const _Galat('Prediksi gagal dibaca'),
            data: (daftar) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (daftar.isEmpty)
                  ZyEmptyState(
                    judul: 'Belum ada prediksi untuk $nama',
                    penjelasan: teksMenungguPrediksi,
                    status: FreshnessStatus.kosong,
                  )
                else ...[
                  Text(
                    teksSkor(daftar.first.probUp, daftar.first.baseRate) ??
                        'Skor: $teksKosong (base rate kosong, skor tidak '
                            'ditampilkan tanpa pembandingnya)',
                    style: ZyText.isiTabelRapat,
                  ),
                  const SizedBox(height: 6),
                  TabelRiwayatPrediksi(prediksi: daftar),
                ],
                const SizedBox(height: 8),
                const RekamJejakLive(),
                const SizedBox(height: 6),
                const Text(teksBukanSaran, style: ZyText.catatan),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Teks extends StatelessWidget {
  const _Teks(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.all(4), child: Text(teks, style: ZyText.catatan));
}

class _Galat extends StatelessWidget {
  const _Galat(this.judul);

  final String judul;

  @override
  Widget build(BuildContext context) => ZyEmptyState(
        judul: judul,
        penjelasan: 'Data ML tidak bisa dibaca dari database.',
        tag: const ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
      );
}
