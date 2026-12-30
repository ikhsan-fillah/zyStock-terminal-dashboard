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
import 'analisa_b/analisa_b_notifier.dart';
import 'analisa_b/format_analisa_b.dart';
import 'analisa_b/keadaan_analisa_b.dart';
import 'analisa_b/tampilan_analisa_naik.dart';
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

/// DD75. Kolom kiri Analisa swing "Pilih saham": kolom cari + tombol "Pilih",
/// kotak keputusan dan "Analisa naik tinggi", daftar saham yang pernah
/// dianalisa (kode, umur, tag), lalu "Belum dianalisa" sebagai kisi 3 kolom.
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
    // "Pernah dianalisa" termasuk yang permintaannya sedang menunggu. Selama
    // riwayat belum terbaca, semua ditampilkan sebagai baris.
    final riwayat = ref.watch(swingSemuaProvider).value;
    final pernah = <String>{for (final a in riwayat ?? const []) a.ticker};
    final baris = <String>[];
    final belum = <String>[];
    for (final k in tampil) {
      final diminta = ref.watch(permintaanMenungguProvider(k)) != null;
      (riwayat == null || pernah.contains(k) || diminta ? baris : belum).add(k);
    }
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Pilih saham',
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: ZyTextField(
                    label: 'Cari kode',
                    labelTampak: false,
                    tinggi: 28,
                    hint: 'Cari kode, mis. ADRO',
                    controller: _teks,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _pilih(),
                  ),
                ),
                const SizedBox(width: 6),
                ZyButton(
                  label: 'Pilih',
                  tinggi: 28,
                  onPressed: _sibuk ? null : _pilih,
                ),
              ],
            ),
          ),
          if (_galat != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(
                _galat!,
                style: ZyText.catatan.copyWith(color: ZyColors.tagNegFg),
              ),
            ),
          const KartuAnalisaNaik(),
          if (tampil.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Tidak ada kode di daftar yang cocok. Tekan Pilih untuk '
                'membuka kode yang diketik.',
                style: ZyText.catatan,
              ),
            ),
          for (final k in baris) _BarisSaham(kode: k),
          if (belum.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
              child: Text(
                'Belum dianalisa (${formatInt(belum.length)})',
                style: ZyText.catatan.copyWith(fontSize: 12),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: LayoutBuilder(
                builder: (context, batas) {
                  final lebar = (batas.maxWidth - 12) / 3;
                  return Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final k in belum)
                        SizedBox(
                          width: lebar,
                          child: _KotakKode(kode: k),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Satu kotak kode di kisi "Belum dianalisa".
class _KotakKode extends ConsumerWidget {
  const _KotakKode({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider) == kode;
    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      semanticLabel:
          'Saham $kode${terpilih ? ', terpilih' : ''}, belum pernah dianalisa',
      onTap: () => ref.read(sahamTerpilihProvider.notifier).pilih(kode),
      builder: (context, hover, fokus) => Container(
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: terpilih || hover ? ZyColors.rowSel : null,
          border: Border.all(
            color: terpilih ? ZyColors.accent : ZyColors.lineControl,
          ),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          kode,
          style: ZyText.isiTabelAngka.copyWith(
            fontWeight: FontWeight.w500,
            color: terpilih ? ZyColors.accent : ZyColors.text,
          ),
        ),
      ),
    );
  }
}

class _BarisSaham extends ConsumerWidget {
  const _BarisSaham({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider) == kode;
    final terbaru = ref.watch(swingTerbaruProvider(kode));
    final analisa = terbaru.value;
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
    } else if (!terbaru.hasValue) {
      // Belum terbaca atau gagal: bukan "belum pernah dianalisa" (aturan d).
      sub = '-';
      tag = const ZyTag(ZyTagVarian.kosong, label: '-');
      ringkasUmur = 'data analisa belum terbaca';
    } else {
      sub = 'belum pernah dianalisa';
      tag = const ZyTag(ZyTagVarian.kosong, label: 'BELUM');
      ringkasUmur = 'belum pernah dianalisa';
    }
    // DD81: analisa laptop yang sedang berjalan atau gagal tampil di baris.
    final keadaan = ref.watch(analisaBProvider);
    final laptop = switch (keadaan) {
      AnalisaBBerjalan(:final ticker, :final detik) when ticker == kode => (
        'Claude menganalisa · ${teksJamAnalisa(detik)}',
        const ZyTag(ZyTagVarian.ml, label: 'BERJALAN'),
        'analisa sedang berjalan',
      ),
      AnalisaBGagal(:final ticker, mungkinTersimpan: false)
          when ticker == kode =>
        (
          'percobaan gagal',
          const ZyTag(ZyTagVarian.gagal, label: 'GAGAL'),
          'percobaan analisa gagal',
        ),
      _ => null,
    };
    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      semanticLabel:
          'Saham $kode${terpilih ? ', terpilih' : ''}, umur analisa '
          '${laptop?.$3 ?? ringkasUmur}',
      onTap: () => ref.read(sahamTerpilihProvider.notifier).pilih(kode),
      builder: (context, hover, fokus) => Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: terpilih
              ? ZyColors.rowSel
              : (hover ? ZyColors.bg1 : Colors.transparent),
          border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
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
                laptop?.$1 ?? sub,
                maxLines: 2,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim),
              ),
            ),
            const SizedBox(width: 8),
            laptop?.$2 ?? tag,
          ],
        ),
      ),
    );
  }
}
