import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/berita/hari_bursa.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/status/sumber_status.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_honest_warning.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../bersama/data_status.dart';
import '../../../bersama/saham_terpilih.dart';
import '../adaptor/adaptor_grafik.dart' show jumlahBarKartu;
import '../data_teknikal_saham.dart';
import '../domain/model_hasil.dart';
import '../teks/teks_teknikal.dart';
import 'kartu_ringkas_teknikal.dart';
import 'tag_arah.dart';

/// DD72. Lebar isi di bawah ini menjadi 2 kolom. USULAN: 1260 piksel isi,
/// yaitu jendela 1280.
const double lebarDuaKolom = 1260;

/// Lebar isi di bawah ini menjadi 1 kolom. USULAN (800).
const double lebarSatuKolom = 800;

/// Jumlah kolom kartu untuk isi selebar [lebar].
int kolomUntuk(double lebar) => lebar >= lebarDuaKolom
    ? 3
    : lebar >= lebarSatuKolom
    ? 2
    : 1;

/// Isi sub tab "Teknikal saham" (DD72) untuk saham terpilih: baris ringkasan,
/// sembilan kartu ringkas, dan peringatan tetap di bawah. Daftar kondisi aktif
/// dan isi lengkap tiap kartu dibuka lewat "Rincian" (DD6). Halaman Detail
/// yang menggulir, bukan panel ini.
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

    // Ada hasil: tanpa panel luar (kanvas 06f).
    final hasilAda = dimatikan
        ? null
        : ref.watch(hasilTeknikalSahamProvider(kode)).value;
    if (hasilAda != null) return badan;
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

/// Baris ringkasan, kartu, dan peringatan tetap.
class _IsiHalaman extends StatelessWidget {
  const _IsiHalaman({required this.hasil, required this.sekarang});

  final HasilTeknikalSaham hasil;
  final DateTime sekarang;

  @override
  Widget build(BuildContext context) {
    final basi = hasil.status == FreshnessStatus.basi;
    return LayoutBuilder(
      builder: (context, batas) {
        const jarak = 6.0;
        final kolom = kolomUntuk(batas.maxWidth);
        final kartu = [
          for (final k in KategoriTeknikal.values)
            KartuRingkasTeknikal(
              hasil: hasil,
              kategori: k,
              tanggalHitung: basi ? hasil.tanggalBarTerakhir : null,
              diredupkan: basi,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BarisRingkasan(hasil: hasil, sekarang: sekarang),
            for (var i = 0; i < kartu.length; i += kolom) ...[
              const SizedBox(height: jarak),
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
            const ZyHonestWarning(judul: 'EDUKATIF', pesan: peringatanEdukatif),
          ],
        );
      },
    );
  }
}

/// DD72. Baris 46 px: jumlah arah sembilan kategori, tanggal dan status data,
/// serta tautan daftar kondisi aktif.
class _BarisRingkasan extends StatelessWidget {
  const _BarisRingkasan({required this.hasil, required this.sekarang});

  final HasilTeknikalSaham hasil;
  final DateTime sekarang;

  static const String _bukanSaran =
      'Bukan skor dan bukan saran beli atau jual. Pola bisa salah '
      'terdeteksi.';

  @override
  Widget build(BuildContext context) {
    final r = hasil.ringkasan;
    final chip = teksChipRingkasan(r);
    final judul = const Text(
      '9 kategori, $jumlahBarKartu hari bursa terakhir',
      style: ZyText.judulPanel,
    );
    final hitungan = [
      _Hitungan('▲ Naik', r.naik, ZyColors.up, chip[0]),
      _Hitungan('▼ Turun', r.turun, ZyColors.tagNegFg, chip[1]),
      _Hitungan('◆ Netral', r.netral, ZyColors.textBright, chip[2]),
      _Hitungan('? Data kurang', r.dataKurang, ZyColors.warn, chip[3]),
      _Hitungan('- Tidak ada', r.tidakAda, ZyColors.dim, chip[4]),
    ];
    const bukanSaran = Tooltip(
      message: _bukanSaran,
      child: Text(
        _bukanSaran,
        textAlign: TextAlign.right,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: ZyText.catatan,
      ),
    );
    final ekor = [
      ZyButton(
        label: 'Rincian kondisi',
        kecil: true,
        onPressed: () => showDialog<void>(
          context: context,
          builder: (context) => DialogTeknikal(
            label: 'Rincian kondisi ${labelKode(hasil.kode)}',
            child: _Rangkuman(hasil: hasil),
          ),
        ),
      ),
      _TagStatus(hasil: hasil, sekarang: sekarang),
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Teknikal saham ${labelKode(hasil.kode)}',
      child: Container(
        key: const ValueKey('baris-ringkasan-teknikal'),
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: ZyColors.panel,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(3),
        ),
        child: LayoutBuilder(
          builder: (context, batas) => batas.maxWidth < 1100
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [judul, ...hitungan, ...ekor, bukanSaran],
                  ),
                )
              : SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      judul,
                      for (final h in hitungan) ...[
                        const SizedBox(width: 12),
                        h,
                      ],
                      const SizedBox(width: 20),
                      const Expanded(child: bukanSaran),
                      for (final w in ekor) ...[const SizedBox(width: 10), w],
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _Hitungan extends StatelessWidget {
  const _Hitungan(this.label, this.jumlah, this.warna, this.ucap);

  final String label;
  final int jumlah;
  final Color warna;
  final String ucap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: ucap,
    excludeSemantics: true,
    child: Text.rich(
      TextSpan(
        style: ZyText.isiTabel.copyWith(color: warna),
        children: [
          TextSpan(text: '$label '),
          TextSpan(
            text: formatInt(jumlah),
            style: ZyText.isiTabelAngka.copyWith(
              color: warna,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Panel Rangkuman: lima chip, kalimat tanpa bobot, dan kondisi aktif.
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
          const Text('Rangkuman', style: ZyText.judulPanel),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _Chip(chip[0], ZyColors.up, '▲'),
              _Chip(chip[1], ZyColors.down, '▼'),
              _Chip(chip[2], ZyColors.dim, '◆'),
              _Chip(chip[3], ZyColors.warn, '?'),
              _Chip(chip[4], ZyColors.dim, '○'),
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
