import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/hasil_cek.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_kv_row.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'cek_provider.dart';
import 'muat_harga_controller.dart';
import 'rute.dart';

/// Smoke test koneksi (rute debug /cek): bukti kunci, login, dan RLS bekerja.
class LayarCek extends ConsumerWidget {
  /// Membuat layar cek koneksi.
  const LayarCek({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasil = ref.watch(cekKoneksiProvider);
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text('Cek koneksi', style: ZyText.judulBesar),
                    const Spacer(),
                    ZyButton(
                      label: 'Ulangi',
                      kecil: true,
                      onPressed: () => ref.invalidate(cekKoneksiProvider),
                    ),
                    const SizedBox(width: 6),
                    ZyButton(
                      label: 'Kembali',
                      kecil: true,
                      onPressed: () => context.go(rutUtama),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Hanya membaca. Bukti bahwa kunci publishable, login, dan RLS bekerja.',
                  style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
                ),
                const SizedBox(height: 12),
                hasil.when(
                  loading: () => const _Menunggu(),
                  error: (_, _) => const _Kotak(
                    judul: 'Cek koneksi',
                    status: ZyTagVarian.gagal,
                    isi: [
                      Text('Cek koneksi gagal dijalankan.',
                          style: ZyText.isiTabel),
                    ],
                  ),
                  data: (h) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _KartuBarIhsg(langkah: h.barIhsg),
                      const SizedBox(height: 8),
                      _KartuFreshness(langkah: h.freshness),
                      const SizedBox(height: 8),
                      _KartuWatchlist(langkah: h.watchlist),
                      const SizedBox(height: 8),
                      const _KartuMuatBbca(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Menunggu extends StatelessWidget {
  const _Menunggu();

  @override
  Widget build(BuildContext context) => const _Kotak(
        judul: 'Membaca…',
        status: ZyTagVarian.info,
        isi: [Text('Menunggu jawaban Supabase.', style: ZyText.isiTabel)],
      );
}

class _Kotak extends StatelessWidget {
  const _Kotak({required this.judul, required this.status, required this.isi});

  final String judul;
  final ZyTagVarian status;
  final List<Widget> isi;

  @override
  Widget build(BuildContext context) => ZyPanel(
        judul: judul,
        aksi: ZyTag(status),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: isi),
      );
}

String _jumlahBaris(int n) => '${formatInt(n)} baris';

class _KartuBarIhsg extends StatelessWidget {
  const _KartuBarIhsg({required this.langkah});

  final LangkahCek<RingkasanBarIhsg> langkah;

  @override
  Widget build(BuildContext context) => switch (langkah) {
        CekGagal(:final pesan) => _Kotak(
            judul: 'a. price_history ^JKSE',
            status: ZyTagVarian.gagal,
            isi: [Text(pesan, style: ZyText.isiTabel)],
          ),
        CekBerhasil(:final nilai) => _Kotak(
            judul: 'a. price_history ^JKSE',
            status: nilai.jumlahBar > 0 ? ZyTagVarian.segar : ZyTagVarian.kosong,
            isi: [
              ZyKvRow(label: 'Jumlah bar', nilai: formatInt(nilai.jumlahBar)),
              ZyKvRow(
                label: 'Tanggal terakhir',
                nilai: formatTanggalHari(nilai.tanggalTerakhir),
              ),
              if (nilai.jumlahBar == 0)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Tidak ada baris. Bila ini tidak terduga, kemungkinan RLS '
                    '(belum login sebagai pemilik). Jangan diakali dengan service_role.',
                    style: ZyText.catatan,
                  ),
                ),
            ],
          ),
      };
}

class _KartuFreshness extends StatelessWidget {
  const _KartuFreshness({required this.langkah});

  final LangkahCek<RingkasanFreshness?> langkah;

  @override
  Widget build(BuildContext context) => switch (langkah) {
        CekGagal(:final pesan) => _Kotak(
            judul: 'b. v_price_freshness',
            status: ZyTagVarian.gagal,
            isi: [Text(pesan, style: ZyText.isiTabel)],
          ),
        CekBerhasil(nilai: null) => const _Kotak(
            judul: 'b. v_price_freshness',
            status: ZyTagVarian.kosong,
            isi: [ZyKvRow(label: 'Baris dibaca', nilai: '0 baris')],
          ),
        CekBerhasil(:final nilai?, :final jumlahBaris) => _Kotak(
            judul: 'b. v_price_freshness',
            status: ZyTagVarian.segar,
            isi: [
              ZyKvRow(label: 'Baris dibaca', nilai: _jumlahBaris(jumlahBaris)),
              ZyKvRow(label: 'ticker', nilai: nilai.ticker),
              ZyKvRow(
                label: 'status (mentah)',
                nilai: nilai.status ?? teksKosong,
              ),
              ZyKvRow(
                label: 'status panel (pemetaan USULAN)',
                nilaiWidget: ZyStatusTag(
                  FreshnessStatus.dariViewHarga(
                    status: nilai.status,
                    isMacro: nilai.isMacro ?? false,
                    lagDays: nilai.lagDays,
                  ),
                ),
              ),
              ZyKvRow(label: 'last_date', nilai: formatTanggal(nilai.lastDate)),
              ZyKvRow(label: 'ref_date', nilai: formatTanggal(nilai.refDate)),
              ZyKvRow(label: 'lag_days', nilai: formatInt(nilai.lagDays)),
              ZyKvRow(label: 'n_bars', nilai: formatInt(nilai.nBars)),
            ],
          ),
      };
}

class _KartuWatchlist extends StatelessWidget {
  const _KartuWatchlist({required this.langkah});

  final LangkahCek<RingkasanWatchlist?> langkah;

  @override
  Widget build(BuildContext context) => switch (langkah) {
        CekGagal(:final pesan) => _Kotak(
            judul: 'c. watchlist (milik Anda)',
            status: ZyTagVarian.gagal,
            isi: [Text(pesan, style: ZyText.isiTabel)],
          ),
        CekBerhasil(nilai: null) => const _Kotak(
            judul: 'c. watchlist (milik Anda)',
            status: ZyTagVarian.kosong,
            isi: [ZyKvRow(label: 'Baris dibaca', nilai: '0 baris')],
          ),
        CekBerhasil(:final nilai?, :final jumlahBaris) => _Kotak(
            judul: 'c. watchlist (milik Anda)',
            status: ZyTagVarian.segar,
            isi: [
              ZyKvRow(label: 'Baris dibaca', nilai: _jumlahBaris(jumlahBaris)),
              ZyKvRow(label: 'ticker', nilai: nilai.ticker),
              ZyKvRow(
                label: 'is_active',
                nilai: switch (nilai.isActive) {
                  true => 'ya',
                  false => 'tidak',
                  null => teksKosong,
                },
              ),
            ],
          ),
      };
}

/// Uji "tidak terpotong di 1.000 baris": memuat 5 tahun BBCA lewat
/// HargaRepository dan membandingkan jumlahnya dengan n_bars.
class _KartuMuatBbca extends ConsumerWidget {
  const _KartuMuatBbca();

  static const String _kode = 'BBCA';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(muatHargaControllerProvider);
    final berjalan = state is MuatBerjalan;
    return ZyPanel(
      judul: 'd. HargaRepository (5 tahun $_kode)',
      aksi: ZyButton(
        label: berjalan ? 'Memuat…' : 'Muat 5 tahun $_kode',
        kecil: true,
        onPressed: berjalan
            ? null
            : () => ref.read(muatHargaControllerProvider.notifier).muat(_kode),
      ),
      child: switch (state) {
        MuatBelum() => const Text(
            'Tekan tombol untuk memuat bar harian ± 5 tahun (lebih dari satu '
            'halaman 1.000 baris).',
            style: ZyText.catatan,
          ),
        MuatBerjalan() => const Text('Memuat…', style: ZyText.isiTabel),
        MuatGagal(:final pesan) => Text(pesan, style: ZyText.isiTabel),
        MuatSelesai(:final ringkasan) => _HasilMuat(ringkasan: ringkasan),
      },
    );
  }
}

class _HasilMuat extends StatelessWidget {
  const _HasilMuat({required this.ringkasan});

  final RingkasanMuat ringkasan;

  @override
  Widget build(BuildContext context) {
    final r = ringkasan;
    final cocok = r.nBarsView == null
        ? teksKosong
        : (r.jumlahBar == r.nBarsView ? 'ya' : 'tidak (selisih ${formatInt(r.nBarsView! - r.jumlahBar)})');
    return Column(
      children: [
        ZyKvRow(label: 'Bar dimuat', nilai: formatInt(r.jumlahBar)),
        ZyKvRow(label: 'Tanggal awal', nilai: formatTanggal(r.tanggalAwal)),
        ZyKvRow(label: 'Tanggal akhir', nilai: formatTanggal(r.tanggalAkhir)),
        ZyKvRow(label: 'n_bars (v_price_freshness)', nilai: formatInt(r.nBarsView)),
        ZyKvRow(label: 'Sama dengan n_bars', nilai: cocok),
        ZyKvRow(
          label: 'Lebih dari 1.000 bar (lewat 1 halaman)',
          nilai: r.lebihDariSatuHalaman ? 'ya' : 'tidak',
        ),
      ],
    );
  }
}
