/// Tab Jenuh bawah di Detail (JB11, JB12, JB13, JB20): Kondisi sekarang,
/// Syarat, dan Riwayat 60 hari bursa.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bersama/jam.dart';
import '../../../bersama/saham_terpilih.dart';
import '../../../core/berita/hari_bursa.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/pemindai/jenuh_bawah.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/status/sumber_status.dart';
import '../../../ui/komponen/penanda_jenuh.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../utama/chart/data_chart.dart';
import '../../utama/data_utama.dart';
import '../baris_sama_tinggi.dart';
import '../tab_detail.dart' show UkuranTabDetail;
import 'data_jenuh_bawah.dart';
import 'model_tab_jenuh.dart';

/// JB12. Lebar kolom kiri dan kanan; tengah mengisi sisa.
const double _lebarKondisi = 392;
const double _lebarRiwayat = 480;

/// Tab dimatikan. USULAN: app belum punya pengaturan lokal per fitur, jadi ini
/// hanya parameter yang bisa ditimpa (tes), sama dengan Teknikal saham.
final jenuhBawahDimatikanProvider = Provider<bool>((ref) => false);

/// Isi tab Jenuh bawah untuk saham terpilih.
class TabJenuhBawah extends ConsumerWidget {
  /// Membuat tab.
  const TabJenuhBawah({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final judul = 'Jenuh bawah · ${labelKode(kode)}';
    // JB20. Dimatikan, memuat, gagal, dan kosong: satu panel selebar area.
    if (ref.watch(jenuhBawahDimatikanProvider)) {
      return _PanelKeadaan(
        judul: judul,
        aksi: const ZyStatusTag(FreshnessStatus.dimatikan),
        child: const ZyEmptyState(
          judul: 'Jenuh bawah dimatikan',
          penjelasan: 'Kondisi jenuh bawah tidak dihitung.',
        ),
      );
    }
    final hasil = ref.watch(hasilJenuhBawahProvider(kode));
    return hasil.when(
      loading: () => _PanelKeadaan(
        judul: judul,
        child: const Text('Menghitung…', style: ZyText.catatan),
      ),
      error: (_, _) => _PanelKeadaan(
        judul: judul,
        child: Column(
          children: [
            const ZyEmptyState(
              judul: 'Jenuh bawah gagal dihitung',
              penjelasan:
                  'Harga harian tidak bisa dibaca, jadi kondisinya tidak bisa '
                  'dihitung.',
              tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
            ),
            const SizedBox(height: 8),
            ZyButton(
              label: 'Coba lagi',
              onPressed: () => ref.invalidate(dataChartProvider(kode)),
            ),
          ],
        ),
      ),
      data: (h) => h.terakhir == null
          ? _PanelKeadaan(
              judul: judul,
              aksi: const ZyStatusTag(FreshnessStatus.kosong),
              child: ZyEmptyState(
                judul: 'Jenuh bawah belum dihitung',
                penjelasan: teksBelumDihitung(h),
              ),
            )
          : _IsiTab(kode: kode, hasil: h),
    );
  }
}

/// Panel untuk keadaan tanpa isi; kalimat JB11 tetap tampil.
class _PanelKeadaan extends StatelessWidget {
  const _PanelKeadaan({required this.judul, required this.child, this.aksi});

  final String judul;
  final Widget child;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: UkuranTabDetail.tinggiArea),
    child: ZyPanel(
      judul: judul,
      aksi: aksi,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [child, const SizedBox(height: 16), const _KalimatWajib()],
      ),
    ),
  );
}

/// JB11.
class _KalimatWajib extends StatelessWidget {
  const _KalimatWajib();

  @override
  Widget build(BuildContext context) => Text(
    kalimatKondisiJenuh,
    style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim),
  );
}

class _IsiTab extends ConsumerWidget {
  const _IsiTab({required this.kode, required this.hasil});

