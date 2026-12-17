import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/swing/istilah_swing.dart';
import '../../core/swing/permintaan.dart';
import '../../core/swing/umur_analisa.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/komponen/zy_text_field.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/perintah_service.dart';
import '../shell/rute.dart';
import '../../bersama/saham_terpilih.dart';
import '../utama/data_utama.dart';
import 'data_swing.dart';
import 'format_swing.dart';
import 'permintaan_swing.dart';

/// Daftar kode di kolom kiri: watchlist aktif, lalu saham lain yang sudah
/// punya analisa, lalu saham terpilih bila belum ada di daftar. IHSG tidak
/// ikut (indeks). Urutan tetap, tanpa duplikat.
final daftarSahamSwingProvider = Provider<List<String>>((ref) {
  final hasil = <String>[];
  void tambah(String kode) {
    if (!isIndeks(kode) && !hasil.contains(kode)) hasil.add(kode);
  }

  for (final w in ref.watch(watchlistProvider).value ?? const []) {
    tambah(w.ticker);
  }
  final lain = <String>[
    for (final a in ref.watch(swingSemuaProvider).value ?? const []) a.ticker,
  ]..sort();
  lain.forEach(tambah);
  tambah(ref.watch(sahamTerpilihProvider));
  return hasil;
});

/// Kolom kiri Analisa swing: kolom cari + tombol "Pilih", lalu daftar saham
/// (kode, umur analisa, tag).
///
/// "Pilih" membuka kode yang diketik dengan aturan saham (PUTUSAN): 4 huruf
/// dan harus punya data harga di zyStock; selain itu ditolak.
class DaftarSahamSwing extends ConsumerStatefulWidget {
  /// Membuat daftar.
  const DaftarSahamSwing({super.key});

  @override
  ConsumerState<DaftarSahamSwing> createState() => _DaftarSahamSwingState();
}

class _DaftarSahamSwingState extends ConsumerState<DaftarSahamSwing> {
  final _teks = TextEditingController();
  String? _galat;
  bool _sibuk = false;

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  Future<void> _pilih() async {
    if (_sibuk) return;
    final masukan = _teks.text;
    if (masukan.trim().isEmpty) return;
    setState(() => _sibuk = true);
    final hasil = await ref
        .read(perintahServiceProvider)
        .pilihKode(
          masukan,
          rute: rutSwing,
          pesanTanpaData: pesanBelumBisaDianalisa,
          pesanTolakIhsg: pesanIndeksBukanSaham,
        );
    if (!mounted) return;
    switch (hasil) {
      case PerintahBerhasil():
        setState(() {
          _galat = null;
          _sibuk = false;
        });
        _teks.clear();
      case PerintahGagal(:final pesan):
        setState(() {
          _galat = pesan;
          _sibuk = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final semua = ref.watch(daftarSahamSwingProvider);
    final saring = _teks.text.trim().toUpperCase();
    final tampil = [
      for (final k in semua)
        if (saring.isEmpty || k.startsWith(saring)) k,
    ];
    return ZyPanel(
      judul: 'Saham',
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: ZyTextField(
                    label: 'Cari kode',
                    labelTampak: false,
                    hint: 'Cari kode saham',
                    controller: _teks,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _pilih(),
                  ),
                ),
                const SizedBox(width: 6),
                ZyButton(label: 'Pilih', onPressed: _sibuk ? null : _pilih),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_galat != null)
                    Text(
                      _galat!,
                      style: ZyText.catatan.copyWith(color: ZyColors.tagNegFg),
                    ),
                  const _BarisAntrean(),
                ],
              ),
            ),
          ),
          const _JudulKolomDaftar(),
          if (tampil.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Tidak ada kode di daftar yang cocok. Tekan Pilih untuk '
                'membuka kode yang diketik.',
                style: ZyText.catatan,
              ),
            )
          else
            for (final k in tampil) _BarisSaham(kode: k),
        ],
      ),
    );
  }
}

/// Satu baris antrean "perlu keputusan" di bawah kotak cari: jumlah saham dan
/// tombol "Salin permintaan" yang menyalin SATU kalimat berisi semua kodenya.
/// Antrean kosong tertulis "Tidak ada" (USULAN; artboard 3b belum dicocokkan).
/// Status yang belum terbaca atau gagal dibaca tidak ditulis "Tidak ada".
class _BarisAntrean extends ConsumerStatefulWidget {
  const _BarisAntrean();

  @override
  ConsumerState<_BarisAntrean> createState() => _BarisAntreanState();
}

class _BarisAntreanState extends ConsumerState<_BarisAntrean> {
  /// Hasil penyalinan terakhir; null sebelum pernah menyalin.
  bool? _tersalin;

  Future<void> _salin(List<String> kode, DateTime tanggal) async {
    final ok = await salinAntrean(kode, tanggal);
    if (!mounted) return;
    setState(() => _tersalin = ok);
  }

  @override
  Widget build(BuildContext context) {
    final dasar = ref.watch(swingStatusDasarProvider);
    final antrean = ref.watch(antreanSwingProvider);
    final tanggal = ref.watch(tanggalAcuanProvider);
    final kode = {for (final a in antrean) a.ticker}.toList()..sort();

    final String teks;
    final Color warna;
    if (dasar.hasError) {
      teks = 'Status swing gagal dibaca';
      warna = ZyColors.tagNegFg;
    } else if (!dasar.hasValue) {
      teks = 'Perlu keputusan: $teksKosong';
      warna = ZyColors.dim;
    } else if (kode.isEmpty) {
      teks = 'Perlu keputusan: Tidak ada';
      warna = ZyColors.dim;
    } else {
      teks = 'Perlu keputusan: ${formatInt(kode.length)} saham';
      warna = ZyColors.warn;
    }
    final adaTombol = kode.isNotEmpty;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              _tersalin == null || !adaTombol
                  ? teks
                  : (_tersalin! ? '$teks · tersalin ✓' : '$teks · gagal salin'),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: ZyText.isiTabelRapat.copyWith(color: warna),
            ),
          ),
        ),
        if (adaTombol) ...[
          const SizedBox(width: 6),
          ZyButton(
            label: 'Salin permintaan',
            kecil: true,
            semanticLabel:
                'Salin permintaan analisa baru untuk ${kode.join(', ')}',
            onPressed: tanggal == null ? null : () => _salin(kode, tanggal),
          ),
        ],
      ],
    );
  }
}

