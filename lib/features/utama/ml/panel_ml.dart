import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/ml/status_prediksi.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/watchlist/riwayat.dart';
import '../../../data/models/ml_model_info.dart';
import '../../../data/models/ml_prediction.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_honest_warning.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../bersama/saham_terpilih.dart';
import '../../watchlist/belum_ada_riwayat.dart';
import '../../watchlist/data_watchlist.dart';
import '../data_utama.dart';
import 'bar_pendorong.dart';
import 'data_ml.dart';
import 'format_ml.dart';

/// Panel ML (Utama, lebar 560). Sesuai kontrak data, BUKAN kanvas:
/// `prob_up` adalah peluang menyentuh batas ATAS lebih dulu, dibandingkan
/// dengan `base_rate` (sekitar 0,27), bukan dengan 0,5. Skor tidak pernah
/// tampil tanpa base rate, dan selalu satu layar dengan rekam jejak live,
/// peringatan, dan "Bukan saran investasi."
///
/// Status (aturan e): kosong = tidak ada prediksi; basi = tanggal prediksi
/// tertinggal dari `ref_date` harga; segar = sama. IHSG tidak punya model
/// yang lolos gate, jadi semua angkanya "-". Saham berriwayat < 60 bar
/// menampilkan "BELUM ADA RIWAYAT" (P7).
class PanelMl extends ConsumerWidget {
  /// Membuat panel untuk saham terpilih.
  const PanelMl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final nama = labelKode(kode);
    if (isIndeks(kode)) {
      return ZyPanel(judul: 'ML · $nama', child: const _IsiIhsg());
    }
    final riwayat = ref.watch(statusRiwayatProvider(kode));
    // Selama jumlah bar belum diketahui, jangan minta prediksi: saham yang
    // ternyata backfill tidak punya prediksi dan tidak perlu permintaannya.
    final menungguRiwayat = riwayat == null &&
        (ref.watch(kesegaranProvider(kode)).isLoading ||
            ref.watch(barUtamaProvider(kode)).isLoading);
    if (menungguRiwayat) {
      return ZyPanel(
        judul: 'ML · $nama',
        child: const _Sementara('Memuat riwayat harga…'),
      );
    }
    if (riwayat == StatusRiwayat.backfill) {
      return ZyPanel(judul: 'ML · $nama', child: BelumAdaRiwayat(kode: kode));
    }
    return _PanelSaham(kode: kode);
  }
}

class _PanelSaham extends ConsumerWidget {
  const _PanelSaham({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = labelKode(kode);
    final kelompok = ref.watch(kelompokModelProvider);
    final prediksi = ref.watch(prediksiMlProvider(kode));
    final acuan = ref.watch(tanggalAcuanProvider) ??
        ref.watch(kesegaranProvider(kode)).value?.refDate;

    final terbaru = prediksi.value?.firstOrNull;
    final status = prediksi.hasValue
        ? statusPrediksi(tanggalPrediksi: terbaru?.tradeDate, refDate: acuan)
        : null;

    return ZyPanel(
      judul: 'ML · $nama',
      aksi: status == null
          ? null
          : ZyStatusTag(status, label: 'PREDIKSI ${status.label}'),
      child: kelompok.when(
        loading: () => const _Sementara('Memuat model dan prediksi…'),
        error: (_, _) => const _Galat(
          judul: 'Data ML gagal dibaca',
          penjelasan: 'Tabel ml_model tidak bisa dibaca, jadi model produksi '
              'tidak bisa ditentukan.',
        ),
        data: (k) {
          if (k.produksi == null) {
            return _Isi(
              kelompok: k,
              kepala: const SizedBox.shrink(),
              badan: const ZyEmptyState(
                judul: 'Model produksi tidak ditemukan',
                penjelasan: 'Tidak ada model aktif berawalan ml-logit-ta-tb10 '
                    'di ml_model. Aplikasi tidak menebak model lain.',
                status: FreshnessStatus.kosong,
              ),
            );
          }
          return prediksi.when(
            loading: () => const _Sementara('Memuat prediksi…'),
            error: (_, _) => const _Galat(
              judul: 'Prediksi gagal dibaca',
              penjelasan: 'Tabel ml_prediction tidak bisa dibaca.',
            ),
            data: (daftar) => _Isi(
              kelompok: k,
              kepala: KepalaModelMl(model: k.produksi!, prediksi: daftar.firstOrNull),
              badan: daftar.isEmpty
                  ? ZyEmptyState(
                      judul: 'Belum ada prediksi untuk $nama',
                      penjelasan: 'Belum ada baris ml_prediction dari model '
                          'produksi untuk $nama. Cron 20:00 WIB menulis '
                          'prediksi untuk saham di watchlist aktif, dan saham '
                          'baru perlu riwayat harga lebih dulu. Aplikasi '
                          'tidak menebak angkanya.',
                      status: FreshnessStatus.kosong,
                    )
                  : _KartuPrediksi(p: daftar.first),
            ),
          );
        },
      ),
    );
  }
}

/// Isi panel: kepala model, badan (skor atau keadaan kosong), rekam jejak,
/// model lain dan kandidat, dan peringatan wajib.
class _Isi extends StatelessWidget {
  const _Isi({required this.kelompok, required this.kepala, required this.badan});

