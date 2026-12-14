/// Analisa otomatis di HP (artboard 24 sampai 28, USULAN): tombol di Detail,
/// lembar konfirmasi, kartu kemajuan, kartu gagal, dan daftar permintaan di tab
/// Analisa. Belum termasuk notifikasi saat app ditutup dan perbandingan dengan
/// analisa lama.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../bersama/saham_terpilih.dart';
import '../../core/format/format_angka.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../data/models/permintaan_analisa.dart';
import '../../data/repositories/permintaan_analisa_repository.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_ihsg_seluler.dart';
import 'data_permintaan_hp.dart';
import 'komponen_ihsg.dart';
import 'rute_seluler.dart';

const String _perkiraan = '30 detik sampai 2 menit';

/// Lama proses, mis. "28 detik" atau "2 mnt 15 dtk"; "-" bila tidak ada.
String teksLama(int? milidetik) {
  if (milidetik == null) return teksKosong;
  final detik = (milidetik / 1000).round();
  if (detik < 60) return '${formatInt(detik)} detik';
  return '${formatInt(detik ~/ 60)} mnt ${formatInt(detik % 60)} dtk';
}

/// Label status singkat.
String labelStatus(PermintaanAnalisa p) => switch (p.status) {
  StatusPermintaan.antre => 'Antre',
  StatusPermintaan.berjalan => switch (p.tahap) {
    TahapPermintaan.analisa => 'Menganalisa',
    TahapPermintaan.periksa => 'Memeriksa',
    TahapPermintaan.simpan => 'Menyimpan',
    TahapPermintaan.ambilData || null => 'Mengambil data',
  },
  StatusPermintaan.selesai => 'Selesai',
  StatusPermintaan.gagal => 'Gagal',
  StatusPermintaan.ditolak => 'Ditolak',
  StatusPermintaan.batal => 'Dibatalkan',
};

/// Langkah yang sedang dikerjakan, 0 (antre) sampai 3 (memeriksa dan menyimpan);
/// 4 = selesai.
int langkahPermintaan(PermintaanAnalisa p) => switch (p.status) {
  StatusPermintaan.antre => 0,
  StatusPermintaan.selesai => 4,
  _ => switch (p.tahap) {
    TahapPermintaan.analisa => 2,
    TahapPermintaan.periksa || TahapPermintaan.simpan => 3,
    TahapPermintaan.ambilData || null => 1,
  },
};

TagSeluler _tag(PermintaanAnalisa p) {
  final (latar, warna) = switch (p.status) {
    StatusPermintaan.antre ||
    StatusPermintaan.berjalan => (WarnaSeluler.lavender, WarnaSeluler.dasar),
    StatusPermintaan.selesai => (WarnaSeluler.naikTipis, WarnaSeluler.naik),
    StatusPermintaan.gagal => (WarnaSeluler.turunTipis, WarnaSeluler.turun),
    StatusPermintaan.ditolak => (WarnaSeluler.kunyitTipis, WarnaSeluler.kunyit),
    StatusPermintaan.batal => (WarnaSeluler.permukaan2, WarnaSeluler.teks2),
  };
  return TagSeluler(labelStatus(p), latar: latar, warna: warna);
}

/// Bagian di tab Detail: tombol minta analisa, atau kemajuan bila sedang jalan.
class PanelMintaAnalisaHp extends ConsumerWidget {
  /// Membuat panel untuk [kode].
  const PanelMintaAnalisaHp({
    required this.kode,
    required this.adaAnalisa,
    required this.ringkasan,
    super.key,
  });

  /// Kode saham.
  final String kode;

  /// Sudah ada analisa sebelumnya.
  final bool adaAnalisa;

  /// Keadaan data harga saham ini.
  final RingkasanIhsg? ringkasan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(permintaanAnalisaProvider);
    final p = permintaanTerbaru(daftar.value ?? const [], kode);
    if (p != null && p.aktif) {
      return _KartuKemajuan(p, key: ValueKey(p.id));
    }
    final sekarang = ref.watch(waktuSekarangProvider);
    final gagal =
        p != null &&
        (p.status == StatusPermintaan.gagal ||
            p.status == StatusPermintaan.ditolak) &&
        sekarang.difference(p.dibuat) < const Duration(days: 1);
    final keterangan = daftar.hasError && daftar.value == null
        ? 'Daftar permintaan gagal dibaca.'
        : p != null && p.status == StatusPermintaan.selesai
        ? 'Permintaan ${tanggalJamWib(p.dibuat)} selesai dalam '
              '${teksLama(p.durasiMs)}.'
        : 'Hasil biasanya siap dalam $_perkiraan.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (gagal) ...[
          KartuSeluler(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tag(p),
                const SizedBox(height: 8),
                Text(
                  p.alasan ?? teksKosong,
                  style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                ),
              ],
            ),
          ),
          const SizedBox(height: BentukSeluler.antarKartu),
        ],
        TombolPil(
          label: adaAnalisa
              ? 'Analisa ulang dengan Claude'
              : 'Minta analisa Claude',
          lebarPenuh: true,
          tinggi: 60,
          onTekan: () => bukaLembarMinta(context, kode, ringkasan),
        ),
        const SizedBox(height: 8),
        Text(
          keterangan,
          textAlign: TextAlign.center,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
      ],
    );
  }
}