class _BarisSaham extends ConsumerWidget {
  const _BarisSaham({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider) == kode;
    final analisa = ref.watch(swingTerbaruProvider(kode)).value;
    final lihatStatus = analisa == null
        ? null
        : ref.watch(statusAnalisaSwingProvider(analisa.id));
    final diminta = ref.watch(permintaanMenungguProvider(kode)) != null;
    UmurAnalisa? umur;
    if (analisa != null) {
      final bar = ref.watch(barUtamaProvider(kode)).value;
      if (bar != null && bar.isNotEmpty) {
        umur = hitungUmurAnalisa(
          tanggalAnalisa: analisa.tanggal,
          bar: [
            for (final b in bar)
              if (b.close != null) (tanggal: b.tradeDate, close: b.close!),
          ],
        );
      }
    }

    // Sub teks dan tag: "14 Nov · 2 hari bursa lalu" dengan tag STATUS SENTUHAN
    // (MENUNGGU, ENTRY, TP1, ...; "Belum dievaluasi" bila belum ada baris
    // status), "BARU" bila hari ini, "DIMINTA" bila permintaan sudah disalin,
    // "BELUM" bila belum pernah dianalisa.
    final String sub;
    final Widget tag;
    final String ringkasUmur;
    if (analisa != null) {
      final tgl = tanggalPendek(analisa.tanggal);
      final hasil = analisa.hasil;
      if (hasil != null && hasil.selesai) {
        // Analisa selesai: tag memuat hasilnya (✓ TP1, ✓ TP2, ✗ CL, ◆
        // SIDEWAYS). Tanggal yang tampil adalah tanggal analisa.
        sub = '$tgl · ${namaHasilLegenda(hasil)}';
        tag = switch (hasil) {
          HasilSwing.tp1 => const ZyTag(ZyTagVarian.segar, label: '✓ TP1'),
          HasilSwing.tp2 => const ZyTag(ZyTagVarian.segar, label: '✓ TP2'),
          HasilSwing.cutLoss => const ZyTag(ZyTagVarian.basi, label: '✗ CL'),
          _ => const ZyTag(ZyTagVarian.kosong, label: '◆ SIDEWAYS'),
        };
        ringkasUmur = 'selesai, ${namaHasilLegenda(hasil)}';
      } else if (umur == null) {
        sub = tgl;
        tag = const ZyTag(ZyTagVarian.kosong, label: '-');
        ringkasUmur = 'umur tidak diketahui';
      } else if (umur.hariBursa == 0) {
        sub = '$tgl · hari ini';
        tag = const ZyTag(ZyTagVarian.segar, label: 'BARU');
        ringkasUmur = 'hari ini';
      } else {
        final n = umur.hariBursa;
        sub = '$tgl · $n hari bursa lalu';
        tag = TagStatusSwing(lihatStatus!, levelBatal: analisa.levelBatal);
        ringkasUmur =
            '$n hari bursa, '
            '${TagStatusSwing.ringkas(lihatStatus, levelBatal: analisa.levelBatal)}';
      }
    } else if (diminta) {
      sub = 'menunggu dijalankan manual';
      tag = const ZyTag(ZyTagVarian.sebagian, label: 'DIMINTA');
      ringkasUmur = 'diminta, menunggu dijalankan manual';
    } else {
      sub = 'belum pernah dianalisa';
      tag = const ZyTag(ZyTagVarian.kosong, label: 'BELUM');
      ringkasUmur = 'belum pernah dianalisa';
    }
    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      semanticLabel:
          'Saham $kode${terpilih ? ', terpilih' : ''}, umur analisa '
          '$ringkasUmur',
      onTap: () => ref.read(sahamTerpilihProvider.notifier).pilih(kode),
      builder: (context, hover, fokus) => Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        color: terpilih
            ? ZyColors.rowSel
            : (hover ? ZyColors.bg1 : Colors.transparent),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: Text(
                kode,
                style: ZyText.isiTabelAngka.copyWith(
                  fontWeight: FontWeight.w600,
                  color: terpilih ? ZyColors.accent : ZyColors.text,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              // Dua baris: tag panjang (mis. "BATAL · KENA SL") mempersempit
              // kolom ini; teksnya turun baris, tidak terpotong.
              child: Text(
                sub,
                maxLines: 2,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim),
              ),
            ),
            const SizedBox(width: 8),
            tag,
          ],
        ),
      ),
    );
  }
}

/// Baris judul kolom daftar: KODE, ANALISA TERAKHIR, STATUS.
class _JudulKolomDaftar extends StatelessWidget {
  const _JudulKolomDaftar();

  @override
  Widget build(BuildContext context) {
    final gaya = ZyText.catatan.copyWith(fontSize: 10, letterSpacing: 0.5);
    return Container(
      height: 26,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          SizedBox(width: 48, child: Text('KODE', style: gaya)),
          const SizedBox(width: 8),
          Expanded(child: Text('ANALISA TERAKHIR', style: gaya)),
          Text('STATUS', style: gaya),
        ],
      ),
    );
  }
}