  final String kode;
  final HasilJenuh hasil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = hasil.terakhir!;
    final hariBursa = hariBursaSeharusnya(ref.watch(waktuSekarangProvider));
    final status = statusJenuh(hasil, hariBursaTerakhir: hariBursa);
    final basi = status == FreshnessStatus.basi;
    // JB13. IHSG hanya peringatan.
    final ihsg = barisIhsgJenuh(
      ref.watch(barUtamaProvider(kodeIhsgYahoo)).value,
    );
    return BarisSamaTinggi(
      // Panel di dalam baris diberi tinggi tegas, jadi pertumbuhannya tidak
      // dikabarkan ke induk. Data baru mengganti baris supaya diukur ulang.
      key: ValueKey((identityHashCode(hasil), ihsg.join())),
      jarak: UkuranTabDetail.jarak,
      tinggiMinimum: UkuranTabDetail.tinggiArea,
      lebar: const [_lebarKondisi, null, _lebarRiwayat],
      children: [
        _PanelKondisi(
          kode: kode,
          hari: h,
          basi: basi,
          diperbarui: pantauDiperbarui(hasil),
          ihsg: ihsg,
          aksi: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(formatTanggal(h.tanggal), style: ZyText.catatan),
              const SizedBox(width: 8),
              ZyStatusTag(
                status,
                label: basi
                    ? 'BASI · ${selisihHariBursa(h.tanggal, hariBursa)} hari'
                    : null,
              ),
            ],
          ),
        ),
        _PanelSyarat(kelompok: kelompokSyaratJenuh(kode, h, basi: basi)),
        _PanelRiwayat(kode: kode, hari: hasil.hari),
      ],
    );
  }
}

/// JB12. Kolom kiri.
class _PanelKondisi extends StatelessWidget {
  const _PanelKondisi({
    required this.kode,
    required this.hari,
    required this.basi,
    required this.diperbarui,
    required this.ihsg,
    required this.aksi,
  });

  final String kode;
  final HariJenuh hari;
  final bool basi;
  final bool diperbarui;
  final List<BarisIhsgJenuh> ihsg;
  final Widget aksi;

  @override
  Widget build(BuildContext context) {
    final k = hari.kondisi;
    final s = hari.support;
    final jarak = s == null || s == 0 ? null : (hari.tutup / s - 1) * 100;
    return ZyPanel(
      judul: 'Kondisi sekarang · ${labelKode(kode)}',
      aksi: aksi,
      padding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        // Sisa tinggi tab sesudah header, garis tepi, dan padding, supaya
        // kalimat JB11 ada di dasar panel.
        constraints: const BoxConstraints(
          minHeight: UkuranTabDetail.tinggiArea - ZyPanel.tinggiHeader - 2 - 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Text(
                      k == null ? 'Tidak ada kondisi' : '${k.simbol} ${k.kata}',
                      style: ZyText.judulBesar.copyWith(
                        fontSize: 22,
                        color: k?.warna ?? ZyColors.dim,
                      ),
                    ),
                    if (k != null)
                      Text(
                        teksSejakJenuh(
                          hari,
                          basi: basi,
                          diperbarui: diperbarui,
                        ),
                        style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  artiKondisiJenuh(k),
                  style: ZyText.isiTabel.copyWith(color: ZyColors.textBright),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border.symmetric(
                      horizontal: BorderSide(color: ZyColors.rowLine),
                    ),
                  ),
                  child: Row(
                    children: [
                      _Angka('Support', formatHargaKode(kode, s)),
                      _Angka('Tutup', formatHargaKode(kode, hari.tutup)),
                      _Angka(
                        'Jarak ke support',
                        jarak == null ? teksKosong : formatPersen(jarak, 1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Column(
                  key: const ValueKey('ihsg-jenuh'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final b in ihsg)
                      Text(
                        b.teks,
                        style: ZyText.isiTabel.copyWith(
                          color: b.lemah ? ZyColors.warn : ZyColors.dim,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: _KalimatWajib(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka(this.label, this.nilai);

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ZyText.catatan.copyWith(color: ZyColors.dim)),
        const SizedBox(height: 3),
        Text(
          nilai,
          style: ZyText.angkaKunci.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// JB12. Kolom tengah.
class _PanelSyarat extends StatelessWidget {
  const _PanelSyarat({required this.kelompok});

  final List<KelompokSyarat> kelompok;

  @override
  Widget build(BuildContext context) => ZyPanel(
    judul: 'Syarat',
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, k) in kelompok.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          Container(
            constraints: const BoxConstraints(minHeight: 34),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: ZyColors.line)),
            ),
            child: Row(
              children: [
                Text(k.judul, style: ZyText.judulIsi),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    k.keterangan,
                    textAlign: TextAlign.right,
                    style: ZyText.catatan.copyWith(color: ZyColors.dim),
                  ),
                ),
              ],
            ),
          ),
          for (final b in k.baris) _BarisSyaratWidget(b),
        ],
      ],
    ),
  );
}

class _BarisSyaratWidget extends StatelessWidget {
  const _BarisSyaratWidget(this.baris);

  final BarisSyarat baris;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 42),
    padding: const EdgeInsets.symmetric(vertical: 4),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 20,
          child: Text(
            baris.terpenuhi ? '✓' : '–',
            semanticsLabel: baris.terpenuhi ? 'terpenuhi' : 'belum terpenuhi',
            style: ZyText.judulIsi.copyWith(
              color: baris.terpenuhi ? ZyColors.accent : ZyColors.mute,
            ),
          ),
        ),
        Expanded(
          // Deret tiga angka histogram diberi tempat lebih lebar.
          flex: baris.nilai.length > 12 ? 4 : 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(baris.judul, style: ZyText.isiTabel),
              const SizedBox(height: 2),
              Text(
                baris.ambang,
                style: ZyText.catatan.copyWith(color: ZyColors.dim),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: baris.nilai.length > 12 ? 5 : 2,
          child: Text(
            baris.nilai,
            textAlign: TextAlign.right,
            style: ZyText.isiTabelAngka,
          ),
        ),
      ],
    ),
  );
}

