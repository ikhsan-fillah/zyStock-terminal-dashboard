/// Dialog konfirmasi analisa dengan Claude (artboard 3d, keadaan 2): lapisan
/// di atas kolom tengah halaman Analisa swing, digerakkan oleh keadaan
/// [AnalisaBKonfirmasi] (bukan rute).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../data_swing.dart';
import '../panel_minta_analisa.dart';
import '../pemeriksaan.dart';
import 'pemeriksaan_analisa_b.dart';
import 'analisa_b_notifier.dart';
import 'data_pendukung_analisa_b.dart';
import 'format_analisa_b.dart';
import 'keadaan_analisa_b.dart';

/// Menaruh dialog konfirmasi di atas [child] selama keadaan konfirmasi.
class LapisanKonfirmasiAnalisaB extends ConsumerWidget {
  /// Membuat lapisan.
  const LapisanKonfirmasiAnalisaB({required this.child, super.key});

  /// Isi di bawah dialog.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keadaan = ref.watch(analisaBProvider);
    final konfirmasi = keadaan is AnalisaBKonfirmasi ? keadaan : null;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(excluding: konfirmasi != null, child: child),
        if (konfirmasi != null)
          ColoredBox(
            color: ZyColors.bg0.withValues(alpha: 0.82),
            child: Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(10, 40, 10, 10),
                child: _Dialog(keadaan: konfirmasi),
              ),
            ),
          ),
      ],
    );
  }
}

class _Dialog extends ConsumerWidget {
  const _Dialog({required this.keadaan});

