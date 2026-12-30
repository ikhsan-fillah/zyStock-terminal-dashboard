import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/kondisi_pasar.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/pemindai/pasar_global.dart';
import '../../core/berita/hari_bursa.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart'
    show tanggalSingkat, teksTertinggal;
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_sparkline.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import 'buka_detail.dart';
import 'data_ihsg_siang.dart';
import 'data_pasar.dart';
import 'panel_pemindai.dart' show teksPersenArah, warnaArah;

/// Teks "a dari t" untuk hitungan yang bergantung pada kolom terisi.
String teksDariTerisi(int n, int terisi) => '$n dari $terisi terisi';

/// DD53. Panel Kondisi pasar: jumlah di atas MA20 dan MA50, Stoch RSI di atas
/// 80 dan di bawah 20, tiga naik dan tiga turun terbesar. Dihitung dari saham
/// yang terisi di zyStock, BUKAN seluruh BEI. Naik, tetap, turun ada di strip.
class PanelKondisiPasar extends ConsumerWidget {
  /// Membuat panel.
  const PanelKondisiPasar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(kondisiPasarProvider);
    final acuan = ref.watch(tanggalAcuanProvider);
    final k = data.value;
    // LS1, LS3. Naik dan turun terbesar dari Ubah siang; sisanya penutupan.
    final gabung = ref.watch(pemindaiSiangProvider).value;
    final siang = gabung != null && gabung.siang
        ? (
            kondisi: hitungKondisiPasar(gabung.baris),
            belum: gabung.tanpaTransaksi.length,
          )
        : null;
    final status = k == null || k.total == 0
        ? null
        : statusKondisiPasar(k, acuan: acuan);
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulIhsg,
      judul: 'Kondisi pasar',
      aksi: status == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${k!.total} saham di zyStock', style: ZyText.keterangan),
                // DD101: kanvas menggambar keadaan segar, tanpa tag.
                if (status != FreshnessStatus.segar) ...[
                  const SizedBox(width: 6),
                  ZyStatusTag(status),
                ],
              ],
            ),
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 8),
      child: data.when(
        loading: () => const Text('Memuat…', style: ZyText.catatan),
        error: (_, _) => const ZyEmptyState(
          judul: 'Kondisi pasar gagal dibaca',
          penjelasan: 'Angka harian tidak bisa dibaca.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (k) => k.total == 0
            ? const ZyEmptyState(
                judul: 'Kondisi pasar menunggu data harian',
                penjelasan:
                    'Kondisi pasar dihitung dari angka harian di server (K3) '
                    'yang belum tersedia.',
                status: FreshnessStatus.kosong,
              )
            : _Isi(
                k: k,
                acuan: acuan,
                terbesar: siang?.kondisi ?? k,
                belum: siang?.belum,
              ),
      ),
    );
  }
}

/// Keterangan tanggal data daftar: "Data per 20 Nov", ditambah
/// "tertinggal n hari bursa" bila basi dan "n dari N saham pada tanggal itu"
/// bila sebagian saham lebih lama. Null bila tak ada tanggal.
String? teksTanggalKondisi(KondisiPasar k, DateTime? acuan) {
  final t = k.tanggalTerbaru;
  if (t == null) return null;
  final bagian = <String>['Data per ${tanggalSingkat(t)}'];
  final lag = acuan == null ? 0 : selisihHariBursa(t, acuan);
  if (lag > 0) bagian.add(teksTertinggal(lag));
  if (k.terisiTanggal < k.total) {
    bagian.add('${k.terisiTanggal} dari ${k.total} saham pada tanggal itu');
  }
  return bagian.join(' · ');
}

class _Isi extends StatelessWidget {
  const _Isi({
    required this.k,
    required this.acuan,
    required this.terbesar,
    this.belum,
  });

  final KondisiPasar k;
  final DateTime? acuan;
  final KondisiPasar terbesar;

  /// LS3. Null di luar jam harga siang.
  final int? belum;

  /// "13", atau "13 dari 105 terisi" bila tidak semua saham terisi.
  String _hitung(int n, int terisi) => terisi < k.total
      ? (terisi == 0 ? teksKosong : teksDariTerisi(n, terisi))
      : formatInt(n);

  /// "17 dari 109"; "-" bila tak satu pun terisi.
  String _dari(int n, int terisi) => terisi == 0
      ? teksKosong
      : (terisi < k.total ? teksDariTerisi(n, terisi) : '$n dari $terisi');