/// Waktu berjalan sejak [sejak], diperbarui tiap detik.
class _Berjalan extends StatefulWidget {
  const _Berjalan(this.sejak);

  final DateTime sejak;

  @override
  State<_Berjalan> createState() => _BerjalanState();
}

class _BerjalanState extends State<_Berjalan> {
  late final Timer _pewaktu;

  @override
  void initState() {
    super.initState();
    _pewaktu = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _pewaktu.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.now().difference(widget.sejak).inSeconds;
    final detik = d < 0 ? 0 : d;
    return TagSeluler(
      '${detik ~/ 60}:${(detik % 60).toString().padLeft(2, '0')}',
      latar: WarnaSeluler.dasar,
      warna: WarnaSeluler.teks,
    );
  }
}

/// Kartu lavender berisi lima tahap.
class _KartuKemajuan extends ConsumerWidget {
  const _KartuKemajuan(this.p, {super.key});

  final PermintaanAnalisa p;

  static const List<String> _langkah = [
    'Antre',
    'Mengambil data',
    'Claude menganalisa',
    'Memeriksa dan menyimpan',
    'Selesai',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kini = langkahPermintaan(p);
    TextStyle gaya(double ukuran, [FontWeight berat = FontWeight.w700]) =>
        HurufSeluler.isi(ukuran, berat: berat, warna: WarnaSeluler.dasar);
    return Semantics(
      liveRegion: true,
      child: KartuSeluler(
        warna: WarnaSeluler.lavender,
        radius: BentukSeluler.radiusHero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Analisa baru ${p.ticker}', style: gaya(15)),
                _Berjalan(p.dibuat),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              kini == 0 ? 'Menunggu antrean' : _langkah[kini],
              style: HurufSeluler.judul(28, warna: WarnaSeluler.dasar),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < _langkah.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  label:
                      '${_langkah[i]}, '
                      '${i < kini
                          ? 'selesai'
                          : i == kini
                          ? 'sedang dikerjakan'
                          : 'belum'}',
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      _Bulatan(
                        nomor: i + 1,
                        selesai: i < kini,
                        kini: i == kini,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _langkah[i],
                          style: gaya(
                            15,
                            i == kini ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Text(
              'Biasanya selesai dalam $_perkiraan. Kamu boleh pindah halaman.',
              style: gaya(14, FontWeight.w600),
            ),
            if (p.status == StatusPermintaan.antre) ...[
              const SizedBox(height: 12),
              TombolPil(
                label: 'Batalkan',
                latar: WarnaSeluler.dasar,
                teks: WarnaSeluler.lavender,
                onTekan: () => ref
                    .read(permintaanAnalisaProvider.notifier)
                    .batalkan(p.id)
                    .catchError((Object _) {}),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bulatan extends StatelessWidget {
  const _Bulatan({
    required this.nomor,
    required this.selesai,
    required this.kini,
  });

  final int nomor;
  final bool selesai;
  final bool kini;

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: selesai ? WarnaSeluler.dasar : null,
      border: selesai
          ? null
          : Border.all(color: WarnaSeluler.dasar, width: kini ? 6 : 1.5),
    ),
    child: selesai
        ? const IkonSeluler(
            JenisIkon.centang,
            ukuran: 16,
            warna: WarnaSeluler.lavender,
          )
        : kini
        ? null
        : Text(
            '$nomor',
            textScaler: TextScaler.noScaling,
            style: HurufSeluler.isi(
              13,
              berat: FontWeight.w800,
              warna: WarnaSeluler.dasar,
            ),
          ),
  );
}

/// Lembar konfirmasi sebelum mengirim.
void bukaLembarMinta(
  BuildContext context,
  String kode,
  RingkasanIhsg? ringkasan,
) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: WarnaSeluler.permukaan,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(BentukSeluler.radiusHero),
      ),
    ),
    builder: (_) => LembarMintaAnalisa(kode: kode, ringkasan: ringkasan),
  );
}

/// Isi lembar konfirmasi.
class LembarMintaAnalisa extends ConsumerStatefulWidget {
  /// Membuat lembar.
  const LembarMintaAnalisa({
    required this.kode,
    required this.ringkasan,
    super.key,
  });

  /// Kode saham.
  final String kode;

  /// Keadaan data harga.
  final RingkasanIhsg? ringkasan;

  @override
  ConsumerState<LembarMintaAnalisa> createState() => _LembarMintaState();
}

class _LembarMintaState extends ConsumerState<LembarMintaAnalisa> {
  bool _mengirim = false;
  String? _galat;

