import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/format/format_angka.dart';
import '../../core/ml/kalibrasi.dart';
import '../../core/ml/status_kalibrasi.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_honest_warning.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import '../utama/ml/format_ml.dart' show teksBukanSaran;
import 'data_kalibrasi.dart';
import 'format_kalibrasi.dart';

/// Status panel dari [data] dan tanggal acuan harga [refDate].
FreshnessStatus statusPanelKalibrasi(DataKalibrasi data, DateTime? refDate) =>
    statusKalibrasi(
      modelDimatikan: data.modelDimatikan,
      adaModel: data.versiModel != null,
      dipakai: data.hasil.dipakai,
      tidakDipakai: data.hasil.tidakDipakai,
      sampelKecil: data.hasil.terlaluSedikit,
      hasilTerbaru: data.hasilTerbaru,
      refDate: refDate,
    );

/// Panel "ML · kalibrasi skor" (Detail, di bawah riwayat prediksi). Ukuran
/// LINTAS SAHAM untuk satu model produksi, bukan per saham: tidak berubah
/// mengikuti saham terpilih, dan keterangannya selalu menyebut "semua saham".
/// Tampilan tersedia untuk kelima status, ditambah keadaan memuat dan galat.
class PanelKalibrasiMl extends ConsumerWidget {
  /// Membuat panel.
  const PanelKalibrasiMl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kalibrasi = ref.watch(kalibrasiMlProvider);
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final refDate = ref.watch(tanggalAcuanProvider);
    return kalibrasi.when(
      loading: () => const ZyPanel(
        judul: 'ML · kalibrasi skor',
        child: Padding(
          padding: EdgeInsets.all(4),
          child: Text('Memuat kalibrasi…', style: ZyText.catatan),
        ),
      ),
      error: (_, _) => const ZyPanel(
        judul: 'ML · kalibrasi skor',
        child: ZyEmptyState(
          judul: 'Kalibrasi gagal dibaca',
          penjelasan: 'Data prediksi selesai tidak bisa dibaca dari database. '
              'Ini galat baca, bukan berarti tidak ada data.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
      ),
      data: (data) => IsiPanelKalibrasi(
        data: data,
        status: statusPanelKalibrasi(data, refDate),
        contoh: contoh,
      ),
    );
  }
}

/// Isi panel untuk [data] dan [status] tertentu. Dipisah dari pembacaan
/// provider supaya tiap status bisa diuji langsung.
class IsiPanelKalibrasi extends StatelessWidget {
  /// Membuat isi panel.
  const IsiPanelKalibrasi({
    required this.data,
    required this.status,
    this.contoh = false,
    super.key,
  });

  /// Data kalibrasi.
  final DataKalibrasi data;

  /// Status panel.
  final FreshnessStatus status;

  /// Data contoh (tag CONTOH).
  final bool contoh;

  @override
  Widget build(BuildContext context) {
    return ZyPanel(
      judul: 'ML · kalibrasi skor',
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (contoh) ...[
            const ZyTag(ZyTagVarian.ml, label: 'CONTOH'),
            const SizedBox(width: 4),
          ],
          ZyStatusTag(status),
        ],
      ),
      child: switch (status) {
        FreshnessStatus.dimatikan => const ZyEmptyState(
            judul: 'Model produksi dimatikan',
            penjelasan: 'Model berawalan ml-logit-ta-tb10 ada di ml_model '
                'tetapi tidak aktif, jadi tidak ada kalibrasi yang dihitung. '
                'Aplikasi tidak memakai model lain sebagai gantinya.',
            status: FreshnessStatus.dimatikan,
          ),
        FreshnessStatus.kosong => ZyEmptyState(
            judul: data.versiModel == null
                ? 'Model produksi tidak ditemukan'
                : 'Belum ada prediksi selesai',
            penjelasan: data.versiModel == null
                ? 'Tidak ada model aktif berawalan ml-logit-ta-tb10 di '
                    'ml_model. Aplikasi tidak menebak model lain.'
                : 'Belum ada prediksi ${data.versiModel} yang hasil '
                    'nyatanya terisi (baru terisi setelah hari ke-10). Semua '
                    'angka ditulis "-", bukan 0.',
            status: FreshnessStatus.kosong,
          ),
        _ => _Badan(data: data, status: status),
      },
    );
  }
}