  @override
  Widget build(BuildContext context) {
    // Tanggal hanya ditulis bila ada yang tidak beres (basi atau sebagian).
    final t = k.tanggalTerbaru;
    final tertinggal =
        t != null && acuan != null && selisihHariBursa(t, acuan!) > 0;
    final catatan = tertinggal || k.terisiTanggal < k.total
        ? teksTanggalKondisi(k, acuan)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (belum != null)
          _Baris(
            'Belum ada transaksi hari ini',
            formatInt(belum!),
            tinggi: 27,
          ),
        _Baris('Di atas MA20', _dari(k.diAtasMa20, k.terisiMa20),
            tinggi: belum == null ? 30 : 27),
        _Baris(
          'Di atas MA50',
          _dari(k.diAtasMa50, k.terisiMa50),
          tinggi: belum == null ? 30 : 27,
        ),
        _Baris(
          'Stoch RSI di atas 80',
          _hitung(k.stochAtas, k.terisiStoch),
          warna: ZyColors.down,
          tinggi: belum == null ? 30 : 27,
        ),
        _Baris(
          'Stoch RSI di bawah 20',
          _hitung(k.stochBawah, k.terisiStoch),
          warna: ZyColors.up,
          tinggi: belum == null ? 30 : 27,
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Terbesar(
                judul: 'Naik terbesar',
                baris: terbesar.naikTerbesar,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Terbesar(
                judul: 'Turun terbesar',
                baris: terbesar.turunTerbesar,
              ),
            ),
          ],
        ),
        if (catatan != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              catatan,
              key: const ValueKey('tanggal-kondisi'),
              style: ZyText.catatan,
            ),
          ),
      ],
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(
    this.judul,
    this.nilai, {
    this.warna = ZyColors.text,
    this.tinggi = 30,
  });

  final double tinggi;

  final String judul;
  final String nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$judul: $nilai',
    excludeSemantics: true,
    child: Container(
      height: tinggi,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              judul,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            nilai,
            style: ZyText.isiTabelAngka.copyWith(
              color: nilai == teksKosong ? ZyColors.dim : warna,
            ),
          ),
        ],
      ),
    ),
  );
}

/// DD53. Tiga saham; menekan satu membuka Detail saham.
class _Terbesar extends ConsumerWidget {
  const _Terbesar({required this.judul, required this.baris});

  final String judul;
  final List<BarisPemindai> baris;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(height: 18, child: Text(judul, style: ZyText.keterangan)),
      if (baris.isEmpty)
        const SizedBox(
          height: 30,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(teksKosong, style: ZyText.isiTabelAngka),
          ),
        ),
      for (final b in baris)
        ZyFocusable(
          key: Key('dd-kondisi-${b.kode}'),
          radius: 2,
          semanticLabel:
              '${labelKode(b.kode)} ${teksPersenArah(b.ubahPct)}. '
              'Buka di Detail saham',
          onTap: () => bukaDetailSaham(context, ref, b.kode),
          builder: (context, hover, fokus) => Container(
            height: 30,
            decoration: BoxDecoration(
              color: hover ? ZyColors.rowSel : null,
              border: const Border(
                bottom: BorderSide(color: ZyColors.rowLine),
              ),
            ),
            child: Row(
              children: [
                Text(labelKode(b.kode), style: ZyText.isiTabelAngka),
                const SizedBox(width: 6),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      teksPersenArah(b.ubahPct),
                      style: ZyText.isiTabelAngka.copyWith(
                        color: warnaArah(b.ubahPct),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Panel Pasar global (N10): hanya simbol yang sudah di-ingest. Baris tanpa
/// data ditulis "-". Nasdaq, Nikkei, Straits Times, dan WTI menunggu S7.
class PanelPasarGlobal extends ConsumerWidget {
  /// Membuat panel.
  const PanelPasarGlobal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(pasarGlobalProvider);
    final acuan = ref.watch(tanggalAcuanProvider);
    final baris = data.value;
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulIhsg,
      judul: 'Pasar global dan kurs',
      aksi: baris == null ? null : ZyStatusTag(statusPasarGlobal(baris, acuan)),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      child: data.when(
        loading: () => const Text('Memuat…', style: ZyText.catatan),
        error: (_, _) => const ZyEmptyState(
          judul: 'Pasar global gagal dibaca',
          penjelasan: 'Harga simbol global tidak bisa dibaca.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (baris) => baris.every((b) => b.tanggal == null)
            ? const ZyEmptyState(
                judul: 'Belum ada harga global',
                penjelasan: 'Simbol global belum terambil.',
                status: FreshnessStatus.kosong,
              )
            : Column(children: [for (final b in baris) _BarisGlobalTile(b)]),
      ),
    );
  }
}

class _BarisGlobalTile extends StatelessWidget {
  const _BarisGlobalTile(this.b);

  final BarisGlobal b;

  @override
  Widget build(BuildContext context) {
    final ubah = teksPersenArah(b.ubahPct);
    final tutup = formatDesimal(b.tutup, 2);
    final tgl = b.tanggal == null ? teksKosong : formatTanggal(b.tanggal);
    return Semantics(
      container: true,
      label: '${b.simbol.nama}: tutup $tutup, ubah $ubah, tanggal $tgl',
      excludeSemantics: true,
      // Baris 43 px. Lebar sebanding kanvas, jadi tidak meluber saat sempit.
      child: Container(
        constraints: const BoxConstraints(minHeight: 43),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 110,
              child: Text(
                b.simbol.nama,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ZyText.isiTabel.copyWith(color: ZyColors.textBright),
              ),
            ),
            Expanded(
              flex: 50,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: b.deret.length < 2
                    ? const Text(teksKosong, style: ZyText.catatan)
                    : ZySparkline(
                        nilai: b.deret,
                        semanticLabel:
                            '${b.simbol.nama}: ${b.deret.length} penutupan '
                            'terakhir',
                        lebar: 44,
                      ),
              ),
            ),
            Expanded(
              flex: 76,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(tutup, style: ZyText.isiTabelAngka),
              ),
            ),
            Expanded(
              flex: 78,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  ubah,
                  style: ZyText.angkaKecil.copyWith(
                    color: warnaArah(b.ubahPct),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