  Future<void> _kirim() async {
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    try {
      await ref.read(permintaanAnalisaProvider.notifier).kirim(widget.kode);
      if (mounted) Navigator.of(context).pop();
    } on KirimGagal catch (e) {
      if (mounted) {
        setState(() {
          _mengirim = false;
          _galat = e.pesan;
        });
      }
    }
  }

  Widget _baris(String judul, Widget nilai) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [
        Text(judul, style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2)),
        nilai,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final daftar = ref.watch(permintaanAnalisaProvider).value;
    final terpakai = daftar == null
        ? null
        : terpakaiHariIni(daftar, ref.watch(waktuSekarangProvider));
    final penuh = terpakai != null && terpakai >= batasHarianAnalisa;
    final r = widget.ringkasan;
    final tanggal = r?.tanggal;
    final tebal = HurufSeluler.isi(15, berat: FontWeight.w800);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        Semantics(
          header: true,
          child: Text(
            'Analisa ${widget.kode} dengan Claude',
            style: HurufSeluler.judul(24),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Server membaca harga, teknikal, IHSG, serta ML, broker, dan berita '
          'bila ada, lalu menulis analisa baru.',
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
        ),
        const SizedBox(height: 12),
        _baris(
          tanggal == null
              ? 'Harga'
              : 'Harga, tutup ${tanggalBursaPanjang(tanggal)}',
          r == null ? Text(teksKosong, style: tebal) : TagStatus(r.status),
        ),
        _baris('Perkiraan waktu', Text(_perkiraan, style: tebal)),
        _baris(
          'Dipakai hari ini',
          Text(
            terpakai == null
                ? teksKosong
                : '${formatInt(terpakai)} dari '
                      '${formatInt(batasHarianAnalisa)}',
            style: tebal,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Analisa lama tidak dihapus. Memakai API berbayar milikmu.',
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
        if (_galat != null) ...[
          const SizedBox(height: 12),
          Text(
            _galat!,
            style: HurufSeluler.isi(
              15,
              berat: FontWeight.w700,
              warna: WarnaSeluler.turun,
            ),
          ),
        ],
        const SizedBox(height: 16),
        TombolPil(
          label: _mengirim ? 'Mengirim…' : 'Kirim permintaan',
          lebarPenuh: true,
          tinggi: 56,
          onTekan: _mengirim || penuh ? null : _kirim,
        ),
      ],
    );
  }
}

/// Daftar permintaan 7 hari terakhir di tab Analisa.
class BagianPermintaanHp extends ConsumerWidget {
  /// Membuat bagian.
  const BagianPermintaanHp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(permintaanAnalisaProvider);
    final d = daftar.value;
    void buka(String kode) {
      ref.read(sahamTerpilihProvider.notifier).pilih(kode);
      context.go(rutDetailSeluler);
    }

    return BagianIhsg(
      judul: 'Permintaan analisa',
      keterangan: d == null
          ? teksKosong
          : 'Hari ini '
                '${formatInt(terpakaiHariIni(d, ref.watch(waktuSekarangProvider)))}'
                ' dari ${formatInt(batasHarianAnalisa)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (d == null && daftar.hasError)
            KartuKeadaan(
              'Daftar permintaan gagal dibaca.',
              onCoba: () => ref.invalidate(permintaanAnalisaProvider),
            )
          else if (d == null)
            const KartuTunggu()
          else if (d.isEmpty)
            const KartuKeadaan(
              'Belum ada permintaan dalam 7 hari terakhir.',
              judul: 'Belum ada',
            )
          else
            Material(
              color: WarnaSeluler.permukaan,
              borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < d.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: WarnaSeluler.garis),
                    _BarisPermintaan(d[i], onTekan: () => buka(d[i].ticker)),
                  ],
                ],
              ),
            ),
          const SizedBox(height: BentukSeluler.antarKartu),
          TombolPil(
            label: 'Minta analisa saham lain',
            latar: WarnaSeluler.permukaan2,
            teks: WarnaSeluler.teks,
            lebarPenuh: true,
            onTekan: () => context.go('$rutDetailSeluler?cari=1'),
          ),
        ],
      ),
    );
  }
}

class _BarisPermintaan extends StatelessWidget {
  const _BarisPermintaan(this.p, {required this.onTekan});

  final PermintaanAnalisa p;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) {
    final rincian = switch (p.status) {
      StatusPermintaan.selesai => teksLama(p.durasiMs),
      StatusPermintaan.gagal ||
      StatusPermintaan.ditolak => p.alasan ?? teksKosong,
      _ => null,
    };
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTekan,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(p.ticker, style: HurufSeluler.judul(20)),
                    _tag(p),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  rincian == null
                      ? tanggalJamWib(p.dibuat)
                      : '${tanggalJamWib(p.dibuat)} · $rincian',
                  style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