  final KelompokModel kelompok;
  final Widget kepala;
  final Widget badan;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        kepala,
        const SizedBox(height: 8),
        badan,
        const SizedBox(height: 8),
        const RekamJejakLive(),
        const SizedBox(height: 8),
        BagianModelLain(kelompok: kelompok),
        const SizedBox(height: 6),
        const Text(teksBukanSaran, style: ZyText.catatan),
      ],
    );
  }
}

/// Kepala panel ML: tag MODEL AKTIF, versi, horizon, dan tanggal prediksi.
class KepalaModelMl extends StatelessWidget {
  /// Membuat kepala untuk [model] dan [prediksi] terbaru (boleh null).
  const KepalaModelMl({required this.model, required this.prediksi, super.key});

  final MlModelInfo model;
  final MlPrediction? prediksi;

  @override
  Widget build(BuildContext context) {
    final horizon = prediksi?.horizonDays ?? model.horizonDays;
    final tgl = prediksi == null ? null : formatTanggal(prediksi!.tradeDate);
    final waktu = prediksi?.createdAt == null ? '' : ' · ${formatWib(prediksi!.createdAt)}';
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const ZyTag(ZyTagVarian.ml, label: 'MODEL AKTIF'),
        Text(model.version, style: ZyText.isiTabelAngka.copyWith(fontSize: 11.5)),
        Text(
          'Horizon ${horizon == null ? teksKosong : formatInt(horizon)} hari '
          'bursa · diperbarui ${tgl ?? teksKosong}$waktu',
          style: ZyText.catatan,
        ),
      ],
    );
  }
}

/// Kartu prediksi satu saham. Skor SELALU bersama base rate: bila base rate
/// kosong, skor tidak ditampilkan sama sekali.
class _KartuPrediksi extends StatelessWidget {
  const _KartuPrediksi({required this.p});

  final MlPrediction p;

