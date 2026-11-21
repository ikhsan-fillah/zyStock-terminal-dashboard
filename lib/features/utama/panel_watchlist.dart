import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/watchlist/riwayat.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_sparkline.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/saham_terpilih.dart';
import '../watchlist/aksi_nonaktifkan.dart';
import '../watchlist/data_watchlist.dart';
import '../watchlist/form_tambah.dart';
import 'data_utama.dart';
import 'ringkasan_harga.dart';
import 'teks_ubah.dart';

/// Panel watchlist (lebar 290). IHSG disematkan paling atas, HANYA di
/// aplikasi (tidak dari tabel `watchlist`) dan tidak dihitung sebagai saham
/// watchlist. Di bawahnya saham dari tabel `watchlist` yang aktif. Memilih
/// baris mengganti saham terpilih. "+ Tambah" membuka kolom input kode;
/// saham terpilih bisa dikeluarkan (dinonaktifkan) dengan konfirmasi.
class PanelWatchlist extends ConsumerStatefulWidget {
  /// Membuat panel watchlist.
  const PanelWatchlist({super.key});

  /// Lebar panel menurut tata letak.
  static const double lebar = 290;

  @override
  ConsumerState<PanelWatchlist> createState() => _PanelWatchlistState();
}

class _PanelWatchlistState extends ConsumerState<PanelWatchlist> {
  bool _formTerbuka = false;

  @override
  Widget build(BuildContext context) {
    final wl = ref.watch(watchlistProvider);
    final terpilih = ref.watch(sahamTerpilihProvider);
    final jumlahBroker = ref.watch(jumlahBrokerProvider);
    final judul = wl.when(
      data: (daftar) => 'Watchlist · ${daftar.length} saham + IHSG',
      loading: () => 'Watchlist · … saham + IHSG',
      error: (_, _) => 'Watchlist · IHSG',
    );
    final terpilihDiWatchlist =
        wl.value?.any((e) => e.ticker == terpilih) ?? false;

    return ZyPanel(
      judul: judul,
      aksi: ZyButton(
        label: '+ Tambah',
        kecil: true,
        selected: _formTerbuka,
        semanticLabel: 'Tambah saham ke watchlist',
        onPressed: () => setState(() => _formTerbuka = !_formTerbuka),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_formTerbuka)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: FormTambahWatchlist(
                onSelesai: () => setState(() => _formTerbuka = false),
              ),
            ),
          // Q3: tanpa kolom penanda di tabel, jumlahnya "-" (bukan 0).
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text('Broker ${teksBrokerTerpakai(jumlahBroker)}',
                  style: ZyText.catatan),
            ),
          ),
          const _Header(),
          const BarisSaham(kode: kodeIhsgYahoo),
          ...wl.when(
            data: (daftar) => daftar.isEmpty
                ? const [_KosongWatchlist()]
                : [
                    for (final w in daftar)
                      BarisSaham(kode: w.ticker, brokerCollect: w.brokerCollect),
                  ],
            loading: () => const [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Memuat watchlist…', style: ZyText.catatan),
              ),
            ],
            error: (_, _) => const [_GalatWatchlist()],
          ),
          if (terpilihDiWatchlist) AksiNonaktifkan(kode: terpilih),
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
          penjelasan: 'Belum ada saham aktif di tabel watchlist. Tekan '
              '"+ Tambah" untuk menambah saham.',
          status: FreshnessStatus.kosong,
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
  /// Membuat baris untuk [kode] (saham atau `^JKSE`). [brokerCollect] null
  /// berarti kolom penanda belum ada di baris yang dibaca (Q3).
  const BarisSaham({required this.kode, this.brokerCollect, super.key});

  /// Kode saham atau [kodeIhsgYahoo].
  final String kode;

  /// Penanda ikut koleksi broker; null = kolom belum ada.
  final bool? brokerCollect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider) == kode;
    final bar = ref.watch(barUtamaProvider(kode));
    // Saham dengan riwayat < 60 bar: "backfill" amber, harga dan ubah "-".
    final backfill = !isIndeks(kode) &&
        ref.watch(statusRiwayatProvider(kode)) == StatusRiwayat.backfill;
    final ringkasan = (bar.value == null || backfill)
        ? null
        : RingkasanHarga.dariBar(kode, bar.value!);
    final semua = backfill
        ? const <double>[]
        : bar.value?.map((b) => b.close).whereType<double>().toList() ??
            const <double>[];
    final penutupan =
        semua.length > 20 ? semua.sublist(semua.length - 20) : semua;
    final nama = labelKode(kode);

    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      semanticLabel: _label(nama, terpilih, ringkasan, backfill),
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
              child: backfill
                  ? Text(
                      'backfill',
                      maxLines: 1,
                      style: ZyText.catatan.copyWith(
                        color: ZyColors.warn,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : penutupan.length >= 2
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
                    ? (bar.isLoading && !backfill ? '…' : teksKosong)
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
            SizedBox(
              width: _kB,
              child: isIndeks(kode)
                  ? const Text(
                      teksKosong,
                      textAlign: TextAlign.right,
                      style: ZyText.isiTabelAngka,
                    )
                  : _PenandaB(brokerCollect: brokerCollect),
            ),
          ],
        ),
      ),
    );
  }

  static String _label(
      String nama, bool terpilih, RingkasanHarga? r, bool backfill) {
    final harga = backfill
        ? 'riwayat belum cukup, butuh backfill'
        : r == null
            ? 'tidak ada data'
            : 'tutup ${formatHargaKode(r.kode, r.tutup)}';
    return '$nama, $harga${terpilih ? ', terpilih' : ''}';
  }
}

/// Penanda B (ikut koleksi broker). Selama kolom penyimpanan belum ada (Q3)
/// tombolnya nonaktif dengan tooltip; aplikasi tidak menyimpan ke tabel mana
/// pun. Bila kolom sudah terbaca, hanya menampilkan nilainya (mengubahnya
/// dikerjakan setelah kolom ada).
class _PenandaB extends StatelessWidget {
  const _PenandaB({required this.brokerCollect});

  final bool? brokerCollect;

  static const String keterangan =
      'Kolom penyimpanan belum ada (lihat docs/permintaan-skema.md)';

  @override
  Widget build(BuildContext context) {
    final nilai = brokerCollect;
    if (nilai == null) {
      return Tooltip(
        message: keterangan,
        child: Semantics(
          label: 'Penanda broker nonaktif. $keterangan',
          excludeSemantics: true,
          child: Text(
            'B',
            textAlign: TextAlign.right,
            style: ZyText.isiTabelAngka.copyWith(color: ZyColors.mute),
          ),
        ),
      );
    }
    return Semantics(
      label: nilai ? 'Ikut koleksi broker' : 'Tidak ikut koleksi broker',
      excludeSemantics: true,
      child: Text(
        nilai ? 'B' : '·',
        textAlign: TextAlign.right,
        style: ZyText.isiTabelAngka.copyWith(
          color: nilai ? ZyColors.accent : ZyColors.mute,
          fontWeight: nilai ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
    );
  }
}
