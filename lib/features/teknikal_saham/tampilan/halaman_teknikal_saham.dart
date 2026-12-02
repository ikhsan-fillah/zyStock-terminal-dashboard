import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/berita/hari_bursa.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/status/sumber_status.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_honest_warning.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../shell/data_status.dart';
import '../../shell/saham_terpilih.dart';
import '../data_teknikal_saham.dart';
import '../domain/model_hasil.dart';
import '../teks/teks_teknikal.dart';
import 'kartu_kategori.dart';
import 'tag_arah.dart';

/// Lebar isi di bawah ini menjadi 2 kolom. USULAN (1100).
const double lebarDuaKolom = 1100;

/// Lebar isi di bawah ini menjadi 1 kolom. USULAN (800).
const double lebarSatuKolom = 800;

/// Jumlah kolom kartu untuk isi selebar [lebar].
int kolomUntuk(double lebar) => lebar >= lebarDuaKolom
    ? 3
    : lebar >= lebarSatuKolom
    ? 2
    : 1;

/// Isi sub tab "Teknikal saham" (7l dan 7m) untuk saham terpilih: tag status
/// dan tanggal, panel Rangkuman, sembilan kartu, dan peringatan tetap di
/// bawah. Isi menggulir di dalam area setinggi tab (USULAN: opsi A tata letak
/// 420 px, belum diputuskan Ikhsan).
class HalamanTeknikalSaham extends ConsumerWidget {
  /// Membuat halaman.
  const HalamanTeknikalSaham({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final dimatikan = ref.watch(teknikalSahamDimatikanProvider);
    final nama = labelKode(kode);
    final judul = 'Teknikal saham · $nama';

    Widget badan;
    Widget? aksi;
    if (dimatikan) {
      aksi = const ZyStatusTag(FreshnessStatus.dimatikan);
      badan = const _Dimatikan();
    } else {
      final hasil = ref.watch(hasilTeknikalSahamProvider(kode));
      final sekarang = ref.watch(waktuSekarangProvider);
      final h = hasil.value;
      if (h != null) aksi = _TagStatus(hasil: h, sekarang: sekarang);
      badan = hasil.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(12),
          child: Text('Menghitung…', style: ZyText.catatan),
        ),
        error: (_, _) => Column(
          children: [
            const ZyEmptyState(
              judul: 'Teknikal saham gagal dihitung',
              penjelasan:
                  'Harga harian tidak bisa dibaca, jadi kondisi teknikal '
                  'tidak bisa dihitung.',
              tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
            ),
            TextButton(
              onPressed: () => ref.invalidate(hasilTeknikalSahamProvider(kode)),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
        data: (h) => _IsiHalaman(hasil: h, sekarang: sekarang),
      );
    }

    return ZyPanel(
      judul: judul,
      aksi: aksi,
      padding: EdgeInsets.zero,
      child: badan,
    );
  }
}

/// Tag status dengan tanggal data; basi menulis ketertinggalan.
class _TagStatus extends StatelessWidget {
  const _TagStatus({required this.hasil, required this.sekarang});

  final HasilTeknikalSaham hasil;
  final DateTime sekarang;

  @override
  Widget build(BuildContext context) {
    final t = hasil.tanggalBarTerakhir;
    final tertinggal = t == null
        ? 0
        : selisihHariBursa(t, hariBursaSeharusnya(sekarang));
    final label = switch (hasil.status) {
      FreshnessStatus.basi when tertinggal > 0 => 'BASI · $tertinggal hari',
      _ => null,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(teksTanggalData(t), style: ZyText.catatan),
        const SizedBox(width: 8),
        ZyStatusTag(hasil.status, label: label),
      ],
    );
  }
}

class _Dimatikan extends StatelessWidget {
  const _Dimatikan();

  @override
  Widget build(BuildContext context) => const Opacity(
    opacity: 0.6,
    child: ZyEmptyState(
      judul: 'Teknikal saham dimatikan',
      penjelasan: 'Sub tab ini dimatikan, jadi tidak ada yang dihitung.',
      status: FreshnessStatus.dimatikan,
    ),
  );
}

/// Isi bergulir ditambah peringatan tetap di bawah.
class _IsiHalaman extends StatelessWidget {
  const _IsiHalaman({required this.hasil, required this.sekarang});

  final HasilTeknikalSaham hasil;
  final DateTime sekarang;

  @override
  Widget build(BuildContext context) {
    final basi = hasil.status == FreshnessStatus.basi;
    return LayoutBuilder(
      builder: (context, batas) {
        // Tinggi yang tersedia di panel: isi menggulir, peringatan tetap.
        const jarak = 12.0;
        final lebar = batas.maxWidth - 2 * jarak;
        final kolom = kolomUntuk(lebar);
        final kartu = [
          for (final k in KategoriTeknikal.values)
            KartuKategori(
              hasil: hasil,
              kategori: k,
              tanggalHitung: basi ? hasil.tanggalBarTerakhir : null,
              diredupkan: basi,
            ),
        ];
        return Padding(
          padding: const EdgeInsets.all(jarak),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Rangkuman(hasil: hasil),
              const SizedBox(height: jarak),
              for (var i = 0; i < kartu.length; i += kolom) ...[
                if (i > 0) const SizedBox(height: jarak),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var j = 0; j < kolom; j++) ...[
                      if (j > 0) const SizedBox(width: jarak),
                      Expanded(
                        child: i + j < kartu.length
                            ? kartu[i + j]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: jarak),
              const ZyHonestWarning(
                judul: 'EDUKATIF',
                pesan: peringatanEdukatif,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Panel Rangkuman: empat chip, kalimat tanpa bobot, dan kondisi aktif.
class _Rangkuman extends StatelessWidget {
  const _Rangkuman({required this.hasil});

  final HasilTeknikalSaham hasil;

  @override
  Widget build(BuildContext context) {
    final chip = teksChipRingkasan(hasil.ringkasan);
    final aktif = hasil.aktif;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ZyColors.panel,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('RANGKUMAN', style: ZyText.panelJudul),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _Chip(chip[0], ZyColors.up, '▲'),
              _Chip(chip[1], ZyColors.down, '▼'),
              _Chip(chip[2], ZyColors.dim, '◆'),
              _Chip(chip[3], ZyColors.warn, '?'),
            ],
          ),
          const SizedBox(height: 6),
          const Text(kalimatTanpaBobot, style: ZyText.catatan),
          const SizedBox(height: 10),
          const Text('KONDISI YANG AKTIF SEKARANG', style: ZyText.panelJudul),
          const SizedBox(height: 6),
          if (aktif.isEmpty)
            const Text('-', style: ZyText.isiTabelAngka)
          else
            for (final c in aktif)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    TagArah(c.arahKategori),
                    const SizedBox(width: 8),
                    Text(
                      judulKategori(c.kategori),
                      style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        c.kondisi.map((k) => judulKondisi(k.jenis)).join(', '),
                        style: ZyText.isiTabel,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.teks, this.warna, this.ikon);

  final String teks;
  final Color warna;
  final String ikon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: ZyColors.tagInfoBg,
      borderRadius: BorderRadius.circular(3),
    ),
    child: Text('$ikon $teks', style: ZyText.isiTabel.copyWith(color: warna)),
  );
}