  @override
  Widget build(BuildContext context) {
    final skor = teksSkor(p.probUp, p.baseRate);
    final selisih = teksSelisihBase(p.probUp, p.baseRate);
    final sinyal = labelSinyal(p.signal);
    final horizon = p.horizonDays == null ? '' : ' ${formatInt(p.horizonDays)} hari bursa';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: skor == null
              ? 'Skor tidak ditampilkan karena base rate kosong'
              : '$skor, sinyal ${sinyal.kata.toLowerCase()}',
          excludeSemantics: true,
          child: Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                skor ?? 'Skor: $teksKosong (base rate kosong, skor tidak ditampilkan tanpa pembandingnya)',
                style: ZyText.judulIsi.copyWith(color: ZyColors.text),
              ),
              if (skor != null)
                Text(
                  sinyal.teks,
                  style: ZyText.isiTabelAngka.copyWith(
                    color: sinyal.warna,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (selisih != null) Text(selisih, style: ZyText.catatan),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Ini peluang menyentuh batas atas lebih dulu daripada batas bawah '
          'dalam$horizon, bukan peluang harga naik. Sinyal ${sinyal.kata}: '
          '${sinyal.arti}.',
          style: ZyText.catatan,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 16,
          runSpacing: 2,
          children: [
            Text('Batas atas ${teksBatasAtas(p.upperPct)}',
                style: ZyText.isiTabelAngka.copyWith(fontSize: 11.5)),
            Text('Batas bawah ${teksBatasBawah(p.lowerPct)}',
                style: ZyText.isiTabelAngka.copyWith(fontSize: 11.5)),
            const Text('dari harga penutupan', style: ZyText.catatan),
          ],
        ),
        const SizedBox(height: 8),
        BarPendorong(drivers: p.drivers),
      ],
    );
  }
}

/// Rekam jejak live model produksi. Jumlah dihitung dari data, bukan ditulis
/// tetap.
/// Rekam jejak live model produksi (lihat [teksRekamJejak]).
class RekamJejakLive extends ConsumerWidget {
  /// Membuat kartu rekam jejak live.
  const RekamJejakLive({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rj = ref.watch(rekamJejakProvider);
    return rj.when(
      loading: () => const _Sementara('Rekam jejak live: memuat…'),
      error: (_, _) => const ZyHonestWarning(
        judul: 'REKAM JEJAK',
        pesan: 'Rekam jejak live tidak bisa dibaca dari ml_prediction. '
            'Skor di atas jangan dinilai tanpa rekam jejaknya.',
      ),
      data: (r) => ZyHonestWarning(pesan: teksRekamJejak(r)),
    );
  }
}

/// Model aktif selain produksi dan kandidat. Tag GAGAL GATE TIDAK pernah
/// ditampilkan di sini: bentuk `metrics.gate` belum diketahui (PERLU DICEK),
/// jadi hanya ditulis "gate: PERLU DICEK" dan, di mode debug, JSON mentahnya.
class BagianModelLain extends StatelessWidget {
  /// Membuat bagian untuk [kelompok].
  const BagianModelLain({required this.kelompok, super.key});

  /// Model yang sudah dikelompokkan.
  final KelompokModel kelompok;

  @override
  Widget build(BuildContext context) {
    if (kelompok.lainAktif.isEmpty && kelompok.kandidat.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Model lain', style: ZyText.catatan.copyWith(color: ZyColors.dim)),
        const SizedBox(height: 2),
        for (final m in kelompok.lainAktif) BarisModel(model: m, kandidat: false),
        for (final m in kelompok.kandidat) BarisModel(model: m, kandidat: true),
        const SizedBox(height: 2),
        const Text(
          'Aktivasi kandidat manual lewat repo, bukan dari aplikasi ini.',
          style: ZyText.catatan,
        ),
      ],
    );
  }
}

/// Satu baris model. `ml-rev10` diberi label "perkiraan mekanis dari jalur
/// harga 5 hari", bukan akurasi model (temuan Fase 0 bagian 5); angka AUC-nya
/// tidak ditampilkan.
class BarisModel extends StatelessWidget {
  /// Membuat baris untuk [model].
  const BarisModel({required this.model, required this.kandidat, super.key});

  /// Model yang ditampilkan.
  final MlModelInfo model;

  /// Apakah model kandidat (tag KANDIDAT) atau aktif (tag MODEL AKTIF).
  final bool kandidat;

  bool get _rev10 => model.version.startsWith('ml-rev10');

