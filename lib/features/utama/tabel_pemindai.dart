import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../core/watchlist/riwayat.dart';
import '../shell/saham_terpilih.dart';
import '../watchlist/data_watchlist.dart';
import 'data_utama.dart';
import 'ringkasan_harga.dart';
import 'teknikal/data_teknikal.dart';
import 'teknikal/format_teknikal.dart';
import 'teks_ubah.dart';

/// Kolom tabel pemindai beserta bobot lebarnya (Lampiran C.3).
const List<(String, int)> kolomPemindai = [
  ('Kode', 11),
  ('Tutup', 10),
  ('Ubah', 12),
  ('RSI 14', 10),
  ('Tutup vs MA20', 13),
  ('MACD', 10),
  ('Vol / rata²', 11),
  ('Skor ML', 10),
  ('Broker', 10),
  ('Analisa swing', 13),
];

/// Tabel Pemindai watchlist (baris 3). Hanya saham dari tabel `watchlist`;
/// IHSG TIDAK ikut (keputusan P6; panduan P9 menyebut IHSG di baris pertama,
/// perbedaan itu dilaporkan ke Ikhsan). Kolom Kode, Tutup, Ubah, RSI 14,
/// Tutup vs MA20, MACD, dan Vol / rata² dihitung dari harga harian
/// ([jumlahBarPemindai] bar terakhir). Skor ML, Broker, dan Analisa swing
/// ditulis "-" (bukan angka pengisi) sampai repositorinya ada: P10, P11, P12.
class TabelPemindai extends ConsumerWidget {
  /// Membuat tabel pemindai.
  const TabelPemindai({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wl = ref.watch(watchlistProvider);
    return ZyPanel(
      judul: 'Pemindai watchlist',
      aksi: const ZyTag(ZyTagVarian.info, label: 'FUNDAMENTAL: DITUNDA'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: wl.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Memuat watchlist…', style: ZyText.catatan),
        ),
        error: (_, _) => const ZyEmptyState(
          judul: 'Watchlist gagal dibaca',
          penjelasan: 'Pemindai memakai tabel watchlist yang tidak bisa dibaca.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (daftar) => daftar.isEmpty
            ? const ZyEmptyState(
                judul: 'Watchlist kosong',
                penjelasan: 'Belum ada saham aktif untuk dipindai.',
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Text(
                      'kolom teknikal dihitung dari harga harian · '
                      'klik baris untuk memilih saham',
                      style: ZyText.catatan,
                    ),
                  ),
                  const _HeaderPemindai(),
                  for (final w in daftar) BarisPemindai(kode: w.ticker),
                ],
              ),
      ),
    );
  }
}

class _HeaderPemindai extends StatelessWidget {
  const _HeaderPemindai();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          for (final (nama, bobot) in kolomPemindai)
            Expanded(
              flex: bobot,
              child: Text(
                nama,
                maxLines: 1,
                overflow: TextOverflow.clip,
                textAlign: nama == 'Kode' ? TextAlign.left : TextAlign.right,
                style: ZyText.catatan,
              ),
            ),
        ],
      ),
    );
  }
}

/// Satu baris pemindai untuk saham [kode]. Memilih baris mengganti saham
/// terpilih.
class BarisPemindai extends ConsumerWidget {
  /// Membuat baris pemindai.
  const BarisPemindai({required this.kode, super.key});

  /// Kode saham (bukan IHSG).
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider) == kode;
    final bar = ref.watch(barUtamaProvider(kode));
    // Saham dengan riwayat < 60 bar: "backfill", semua nilai "-" (bukan 0).
    final backfill = !isIndeks(kode) &&
        ref.watch(statusRiwayatProvider(kode)) == StatusRiwayat.backfill;
    final r = (bar.value == null || backfill)
        ? null
        : RingkasanHarga.dariBar(kode, bar.value!);
    final teknikal = ref.watch(teknikalPemindaiProvider(kode));
    final ringkasan = backfill ? null : teknikal.value?.ringkasan;
    final memuat = !backfill && teknikal.isLoading;
    Widget sel(int indeks, Widget isi) => Expanded(
          flex: kolomPemindai[indeks].$2,
          child: Align(
            alignment: indeks == 0 ? Alignment.centerLeft : Alignment.centerRight,
            child: isi,
          ),
        );
    const kosong = Text(teksKosong, style: ZyText.isiTabelAngka);

    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      semanticLabel: 'Pemindai $kode${terpilih ? ', terpilih' : ''}',
      onTap: () => ref.read(sahamTerpilihProvider.notifier).pilih(kode),
      builder: (context, hover, fokus) => Container(
        height: 26,
        decoration: BoxDecoration(
          color: terpilih
              ? ZyColors.rowSel
              : (hover ? ZyColors.panel : Colors.transparent),
          border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            sel(
              0,
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    labelKode(kode),
                    style: ZyText.isiTabelAngka.copyWith(
                      fontWeight: terpilih ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  if (backfill) ...[
                    const SizedBox(width: 6),
                    Text(
                      'backfill',
                      maxLines: 1,
                      style: ZyText.catatan.copyWith(
                        color: ZyColors.warn,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            sel(
              1,
              Text(
                r == null
                    ? (bar.isLoading && !backfill ? '…' : teksKosong)
                    : formatHargaKode(kode, r.tutup),
                style: ZyText.isiTabelAngka,
              ),
            ),
            sel(2, TeksUbah(ringkasan: r)),
            sel(3, _SelPemindai(selRsi(ringkasan), memuat: memuat, tampilkanKata: true)),
            sel(4, _SelPemindai(selTutupVsMa20(ringkasan), memuat: memuat)),
            sel(5, _SelPemindai(selMacd(ringkasan), memuat: memuat)),
            sel(6, _SelPemindai(selVolume(ringkasan), memuat: memuat)),
            for (var i = 7; i < kolomPemindai.length; i++) sel(i, kosong),
          ],
        ),
      ),
    );
  }
}

/// Satu sel teknikal di baris pemindai. Kata zona RSI ("jenuh beli",
/// "jenuh jual") ikut tampil bila ekstrem, supaya warna bukan satu-satunya
/// penanda. Nilai kosong ditulis "-" netral.
class _SelPemindai extends StatelessWidget {
  const _SelPemindai(this.sel, {this.memuat = false, this.tampilkanKata = false});

  final SelTeknikal sel;
  final bool memuat;
  final bool tampilkanKata;

  @override
  Widget build(BuildContext context) {
    if (memuat) return const Text('…', style: ZyText.isiTabelAngka);
    final kata = sel.kata;
    final ekstrem = tampilkanKata && kata != null && kata != 'netral' && !sel.kosong;
    return Semantics(
      label: '${sel.kosong ? 'tidak ada data' : sel.teks}${ekstrem ? ', $kata' : ''}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              sel.teks,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.clip,
              style: ZyText.isiTabelAngka.copyWith(color: sel.warna),
            ),
          ),
          if (ekstrem) ...[
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                kata,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: ZyText.catatan.copyWith(color: ZyColors.warn),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
