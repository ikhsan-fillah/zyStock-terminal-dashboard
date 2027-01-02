/// Tabel riwayat analisa dengan saringan dan urutan.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/berita/hari_bursa.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/swing/istilah_swing.dart';
import '../../../core/swing/jurnal/baris_jurnal.dart';
import '../../../core/swing/jurnal/saring_jurnal.dart';
import '../../../core/swing/status_sentuh.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/komponen/zy_text_field.dart';
import '../../../ui/komponen/zy_toggle_group.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_scroll_behavior.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../bersama/data_status.dart';
import '../../../bersama/saham_terpilih.dart';
import '../data_swing.dart';
import '../format_swing.dart';
import 'data_jurnal.dart';
import 'ekspor_jurnal.dart';
import 'format_jurnal.dart';

/// Tinggi isi panel riwayat terbesar (saringan, judul kolom, dan baris yang
/// digulir).
const double tinggiIsiRiwayat = 460;

/// DD83. Tinggi isi mengikuti jumlah baris, antara 265 (kanvas, 4 baris) dan
/// [tinggiIsiRiwayat].
double _tinggiIsi(int baris) =>
    (100 + baris * 33.0).clamp(265, tinggiIsiRiwayat).toDouble();

// Lebar kolom: tanggal, kode, arah, keyakinan, zona, SL, TP1, TP2, status,
// tanggal status, hari. Kolom R mengisi sisanya.
const List<double> _lebar = [62, 50, 104, 36, 112, 56, 56, 56, 132, 70, 42];
const double _sela = 8;

String _tanggal(DateTime? t) => t == null ? teksKosong : tanggalPendek(t);

/// Panel "Riwayat analisa".
class PanelRiwayatJurnal extends ConsumerWidget {
  /// Membuat panel.
  const PanelRiwayatJurnal({
    required this.data,
    required this.onBukaAnalisa,
    super.key,
  });

  /// Data jurnal.
  final DataJurnal data;

  /// Pindah ke sub tab Analisa setelah saham dipilih.
  final VoidCallback onBukaAnalisa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saring = ref.watch(saringJurnalProvider);
    final urut = ref.watch(urutJurnalProvider);
    final tampil = saringDanUrut(data.baris, saring, urut);
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Riwayat analisa',
      judulKustom: Row(
        children: [
          const Text('Riwayat analisa', style: ZyText.judulPanel),
          const Spacer(),
          Text(
            'Menampilkan ${formatInt(tampil.length)} dari '
            '${formatInt(data.baris.length)} analisa',
            style: ZyText.catatan,
          ),
          const SizedBox(width: 8),
        ],
      ),
      aksi: TagPanelJurnal(status: data.status, contoh: data.contoh),
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: _tinggiIsi(data.baris.length),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BarisEkspor(
              key: ValueKey('ekspor-${data.contoh}'),
              baris: tampil,
              contoh: data.contoh,
            ),
            // Lurus dengan daftar, yang selalu menyisihkan ruang bilah.
            const Padding(
              padding: EdgeInsets.only(right: ZyScrollBehavior.ruang),
              child: _JudulKolom(),
            ),
            Expanded(
              child: tampil.isEmpty
                  ? Center(
                      child: Text(
                        data.baris.isEmpty
                            ? teksKosong
                            : 'Tidak ada analisa yang cocok dengan filter.',
                        style: ZyText.isiTabelRapat.copyWith(
                          color: ZyColors.dim,
                        ),
                      ),
                    )
                  : RuangGulirTetap(
                      child: ListView.builder(
                        itemCount: tampil.length,
                        itemExtent: 33,
                        itemBuilder: (context, i) => _Baris(
                          baris: tampil[i],
                          lihat: _lihat(tampil[i]),
                          onTap: () {
                            ref
                                .read(sahamTerpilihProvider.notifier)
                                .pilih(tampil[i].ticker);
                            onBukaAnalisa();
                          },
                        ),
                      ),
                    ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: ZyColors.line)),
              ),
              child: Text(
                data.contoh
                    ? 'Klik baris untuk memilih sahamnya. Sub tab Analisa '
                          'menampilkan data aplikasi, bukan baris contoh ini.'
                    : 'Klik baris untuk membuka analisanya.',
                style: ZyText.catatan,
              ),
            ),
          ],
        ),
      ),
    );
  }

  LihatStatusSwing _lihat(BarisJurnal b) {
    final s = data.statusPerId[b.id];
    return s == null ? const StatusSwingBelum() : StatusSwingAda(s);
  }
}

class _Saringan extends ConsumerStatefulWidget {
  const _Saringan();

  @override
  ConsumerState<_Saringan> createState() => _SaringanState();
}

class _SaringanState extends ConsumerState<_Saringan> {
  late final TextEditingController _kode = TextEditingController(
    text: ref.read(saringJurnalProvider).kode,
  );

