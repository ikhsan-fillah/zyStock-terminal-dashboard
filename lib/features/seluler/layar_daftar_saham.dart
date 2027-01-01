/// Halaman Daftar saham (artboard 03 sampai 03d; MD1 sampai MD9). Hanya
/// membaca: tidak ada tombol tambah atau hapus saham.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/seluler/daftar_saham.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/catatan_maju.dart' show LingkupDaftar;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/data_utama.dart';
import 'baris_saham_hari.dart';
import 'data_daftar_saham.dart';
import 'komponen_ihsg.dart';
import 'kontrol_cache.dart';
import 'rute_seluler.dart';
import 'segmen_daftar.dart';

const Map<UrutDaftar, String> _namaUrut = {
  UrutDaftar.bergerak: 'Paling bergerak',
  UrutDaftar.naik: 'Naik',
  UrutDaftar.turun: 'Turun',
  UrutDaftar.kode: 'Kode',
};

/// Halaman daftar.
class LayarDaftarSaham extends ConsumerStatefulWidget {
  /// Membuat halaman.
  const LayarDaftarSaham({super.key});

  @override
  ConsumerState<LayarDaftarSaham> createState() => _LayarDaftarSahamState();
}

class _LayarDaftarSahamState extends ConsumerState<LayarDaftarSaham> {
  final _teks = TextEditingController();
  UrutDaftar _urut = UrutDaftar.bergerak;

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  /// Keanggotaan daftar lain yang ditulis di bawah kode.
  String? _tanda(
    String kode,
    LingkupDaftar? daftar,
    Set<String> broker,
    Set<String> watchlist,
  ) {
    if (daftar != LingkupDaftar.broker && broker.contains(kode)) {
      return 'Broker';
    }
    if (daftar != LingkupDaftar.watchlist && watchlist.contains(kode)) {
      return 'Watchlist';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final cari = _teks.text.trim().toUpperCase();
    final mencari = cari.isNotEmpty;
    final daftar = ref.watch(pilihanDaftarProvider);
    // MD5. Cari selalu di semua saham aktif.
    final dipakai = mencari ? LingkupDaftar.semua : daftar;
    final kode = ref.watch(kodeDaftarProvider(dipakai));
    final semua = ref.watch(butirDaftarProvider(dipakai));
    final persen = {for (final b in semua) b.kode: b.persen};
    final tampil = urutDaftar([
      for (final k in cocokkanKode(kode.value ?? const [], cari))
        (kode: k, persen: persen[k]),
    ], _urut);
    final broker = {...?ref.watch(kodeDaftarProvider(LingkupDaftar.broker)).value};
    final watchlist = {
      ...?ref.watch(kodeDaftarProvider(LingkupDaftar.watchlist)).value,
    };
    final jam = ref.watch(jamSiangProvider);
    final acuan = ref.watch(tanggalAcuanProvider);
    final media = MediaQuery.of(context);

    final kepala = <Widget>[
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text('Daftar saham', style: HurufSeluler.judul(27)),
              ),
            ),
            if (jam != null) ...[
              TagStatus(ref.watch(siangProvider.select((s) => s.status))),
              const SizedBox(width: 8),
            ],
            TombolBulat(
              ikon: JenisIkon.silang,
              label: 'Tutup',
              onTekan: () => context.canPop()
                  ? context.pop()
                  : context.go(rutIhsgSeluler),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
        child: TextField(
          controller: _teks,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.search,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
          style: HurufSeluler.isi(17, berat: FontWeight.w600),
          decoration: InputDecoration(
            hintText: 'Cari kode, mis. BBRI',
            hintStyle: HurufSeluler.isi(17, warna: WarnaSeluler.teks3),
            filled: true,
            fillColor: WarnaSeluler.permukaan,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(32),
              borderSide: BorderSide.none,
            ),
            prefixIcon: const Center(
              widthFactor: 1,
              heightFactor: 1,
              child: IkonSeluler(
                JenisIkon.cari,
                ukuran: 20,
                warna: WarnaSeluler.teks2,
              ),
            ),
            suffixIcon: !mencari
                ? null
                : IconButton(
                    tooltip: 'Hapus isian',
                    onPressed: () => setState(_teks.clear),
                    icon: const IkonSeluler(
                      JenisIkon.silang,
                      ukuran: 18,
                      warna: WarnaSeluler.teks2,
                    ),
                  ),
          ),
        ),
      ),
      if (!mencari) ...[
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 12, 18, 0),
          child: SegmenDaftar(),
        ),
        _Catatan(keteranganDaftar(daftar)),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              for (final u in UrutDaftar.values)
                ChipPil(
                  label: _namaUrut[u]!,
                  terpilih: u == _urut,
                  onTekan: () => setState(() => _urut = u),
                ),
            ],
          ),
        ),
        if (tampil.isNotEmpty)
          _Ringkas(
            awalan: jam != null
                ? 'Harga ${jamWib(jam)}'
                : acuan == null
                ? 'Penutupan -'
                : 'Penutupan ${tanggalSingkat(acuan)}',
            persen: [for (final k in tampil) persen[k]],
          ),
      ] else if (tampil.isNotEmpty)
        _Catatan('${tampil.length} saham cocok, dicari di semua daftar'),
      const SizedBox(height: 12),
    ];

    final Widget? keadaan;
    if (!kode.hasValue) {
      keadaan = kode.hasError && !kode.isLoading
          ? KartuKeadaan(
              'Daftar saham gagal dimuat.',
              onCoba: () => ref.invalidate(watchlistProvider),
            )
          : const KartuTunggu();
    } else if (tampil.isNotEmpty) {
      keadaan = null;
    } else if (mencari) {
      keadaan = _Kosong(
        judul: 'Tidak ada kode $cari',
        tombol: 'Hapus pencarian',
        onTekan: () => setState(_teks.clear),
      );
    } else if (daftar == LingkupDaftar.broker) {
      // MD6.
      keadaan = _Kosong(
        judul: 'Belum ada saham Broker',
        pesan:
            'Nyalakan data broker sebuah saham dari laptop, paling banyak 10.',
        tombol: 'Lihat Watchlist',
        onTekan: () => ref
            .read(pilihanDaftarProvider.notifier)
            .pilih(LingkupDaftar.watchlist),
      );
    } else {
      keadaan = const _Kosong(judul: 'Daftar ini masih kosong');
    }

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: WarnaSeluler.dasar,
        backgroundColor: WarnaSeluler.lavender,
        onRefresh: () =>
            segarkanSemua(ProviderScope.containerOf(context, listen: false)),
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.only(
            top: 4,
            bottom: media.padding.bottom + BentukSeluler.tepi,
          ),
          itemCount:
              kepala.length + (keadaan == null ? tampil.length : 1),
          itemBuilder: (_, i) {
            if (i < kepala.length) return kepala[i];
            if (keadaan != null) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: keadaan,
              );
            }
            final k = tampil[i - kepala.length];
            return DecoratedBox(
              key: ValueKey('daftar-$k'),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: WarnaSeluler.permukaan2),
                ),
              ),
              child: BarisSahamHari(
                k,
                tanda: _tanda(
                  k,
                  mencari ? null : daftar,
                  broker,
                  watchlist,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Catatan extends StatelessWidget {
  const _Catatan(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
    child: Text(teks, style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2)),
  );
}

/// "Harga 13.38: naik 0, turun 4, tetap 0, belum ada 1" (MU2: ikon tren).
class _Ringkas extends StatelessWidget {
  const _Ringkas({required this.awalan, required this.persen});

  final String awalan;
  final List<double?> persen;

  @override
  Widget build(BuildContext context) {
    var naik = 0, turun = 0, tetap = 0, tanpa = 0;
    for (final p in persen) {
      switch (ArahHarga.dari(p)) {
        case ArahHarga.naik:
          naik++;
        case ArahHarga.turun:
          turun++;
        case ArahHarga.netral:
          tetap++;
        case null:
          tanpa++;
      }
    }
    final gaya = HurufSeluler.isi(
      13,
      berat: FontWeight.w600,
      warna: WarnaSeluler.teks3,
    );
    Widget arah(ArahHarga a, int n) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PenandaArah(a, ukuran: 14),
        const SizedBox(width: 4),
        Text('$n', style: gaya),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
      child: MergeSemantics(
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('$awalan:', style: gaya),
            arah(ArahHarga.naik, naik),
            arah(ArahHarga.turun, turun),
            Text('tetap $tetap, belum ada $tanpa', style: gaya),
          ],
        ),
      ),
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong({required this.judul, this.pesan, this.tombol, this.onTekan});

  final String judul;
  final String? pesan;
  final String? tombol;
  final VoidCallback? onTekan;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Column(
      children: [
        Text(
          judul,
          textAlign: TextAlign.center,
          style: HurufSeluler.judul(21, berat: FontWeight.w700),
        ),
        if (pesan != null) ...[
          const SizedBox(height: 10),
          Text(
            pesan!,
            textAlign: TextAlign.center,
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
          ),
        ],
        if (tombol != null) ...[
          const SizedBox(height: 16),
          TombolPil(label: tombol!, onTekan: onTekan),
        ],
      ],
    ),
  );
}