  @override
  Widget build(BuildContext context) {
    final gate = model.metrics?['gate'];
    final horizon = model.horizonDays;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              kandidat
                  ? const ZyTag(ZyTagVarian.kandidat)
                  : const ZyTag(ZyTagVarian.ml, label: 'MODEL AKTIF'),
              Text(model.version, style: ZyText.isiTabelAngka.copyWith(fontSize: 11)),
              Text(
                'horizon ${horizon == null ? teksKosong : formatInt(horizon)} hari · '
                'dilatih ${formatTanggal(model.trainedAt)}',
                style: ZyText.catatan,
              ),
              if (kandidat && gate != null)
                Text('gate: PERLU DICEK', style: ZyText.catatan.copyWith(color: ZyColors.warn)),
            ],
          ),
          if (_rev10)
            const Text(
              '* perkiraan mekanis dari jalur harga 5 hari, bukan akurasi model',
              style: ZyText.catatan,
            ),
          if (kDebugMode && kandidat && gate != null)
            Text(
              'debug metrics.gate: ${_potong(jsonEncode(gate), 300)}',
              style: ZyText.catatan.copyWith(fontSize: 10),
            ),
        ],
      ),
    );
  }

  static String _potong(String s, int maks) =>
      s.length <= maks ? s : '${s.substring(0, maks)}…';
}

/// Panel ML untuk IHSG: market_signal kosong (tidak ada model IHSG yang lolos
/// gate), jadi semua angka "-" dengan keterangan.
class _IsiIhsg extends ConsumerWidget {
  const _IsiIhsg();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sinyal = ref.watch(sinyalPasarProvider);
    return sinyal.when(
      loading: () => const _Sementara('Memuat sinyal pasar…'),
      error: (_, _) => const _Galat(
        judul: 'Sinyal pasar gagal dibaca',
        penjelasan: 'Tabel market_signal tidak bisa dibaca.',
      ),
      data: (baris) {
        if (baris.isNotEmpty) {
          return ZyEmptyState(
            judul: 'market_signal berisi ${formatInt(baris.length)} baris',
            penjelasan: 'Tampilan sinyal IHSG belum dibuat. Aplikasi tidak '
                'menampilkan angka yang belum punya tampilan.',
            status: FreshnessStatus.sebagian,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ZyTag(ZyTagVarian.kosong, label: 'MODEL: -'),
                Text('Horizon: - · diperbarui: -', style: ZyText.catatan),
              ],
            ),
            const SizedBox(height: 8),
            for (final (label, nilai) in const [
              ('Peluang menyentuh batas atas lebih dulu', teksKosong),
              ('Base rate', teksKosong),
              ('Batas atas / bawah', teksKosong),
              ('Rekam jejak live', teksKosong),
            ])
              _BarisKosong(label: label, nilai: nilai),
            const SizedBox(height: 8),
            const ZyEmptyState(
              judul: 'Belum ada model IHSG yang lolos gate',
              penjelasan: 'market_signal masih kosong: satu-satunya model IHSG '
                  'adalah kandidat yang gagal gate. Semua angka ditulis "-", '
                  'bukan 0.',
              status: FreshnessStatus.kosong,
            ),
            const SizedBox(height: 6),
            const Text(teksBukanSaran, style: ZyText.catatan),
          ],
        );
      },
    );
  }
}

class _BarisKosong extends StatelessWidget {
  const _BarisKosong({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 3),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: ZyText.isiTabel.copyWith(color: ZyColors.dim)),
            ),
            Text(nilai, style: ZyText.isiTabelAngka.copyWith(color: ZyColors.dim)),
          ],
        ),
      );
}

class _Sementara extends StatelessWidget {
  const _Sementara(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(4),
        child: Text(teks, style: ZyText.catatan),
      );
}

class _Galat extends StatelessWidget {
  const _Galat({required this.judul, required this.penjelasan});

  final String judul;
  final String penjelasan;

  @override
  Widget build(BuildContext context) => ZyEmptyState(
        judul: judul,
        penjelasan: penjelasan,
        tag: const ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
      );
}