  @override
  void dispose() {
    _kode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final saring = ref.watch(saringJurnalProvider);
    final pengatur = ref.read(saringJurnalProvider.notifier);

    Widget kelompok(String label, Widget isi) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: ZyText.catatan),
        const SizedBox(width: 6),
        isi,
      ],
    );

    return Wrap(
      spacing: 14,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        kelompok(
          'Arah',
          ZyToggleGroup<ArahSwing?>(
            key: const ValueKey('saring-arah'),
            kecil: true,
            items: [
              const ZyToggleItem(null, 'Semua'),
              for (final a in ArahSwing.values)
                ZyToggleItem(a, teksArahPendek(a)),
            ],
            value: saring.arah,
            onChanged: (a) => pengatur.atur(saring.denganArah(a)),
          ),
        ),
        kelompok(
          'Status',
          ZyToggleGroup<SaringStatus>(
            key: const ValueKey('saring-status'),
            kecil: true,
            items: [
              for (final s in SaringStatus.values) ZyToggleItem(s, s.label),
            ],
            value: saring.status,
            onChanged: (s) => pengatur.atur(saring.denganStatus(s)),
          ),
        ),
        kelompok(
          'Umur',
          ZyToggleGroup<int?>(
            key: const ValueKey('saring-umur'),
            kecil: true,
            items: [
              for (final u in pilihanUmurJurnal)
                ZyToggleItem(u, u == null ? 'Semua' : '≤ $u hari bursa'),
            ],
            value: saring.umurMaks,
            onChanged: (u) => pengatur.atur(saring.denganUmur(u)),
          ),
        ),
        SizedBox(
          width: 80,
          child: ZyTextField(
            label: 'Cari kode saham di riwayat',
            labelTampak: false,
            hint: 'Kode',
            tinggi: 22,
            controller: _kode,
            onChanged: (k) =>
                pengatur.atur(ref.read(saringJurnalProvider).denganKode(k)),
          ),
        ),
      ],
    );
  }
}

/// Keterangan cakupan ekspor.
const String catatanEkspor =
    'Ekspor memuat baris yang tampil, sesuai saringan dan urutan.';

/// Tombol "Ekspor CSV" dan hasilnya.
class _BarisEkspor extends ConsumerStatefulWidget {
  const _BarisEkspor({required this.baris, required this.contoh, super.key});

  final List<BarisJurnal> baris;
  final bool contoh;

  @override
  ConsumerState<_BarisEkspor> createState() => _BarisEksporState();
}

class _BarisEksporState extends ConsumerState<_BarisEkspor> {
  HasilEkspor? _hasil;
  bool _sibuk = false;