class _Badan extends StatelessWidget {
  const _Badan({required this.data, required this.status});

  final DataKalibrasi data;
  final FreshnessStatus status;

  @override
  Widget build(BuildContext context) {
    final h = data.hasil;
    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(teksCakupan(data.versiModel), style: ZyText.isiTabelAngka),
        const SizedBox(height: 4),
        Text(teksPenjelasanKalibrasi(h), style: ZyText.catatan),
        const SizedBox(height: 8),
        GrafikKalibrasi(hasil: h),
        const SizedBox(height: 4),
        Text(teksAcuan(h), style: ZyText.catatan),
        const SizedBox(height: 8),
        TabelKalibrasi(hasil: h),
        const SizedBox(height: 6),
        Text(teksTidakDipakai(h), style: ZyText.catatan),
        if (h.terlaluSedikit) ...[
          const SizedBox(height: 6),
          ZyHonestWarning(judul: 'SAMPEL KECIL', pesan: teksSampelKecil(h)),
        ],
        const SizedBox(height: 6),
        const Text(teksEvaluasiHistoris, style: ZyText.catatan),
        const SizedBox(height: 2),
        const Text(teksBukanSaran, style: ZyText.catatan),
      ],
    );
    // Basi: diredupkan, bukan disembunyikan.
    return status == FreshnessStatus.basi ? Opacity(opacity: 0.6, child: isi) : isi;
  }
}

/// Tabel per bin: skor, n, tersentuh, proporsi, selang 95%. Bin tanpa data
/// ditulis "-" pada proporsi dan selang, dan "0" pada n (nol sungguhan).
class TabelKalibrasi extends StatelessWidget {
  /// Membuat tabel.
  const TabelKalibrasi({required this.hasil, super.key});

  /// Hasil kalibrasi.
  final HasilKalibrasi hasil;

  @override
  Widget build(BuildContext context) {
    const kepala = ZyText.catatan;
    Widget sel(String t, {TextStyle? gaya, TextAlign rata = TextAlign.right}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(t, textAlign: rata, style: gaya ?? ZyText.isiTabelRapat),
        );
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.5),
        1: FlexColumnWidth(0.7),
        2: FlexColumnWidth(1.0),
        3: FlexColumnWidth(1.1),
        4: FlexColumnWidth(1.2),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: ZyColors.line)),
          ),
          children: [
            sel('Skor', gaya: kepala, rata: TextAlign.left),
            sel('n', gaya: kepala),
            sel('Tersentuh', gaya: kepala),
            sel('Proporsi', gaya: kepala),
            sel('Selang 95%', gaya: kepala),
          ],
        ),
        for (final b in hasil.bin)
          TableRow(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
            ),
            children: [
              sel(teksRentangBin(b), rata: TextAlign.left),
              sel(formatInt(b.n)),
              sel(b.kosong ? teksKosong : formatInt(b.tersentuh)),
              sel(teksProporsiBin(b.proporsi)),
              sel(teksSelangBin(b.interval)),
            ],
          ),
      ],
    );
  }
}

/// Grafik batang kolom penuh per bin: tinggi batang = proporsi tersentuh,
/// garis tegak = selang Wilson 95%. Garis putus = base rate rata-rata, garis
/// titik = proporsi keseluruhan (dibedakan oleh pola garis, bukan warna).
/// Bin tanpa data diberi tanda "-" di dasar. Dibaca layar lewat satu label
/// Semantics yang menyebut tiap nilai.
class GrafikKalibrasi extends StatelessWidget {
  /// Membuat grafik.
  const GrafikKalibrasi({required this.hasil, this.tinggi = 132, super.key});

  /// Hasil kalibrasi.
  final HasilKalibrasi hasil;

  /// Tinggi area gambar.
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: teksSemantikKalibrasi(hasil),
      excludeSemantics: true,
      child: SizedBox(
        height: tinggi,
        width: double.infinity,
        child: CustomPaint(painter: PelukisKalibrasi(hasil)),
      ),
    );
  }
}

/// Pelukis [GrafikKalibrasi]. Skala vertikal 0 sampai 100% tetap (bukan
/// menyesuaikan data), supaya tinggi batang antarbin sebanding.
class PelukisKalibrasi extends CustomPainter {
  /// Membuat pelukis.
  const PelukisKalibrasi(this.hasil);

