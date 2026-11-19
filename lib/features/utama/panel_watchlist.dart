import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_sparkline.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/saham_terpilih.dart';
import 'data_utama.dart';
import 'ringkasan_harga.dart';
import 'teks_ubah.dart';

/// Panel watchlist (lebar 290). IHSG disematkan paling atas, HANYA di
/// aplikasi (tidak dari tabel `watchlist`) dan tidak dihitung sebagai saham
/// watchlist. Di bawahnya saham dari tabel `watchlist` yang aktif. Memilih
/// baris mengganti saham terpilih. Menambah/menghapus dikerjakan di P7.
class PanelWatchlist extends ConsumerWidget {
  /// Membuat panel watchlist.
  const PanelWatchlist({super.key});

  /// Lebar panel menurut tata letak.
  static const double lebar = 290;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wl = ref.watch(watchlistProvider);
    final judul = wl.when(
      data: (daftar) => 'Watchlist · ${daftar.length} saham + IHSG',
      loading: () => 'Watchlist · … saham + IHSG',
      error: (_, _) => 'Watchlist · IHSG',
    );

    return ZyPanel(
      judul: judul,
      // Menambah saham dibuat di P7.
      aksi: const ZyButton(label: '+ Tambah', kecil: true, onPressed: null),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Q3: tidak ada kolom penanda broker di tabel, jadi jumlahnya "-".
          const Padding(
            padding: EdgeInsets.only(bottom: 2),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text('Broker -/7', style: ZyText.catatan),
            ),
          ),
          const _Header(),
          const BarisSaham(kode: kodeIhsgYahoo),
          ...wl.when(
            data: (daftar) => daftar.isEmpty
                ? const [_KosongWatchlist()]
                : [for (final w in daftar) BarisSaham(kode: w.ticker)],
            loading: () => const [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Memuat watchlist…', style: ZyText.catatan),
              ),
            ],
            error: (_, _) => const [_GalatWatchlist()],
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    const gaya = ZyText.catatan;
    return Container(
      height: 22,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: const Row(
        children: [
          SizedBox(width: _kKode, child: Text('Kode', style: gaya)),
          SizedBox(width: _kSpark, child: Text('20 hari', style: gaya)),
          Expanded(child: Text('Tutup', style: gaya, textAlign: TextAlign.right)),
          SizedBox(
            width: _kUbah,
            child: Text('Ubah', style: gaya, textAlign: TextAlign.right),
          ),
          SizedBox(
            width: _kB,
            child: Text('B', style: gaya, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

const double _kKode = 44;
const double _kSpark = 56;
const double _kUbah = 82;
const double _kB = 18;

class _KosongWatchlist extends StatelessWidget {
  const _KosongWatchlist();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: 8),
        child: ZyEmptyState(
          judul: 'Watchlist kosong',
          penjelasan: 'Belum ada saham aktif di tabel watchlist. Menambah saham '
              'dibuat di P7.',
          tag: ZyTag(ZyTagVarian.faseBerikutnya),
        ),
      );
}

class _GalatWatchlist extends StatelessWidget {
  const _GalatWatchlist();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: 8),
        child: ZyEmptyState(
          judul: 'Watchlist gagal dibaca',
          penjelasan: 'Tabel watchlist tidak bisa dibaca. IHSG tetap tersedia.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
      );
}

/// Satu baris saham: kode, grafik mini 20 hari, tutup, ubah, penanda B.
/// Data per baris dimuat sendiri; baris yang gagal atau kosong menulis "-".
class BarisSaham extends ConsumerWidget {
  /// Membuat baris untuk [kode] (saham atau `^JKSE`).
  const BarisSaham({required this.kode, super.key});

  /// Kode saham atau [kodeIhsgYahoo].
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider) == kode;
    final bar = ref.watch(barUtamaProvider(kode));
    final ringkasan = bar.value == null ? null : RingkasanHarga.dariBar(kode, bar.value!);
    final semua = bar.value?.map((b) => b.close).whereType<double>().toList() ??
        const <double>[];
    final penutupan =
        semua.length > 20 ? semua.sublist(semua.length - 20) : semua;
    final nama = labelKode(kode);

    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      semanticLabel: _label(nama, terpilih, ringkasan),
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
            SizedBox(
              width: _kKode,
              child: Text(
                nama,
                maxLines: 1,
                style: ZyText.isiTabelAngka.copyWith(
                  fontWeight: terpilih ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            SizedBox(
              width: _kSpark,
              child: penutupan.length >= 2
                  ? ZySparkline(
                      nilai: penutupan,
                      semanticLabel: 'Grafik mini 20 hari $nama',
                      lebar: _kSpark - 4,
                    )
                  : const Text(teksKosong, style: ZyText.isiTabelAngka),
            ),
            Expanded(
              child: Text(
                ringkasan == null
                    ? (bar.isLoading ? '…' : teksKosong)
                    : formatHargaKode(kode, ringkasan.tutup),
                textAlign: TextAlign.right,
                maxLines: 1,
                style: ZyText.isiTabelAngka,
              ),
            ),
            SizedBox(
              width: _kUbah,
              child: Align(
                alignment: Alignment.centerRight,
                child: TeksUbah(ringkasan: ringkasan),
              ),
            ),
            // Penanda B (broker) nonaktif sampai Q3 dijawab.
            const SizedBox(
              width: _kB,
              child: Text(
                teksKosong,
                textAlign: TextAlign.right,
                style: ZyText.isiTabelAngka,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _label(String nama, bool terpilih, RingkasanHarga? r) {
    final harga = r == null ? 'tidak ada data' : 'tutup ${formatHargaKode(r.kode, r.tutup)}';
    return '$nama, $harga${terpilih ? ', terpilih' : ''}';
  }
}