  final AnalisaBKonfirmasi keadaan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = keadaan.ticker;
    final nama = labelKode(kode);
    // Harga, Berita, Fundamental, dan Teknikal saham sama dengan chip panel.
    // Skor ML dan broker memakai pemilihan data alur B (tanggal acuan, batch
    // 7D), bukan pemeriksaan cara manual.
    final periksa = ref.watch(pemeriksaanAnalisaBProvider(kode)).baris;
    final pendukung = ref.watch(pendukungAnalisaBProvider(kode));
    final data = [
      periksa[0],
      _barisMl(pendukung),
      _barisBroker(pendukung),
      ...periksa.skip(3),
    ];
    final lama = ref.watch(swingTerbaruProvider(kode)).value;
    final n = ref.read(analisaBProvider.notifier);
    final terpakai = keadaan.terpakaiHariIni;
    // G5: kuota penuh, tombol jalankan mati dengan alasan tertulis.
    final penuh = terpakai != null && terpakai >= batasHarianAnalisaB;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): n.batalkanKonfirmasi,
      },
      child: Focus(
        autofocus: true,
        child: Semantics(
          container: true,
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: 'Konfirmasi analisa dengan Claude',
          child: Container(
            constraints: const BoxConstraints(maxWidth: 622),
            // DD81, artboard 07d.
            decoration: BoxDecoration(
              color: ZyColors.panel,
              border: Border.all(color: ZyColors.chatTanyaGaris),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: ZyColors.bg0.withValues(alpha: 0.5),
                  offset: const Offset(0, 12),
                  blurRadius: 40,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jalankan analisa $nama dengan Claude Code?',
                        style: ZyText.isiTabel.copyWith(
                          color: ZyColors.textBright,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Susunan kalimat: PUTUSAN Ikhsan 16 Des 2026.
                      const Text(
                        'Berjalan di laptop ini. Data disusun zyStock; level, '
                        'pola, dan berita ikut dikirim bila ada.',
                        style: ZyText.catatan,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: ZyColors.line),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Baris(
                        label: 'Data yang dipakai',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [for (final b in data) _BarisData(b)],
                        ),
                      ),
                      _Baris.teks('Model', '$namaModelAnalisaB (Claude Code)'),
                      _Baris.teks(
                        'Perkiraan waktu',
                        'Sekitar 25 detik (uji 15 Des: 21 sampai 25 detik). '
                            'Batas ${batasWaktuAnalisaB.inMinutes} menit.',
                      ),
                      _Baris.teks(
                        'Biaya',
                        'Memakai kuota langganan Claude, dibagi dengan chat dan '
                            'Claude Code lain. Tanpa tagihan API.',
                      ),
                      _Baris.teks(
                        'Kuota zyStock',
                        'Batas $batasHarianAnalisaB analisa per hari (WIB). '
                            'Hari ini ${terpakai ?? '-'} dari '
                            '$batasHarianAnalisaB terpakai.',
                      ),
                      _Baris.teks(
                        'Hasil',
                        lama == null
                            ? 'Baris analisa baru.'
                            : 'Baris analisa baru. Analisa '
                                  '${formatTanggal(lama.tanggal)} tidak dihapus '
                                  'dan ditautkan sebagai analisa lama.',
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: ZyColors.warnBoxBg,
                          border: Border.all(color: ZyColors.warnBoxLine),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          'Hasilnya skenario edukatif dan teknis, bukan saran '
                          'investasi. App harus tetap terbuka sampai selesai.',
                          style: ZyText.catatan.copyWith(
                            color: ZyColors.warnBoxText,
                          ),
                        ),
                      ),
                      if (penuh) ...[
                        const SizedBox(height: 6),
                        const Text(
                          'Batas harian penuh, analisa tidak bisa dijalankan '
                          'hari ini.',
                          style: ZyText.catatan,
                        ),
                      ],
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: ZyColors.line),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TombolSalinSwing(
                        kode: kode,
                        varian: ZyButtonVarian.sekunder,
                        label: 'Salin permintaan (cara lama)',
                        sesudah: n.batalkanKonfirmasi,
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ZyButton(
                            label: 'Batal',
                            onPressed: n.batalkanKonfirmasi,
                          ),
                          ZyButton(
                            label: 'Jalankan analisa',
                            varian: ZyButtonVarian.claude,
                            semanticLabel:
                                'Jalankan analisa $nama dengan Claude',
                            onPressed: penuh ? null : n.konfirmasi,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris sumber yang belum bisa dinilai (memuat, gagal, atau acuan ditolak);
/// null bila data pendukung sudah terbaca dengan tanggal acuan.
BarisPeriksa? _barisBelumSiap(
  String label,
  AsyncValue<PendukungAnalisaB> data,
) {
  if (data.hasError) {
    return BarisPeriksa(
      label: label,
      status: FreshnessStatus.kosong,
      tagLabel: 'GAGAL DIBACA',
      keterangan: 'gagal dibaca',
    );
  }
  final d = data.value;
  if (d == null) {
    return BarisPeriksa(label: label, status: null, keterangan: 'Memuat…');
  }
  if (d.tanggalAcuan == null) {
    return BarisPeriksa(
      label: label,
      status: FreshnessStatus.kosong,
      keterangan:
          '$teksKosong · data harga belum memenuhi syarat, analisa akan '
          'ditolak',
    );
  }
  return null;
}

BarisPeriksa _barisMl(AsyncValue<PendukungAnalisaB> data) {
  const label = 'Skor ML model aktif';
  final belum = _barisBelumSiap(label, data);
  if (belum != null) return belum;
  final d = data.requireValue;
  if (d.mlGagal) {
    return const BarisPeriksa(
      label: label,
      status: FreshnessStatus.kosong,
      tagLabel: 'GAGAL DIBACA',
      keterangan: 'gagal dibaca · tidak dikirim',
    );
  }
  final tanggal = formatTanggal(d.tanggalAcuan);
  return BarisPeriksa(
    label: label,
    status: d.ml == null ? FreshnessStatus.kosong : FreshnessStatus.segar,
    keterangan: d.ml == null
        ? 'tidak ada untuk $tanggal · tidak dikirim'
        : '$tanggal · dikirim',
  );
}

BarisPeriksa _barisBroker(AsyncValue<PendukungAnalisaB> data) {
  const label = 'Broker summary 7D (Stockbit)';
  final belum = _barisBelumSiap(label, data);
  if (belum != null) return belum;
  final d = data.requireValue;
  if (d.brokerGagal) {
    return const BarisPeriksa(
      label: label,
      status: FreshnessStatus.kosong,
      tagLabel: 'GAGAL DIBACA',
      keterangan: 'gagal dibaca · tidak dikirim',
    );
  }
  final tanggal = formatTanggal(d.tanggalAcuan);
  final broker = d.broker;
  if (broker == null) {
    return BarisPeriksa(
      label: label,
      status: FreshnessStatus.kosong,
      keterangan: 'tidak ada 7D sampai $tanggal · tidak dikirim',
    );
  }
  final perluCek = broker.kualitas != null;
  return BarisPeriksa(
    label: label,
    status: perluCek ? FreshnessStatus.sebagian : FreshnessStatus.segar,
    keterangan: perluCek
        ? 'sampai $tanggal · dikirim, perlu cek'
        : 'sampai $tanggal · dikirim',
  );
}

/// Satu sumber data: tag status (teks) dan keterangannya.
class _BarisData extends StatelessWidget {
  const _BarisData(this.baris);

  final BarisPeriksa baris;

  @override
  Widget build(BuildContext context) {
    final status = baris.status;
    final varian = switch (status) {
      FreshnessStatus.segar => ZyTagVarian.segar,
      FreshnessStatus.sebagian => ZyTagVarian.sebagian,
      FreshnessStatus.basi => ZyTagVarian.basi,
      FreshnessStatus.dimatikan => ZyTagVarian.dimatikan,
      FreshnessStatus.kosong || null => ZyTagVarian.kosong,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ZyTag(varian, label: baris.tagLabel ?? status?.label ?? 'MEMUAT'),
          Text(
            '${baris.label}: ${baris.keterangan}',
            style: ZyText.isiTabelRapat,
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.label, required this.child});

  _Baris.teks(this.label, String teks)
    : child = Text(teks, style: ZyText.isiTabelRapat);

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 150, child: Text(label, style: ZyText.catatan)),
        const SizedBox(width: 8),
        Expanded(child: child),
      ],
    ),
  );
}