/// Perbandingan lebar kolom riwayat: Mulai, Kondisi, Lama, Tutup, Support.
const List<int> _flexRiwayat = [11, 10, 6, 7, 7];

/// JB12. Kolom kanan.
class _PanelRiwayat extends StatelessWidget {
  const _PanelRiwayat({required this.kode, required this.hari});

  final String kode;
  final List<HariJenuh> hari;

  static Widget _sel(int i, String teks, TextStyle gaya) => Expanded(
    flex: _flexRiwayat[i],
    child: Text(
      teks,
      textAlign: i < 2 ? TextAlign.left : TextAlign.right,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: gaya,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final baris = riwayatJenuh(hari);
    final judul = ZyText.catatan.copyWith(color: ZyColors.dim);
    return ZyPanel(
      judul: 'Riwayat $jendelaRiwayatJenuh hari bursa',
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (baris.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                '0 kondisi dalam $jendelaRiwayatJenuh hari bursa terakhir.',
                style: ZyText.isiTabel.copyWith(color: ZyColors.textBright),
              ),
            )
          else ...[
            Container(
              height: 30,
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: ZyColors.line)),
              ),
              child: Row(
                children: [
                  for (final (i, t) in const [
                    'Mulai',
                    'Kondisi',
                    'Lama',
                    'Tutup',
                    'Support',
                  ].indexed)
                    _sel(i, t, judul),
                ],
              ),
            ),
            for (final (n, r) in baris.indexed)
              Container(
                key: ValueKey('riwayat-jenuh-$n'),
                height: 32,
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
                ),
                child: Row(
                  children: [
                    _sel(0, formatTanggal(r.mulai), ZyText.isiTabelAngka),
                    _sel(
                      1,
                      '${r.kondisi.simbol} ${r.kondisi.kata}',
                      ZyText.isiTabel.copyWith(
                        fontWeight: FontWeight.w600,
                        color: r.kondisi.warna,
                      ),
                    ),
                    _sel(
                      2,
                      '${r.lama} hari',
                      ZyText.isiTabel.copyWith(color: ZyColors.textBright),
                    ),
                    _sel(
                      3,
                      formatHargaKode(kode, r.tutup),
                      ZyText.isiTabelAngka,
                    ),
                    _sel(
                      4,
                      formatHargaKode(kode, r.support),
                      ZyText.isiTabelAngka,
                    ),
                  ],
                ),
              ),
          ],
          if (hari.length < jendelaRiwayatJenuh)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Baru ${hari.length} dari $jendelaRiwayatJenuh hari bursa yang '
                'bisa dihitung.',
                style: judul,
              ),
            ),
        ],
      ),
    );
  }
}