  /// Hasil kalibrasi.
  final HasilKalibrasi hasil;

  static const double _tinggiLabel = 26;
  static const double _lebarSumbu = 30;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Rect.fromLTRB(
      _lebarSumbu,
      4,
      size.width,
      size.height - _tinggiLabel,
    );
    if (area.width <= 0 || area.height <= 0) return;
    double y(double pecahan) => area.bottom - pecahan.clamp(0.0, 1.0) * area.height;

    // Kisi dan label sumbu: 0, 25, 50, 75, 100%.
    final garis = Paint()
      ..color = ZyColors.gridLine
      ..strokeWidth = 1;
    for (final t in const [0.0, 0.25, 0.5, 0.75, 1.0]) {
      canvas.drawLine(Offset(area.left, y(t)), Offset(area.right, y(t)), garis);
      _teks(
        canvas,
        '${formatInt(t * 100)}%',
        Offset(0, y(t) - 6),
        lebar: _lebarSumbu - 4,
        rata: TextAlign.right,
      );
    }

    final kolom = area.width / hasil.bin.length;
    final batang = Paint()..color = ZyColors.ml.withValues(alpha: 0.55);
    final tepi = Paint()
      ..color = ZyColors.ml
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final selang = Paint()
      ..color = ZyColors.textBright
      ..strokeWidth = 1.5;

    for (final b in hasil.bin) {
      final x0 = area.left + b.indeks * kolom;
      final tengah = x0 + kolom / 2;
      // Label bawah: awal skor dan n. Bin kosong: n "0" dan "-" di dasar.
      _teks(canvas, formatDesimal(b.bawah, 2), Offset(x0, area.bottom + 3),
          lebar: kolom, rata: TextAlign.center);
      _teks(canvas, 'n${formatInt(b.n)}', Offset(x0, area.bottom + 14),
          lebar: kolom, rata: TextAlign.center);
      final p = b.proporsi;
      if (p == null) {
        _teks(canvas, teksKosong, Offset(x0, area.bottom - 14),
            lebar: kolom, rata: TextAlign.center);
        continue;
      }
      // Batang memenuhi kolom (jarak 1 px di tiap sisi), tanpa celah lebar.
      final persegi = Rect.fromLTRB(x0 + 1, y(p), x0 + kolom - 1, area.bottom);
      canvas.drawRect(persegi, batang);
      canvas.drawRect(persegi, tepi);
      final i = b.interval;
      if (i != null) {
        canvas.drawLine(Offset(tengah, y(i.bawah)), Offset(tengah, y(i.atas)), selang);
        canvas.drawLine(Offset(tengah - 3, y(i.bawah)), Offset(tengah + 3, y(i.bawah)), selang);
        canvas.drawLine(Offset(tengah - 3, y(i.atas)), Offset(tengah + 3, y(i.atas)), selang);
      }
    }

    // Garis acuan: base rate (putus) dan proporsi keseluruhan (titik).
    final base = hasil.baseRateRata;
    if (base != null) {
      _garisPola(canvas, y(base), area, ZyColors.warn, putus: 6, jeda: 4);
    }
    final semua = hasil.proporsiKeseluruhan;
    if (semua != null) {
      _garisPola(canvas, y(semua), area, ZyColors.accent, putus: 1.5, jeda: 3);
    }
  }

  void _garisPola(
    Canvas canvas,
    double yy,
    Rect area,
    Color warna, {
    required double putus,
    required double jeda,
  }) {
    final cat = Paint()
      ..color = warna
      ..strokeWidth = 1.5;
    var x = area.left;
    while (x < area.right) {
      final akhir = (x + putus).clamp(area.left, area.right);
      canvas.drawLine(Offset(x, yy), Offset(akhir, yy), cat);
      x += putus + jeda;
    }
  }

  void _teks(
    Canvas canvas,
    String teks,
    Offset posisi, {
    required double lebar,
    required TextAlign rata,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: teks,
        style: ZyText.catatan.copyWith(fontSize: 9, height: 1),
      ),
      textAlign: rata,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(minWidth: lebar, maxWidth: lebar);
    tp.paint(canvas, posisi);
  }

  @override
  bool shouldRepaint(PelukisKalibrasi lama) => lama.hasil != hasil;
}