  Future<void> _ekspor() async {
    setState(() => _sibuk = true);
    final hasil = await eksporJurnal(
      baris: widget.baris,
      hari: tanggalWib(ref.read(waktuSekarangProvider)),
      contoh: widget.contoh,
      tulis: ref.read(penulisCsvProvider),
    );
    if (!mounted) return;
    setState(() {
      _hasil = hasil;
      _sibuk = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _hasil;
    // DD83: saringan di kiri, Ekspor CSV di kanan baris yang sama. Hasil
    // ekspor tampil di bawahnya.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(child: _Saringan()),
              const SizedBox(width: 10),
              Tooltip(
                message: catatanEkspor,
                child: ZyButton(
                  label: 'Ekspor CSV',
                  varian: ZyButtonVarian.utama,
                  kecil: true,
                  tinggi: 24,
                  onPressed: _sibuk || widget.baris.isEmpty ? null : _ekspor,
                ),
              ),
            ],
          ),
          if (hasil != null) ...[
            const SizedBox(height: 4),
            Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  if (hasil.galat) ...[
                    const ZyTag(ZyTagVarian.gagal, label: 'GAGAL DITULIS'),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      hasil.pesan,
                      style: ZyText.catatan.copyWith(color: ZyColors.text),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Satu baris tabel: sebelas sel berlebar tetap, lalu sel R mengisi sisa.
Widget _kisi(List<Widget> sel) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 12),
  child: Row(
    children: [
      for (var i = 0; i < _lebar.length; i++) ...[
        SizedBox(width: _lebar[i], child: sel[i]),
        const SizedBox(width: _sela),
      ],
      Expanded(child: sel.last),
    ],
  ),
);

class _JudulKolom extends ConsumerWidget {
  const _JudulKolom();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urut = ref.watch(urutJurnalProvider);
    final gaya = ZyText.catatan.copyWith(fontSize: 11);

    Widget diam(String teks, {bool kanan = false}) => Text(
      teks,
      maxLines: 1,
      softWrap: false,
      textAlign: kanan ? TextAlign.right : TextAlign.left,
      style: gaya,
    );

    Widget bisa(String teks, KolomUrutJurnal kolom, {bool kanan = false}) {
      final aktif = urut.kolom == kolom;
      final tanda = aktif ? (urut.naik ? ' ▲' : ' ▼') : '';
      return ZyFocusable(
        radius: 3,
        onTap: () => ref.read(urutJurnalProvider.notifier).klik(kolom),
        semanticLabel:
            'Urutkan menurut $teks'
            '${aktif ? (urut.naik ? ', sekarang menaik' : ', sekarang menurun') : ''}',
        builder: (context, hover, fokus) => Text(
          '$teks$tanda',
          maxLines: 1,
          softWrap: false,
          textAlign: kanan ? TextAlign.right : TextAlign.left,
          style: gaya.copyWith(
            color: aktif || hover ? ZyColors.text : ZyColors.mute,
          ),
        ),
      );
    }

    return Container(
      height: 24,
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: _kisi([
        bisa('Tanggal', KolomUrutJurnal.tanggal),
        bisa('Kode', KolomUrutJurnal.kode),
        diam('Arah'),
        bisa('Kyk', KolomUrutJurnal.keyakinan),
        diam('Zona entry'),
        diam('SL', kanan: true),
        diam('TP1', kanan: true),
        diam('TP2', kanan: true),
        diam('Status'),
        diam('Tgl status'),
        bisa('Hari', KolomUrutJurnal.hari, kanan: true),
        bisa('R', KolomUrutJurnal.r, kanan: true),
      ]),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.baris, required this.lihat, required this.onTap});

  final BarisJurnal baris;
  final LihatStatusSwing lihat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = baris;
    final angka = ZyText.isiTabelAngka.copyWith(fontSize: 11.5);
    Widget sel(String teks, {Color? warna, bool kanan = false, TextStyle? g}) =>
        Text(
          teks,
          maxLines: 1,
          softWrap: false,
          textAlign: kanan ? TextAlign.right : TextAlign.left,
          style: (g ?? angka).copyWith(color: warna),
        );

    final zona = b.zonaBawah == null && b.zonaAtas == null
        ? teksKosong
        : '${teksLevel(b.zonaBawah)}–${teksLevel(b.zonaAtas)}';
    final keyakinan = b.keyakinan == null ? teksKosong : '${b.keyakinan}/5';
    final r = teksR(b.r);
    // "TP1 lalu SL": status terakhir yang dihitung, tanggal TP1 jadi
    // keterangan (keputusan Ikhsan 4 Des 2026).
    final tp1LaluSl =
        b.status == StatusSentuh.slTersentuh && b.tp1Tanggal != null
        ? 'TP1 tersentuh ${_tanggal(b.tp1Tanggal)} sebelum SL'
        : null;
    final label =
        'Buka analisa ${labelKode(b.ticker)} ${formatTanggal(b.tanggal)}, '
        'arah ${b.arah?.label ?? 'tidak ada'}, keyakinan $keyakinan, zona '
        '$zona, SL ${teksLevel(b.sl)}, TP1 ${teksLevel(b.tp1)}, TP2 '
        '${teksLevel(b.tp2)}, '
        '${TagStatusSwing.ringkas(lihat, levelBatal: b.levelBatal)}, tanggal '
        'status ${_tanggal(b.tanggalStatus)}, hari ${b.hari ?? teksKosong}, '
        'R $r${tp1LaluSl == null ? '' : ', $tp1LaluSl'}';

    Widget status = Align(
      alignment: Alignment.centerLeft,
      child: TagStatusSwing(lihat, levelBatal: b.levelBatal),
    );
    if (tp1LaluSl != null) {
      status = Tooltip(message: tp1LaluSl, child: status);
    }

    return ZyFocusable(
      onTap: onTap,
      radius: 3,
      semanticLabel: label,
      builder: (context, hover, fokus) => Container(
        decoration: BoxDecoration(
          color: hover ? ZyColors.rowSel : Colors.transparent,
          border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: _kisi([
          sel(_tanggal(b.tanggal), warna: ZyColors.dim),
          sel(
            labelKode(b.ticker),
            g: angka.copyWith(fontWeight: FontWeight.w600),
          ),
          sel(
            teksArahPendek(b.arah),
            warna: warnaArah(b.arah),
            g: ZyText.isiTabelRapat,
          ),
          sel(keyakinan),
          sel(zona, warna: ZyColors.accent),
          sel(teksLevel(b.sl), warna: ZyColors.down, kanan: true),
          sel(teksLevel(b.tp1), warna: ZyColors.up, kanan: true),
          sel(teksLevel(b.tp2), warna: ZyColors.up, kanan: true),
          status,
          sel(_tanggal(b.tanggalStatus), warna: ZyColors.dim),
          sel(
            b.hari == null ? teksKosong : formatInt(b.hari),
            warna: ZyColors.dim,
            kanan: true,
          ),
          sel(
            r,
            warna: warnaR(b.r),
            kanan: true,
            g: angka.copyWith(fontWeight: FontWeight.w600),
          ),
        ]),
      ),
    );
  }
}
