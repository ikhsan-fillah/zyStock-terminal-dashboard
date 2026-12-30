import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/buy_sell/siang.dart' show ubahSiang;
import '../../core/buy_sell/status_siang.dart' show teksUmurHarga;
import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/daftar_jenuh.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/pemindai/pemindai_siang.dart';
import '../../core/pemindai/saham_bergerak.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../core/teknikal/tren_pasar.dart';
import '../../ui/komponen/penanda_jenuh.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/rute.dart';
import '../utama/data_utama.dart';
import '../utama/ringkasan_harga.dart';
import '../utama/teknikal/data_teknikal.dart';
import 'data_ihsg_siang.dart';
import 'data_pemindai.dart';
import 'panel_pemindai.dart' show teksPersenArah, warnaArah;

/// DD50. Strip atas halaman IHSG, setinggi 56 px: IHSG, nilai dan perubahan,
/// Tren IHSG, batang naik/tetap/turun, lalu empat tombol saringan Pemindai.
///
/// Lebar tiap sel sebanding lebarnya di kanvas 05; isinya mengecil bila
/// sempit, jadi tidak pernah meluber.
class StripIhsg extends ConsumerWidget {
  /// Membuat strip.
  const StripIhsg({super.key});

  /// Tinggi strip termasuk garis bawahnya.
  static const double tinggi = 56;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(barisPemindaiProvider).value;
    final gabung = ref.watch(pemindaiSiangProvider).value;
    final ada = daftar != null && daftar.isNotEmpty;
    final ringkas = ringkasJenuh(daftar ?? const []);
    final filter = ref.watch(filterPemindaiProvider);

    // DD51. Angkanya dihitung dengan saringan yang sama dengan chip Pemindai.
    int? jumlah(FilterPemindai f) =>
        ada ? daftar.where(f.lolos).length : null;
    final adaSinyal = ada && daftar.any((b) => b.sinyal?.terhitung ?? false);

    void saring(FilterPemindai f) {
      ref.read(filterPemindaiProvider.notifier).pilih(f);
      ref.read(cariKodeProvider.notifier).isi('');
      ref.read(mintaPemindaiProvider.notifier).minta();
    }

    return Container(
      height: tinggi,
      decoration: const BoxDecoration(
        color: ZyColors.panel,
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Sel(
            lebar: 858,
            garis: ZyColors.line,
            dalam: 16,
            child: Text(
              'IHSG',
              style: TextStyle(
                fontFamily: ZyText.mono,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: ZyColors.text,
                height: 1.3,
              ),
            ),
          ),
          const _Sel(
            key: Key('dd-strip-nilai'),
            lebar: 3290,
            garis: ZyColors.line,
            dalam: 14,
            child: _Nilai(),
          ),
          const _Sel(lebar: 1590, child: _Tren()),
          _Sel(
            lebar: 2630,
            // LS3. Naik, tetap, turun dari Ubah siang.
            child: _Arah(
              daftar: ada ? gabung?.baris ?? daftar : null,
              siang: gabung?.siang ?? false,
            ),
          ),
          _Tombol(
            kunci: const Key('dd-strip-naik'),
            lebar: 1287,
            judul: 'Sinyal naik',
            aktif: filter == FilterPemindai.sinyalNaik,
            jumlah: adaSinyal ? jumlah(FilterPemindai.sinyalNaik) : null,
            simbol: '↗ ',
            latar: ZyColors.tagSegarBg,
            warna: ZyColors.up,
            onTap: () => saring(FilterPemindai.sinyalNaik),
          ),
          _Tombol(
            kunci: const Key('dd-strip-turun'),
            lebar: 1287,
            judul: 'Sinyal turun',
            aktif: filter == FilterPemindai.sinyalTurun,
            jumlah: adaSinyal ? jumlah(FilterPemindai.sinyalTurun) : null,
            simbol: '↘ ',
            latar: ZyColors.tagNegBg,
            warna: ZyColors.tagNegFg,
            onTap: () => saring(FilterPemindai.sinyalTurun),
          ),
          _Jenuh(
            ringkas: ringkas,
            aktif: filter == FilterPemindai.jenuh,
            onTap: () => saring(FilterPemindai.jenuh),
          ),
          _Tombol(
            kunci: const Key('dd-strip-perhatian'),
            lebar: 1287,
            judul: 'Perhatian',
            aktif: filter == FilterPemindai.perhatian,
            jumlah: jumlah(FilterPemindai.perhatian),
            simbol: '',
            latar: ZyColors.tagInfoBg,
            warna: ZyColors.text,
            onTap: () => saring(FilterPemindai.perhatian),
          ),
          const _Bergerak(),
        ],
      ),
    );
  }
}

/// Satu sel strip: lebar sebanding [lebar] (sepuluh kali lebar kanvas) dan
/// garis kanan 1 px.
class _Sel extends StatelessWidget {
  const _Sel({
    required this.lebar,
    required this.child,
    this.garis = ZyColors.rowLine,
    this.dalam = 12,
    super.key,
  });

  final int lebar;
  final Color garis;
  final double dalam;
  final Widget child;

  @override
  Widget build(BuildContext context) => Expanded(
    flex: lebar,
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: dalam),
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: garis)),
      ),
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: child,
      ),
    ),
  );
}

/// Nilai IHSG dan perubahan hariannya. Tanpa data: "-". Tag status tampil
/// bila datanya bukan segar (DD101).
class _Nilai extends ConsumerWidget {
  const _Nilai();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bar = ref.watch(barUtamaProvider(kodeIhsgYahoo));
    final r = bar.value == null
        ? null
        : RingkasanHarga.dariBar(kodeIhsgYahoo, bar.value!);
    // LS2. Harga siang IHSG bila ada, selain itu penutupan.
    final siang = ref.watch(siangProvider);
    final refDate = ref.watch(tanggalAcuanProvider);
    final h = siang.harga[kodeIhsgYahoo];
    final pakai =
        h != null &&
        !h.janggal &&
        kunciHari(h.tanggal) == kunciHari(siang.hariIni) &&
        pakaiHargaSiang(
          refDate: refDate,
          hariIni: siang.hariIni,
          status: siang.status,
        );
    final ubah = pakai ? ubahSiang(h) : r?.perubahanTampil;
    final jam = pakai
        ? '${jamWib(h.waktuHarga)} WIB, '
              '${teksUmurHarga(h.waktuHarga, siang.sekarang)}'
        : refDate == null
        ? null
        : 'Penutupan ${tanggalSingkat(refDate)}';
    final status = bar.hasError
        ? null
        : ref.watch(kesegaranProvider(kodeIhsgYahoo)).value?.statusPanel;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              formatHargaKode(kodeIhsgYahoo, pakai ? h.harga : r?.tutup),
              style: const TextStyle(
                fontFamily: ZyText.mono,
                fontSize: 22,
                fontWeight: FontWeight.w500,
                color: ZyColors.text,
                height: 1.3,
              ),
            ),
            if (jam != null) Text(jam, style: ZyText.keterangan),
          ],
        ),
        const SizedBox(width: 12),
        Text(
          teksPersenArah(ubah),
          style: ZyText.ubahBar.copyWith(color: warnaArah(ubah)),
        ),
        if (bar.hasError) ...const [
          SizedBox(width: 10),
          ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ] else if (status != null && status != FreshnessStatus.segar) ...[
          const SizedBox(width: 10),
          ZyStatusTag(status),
        ],
      ],
    );
  }
}

/// Label kecil di atas isi sel.
class _Label extends StatelessWidget {
  const _Label({required this.judul, required this.isi});

  final String judul;
  final Widget isi;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(judul, style: ZyText.keterangan),
      const SizedBox(height: 3),
      isi,
    ],
  );
}

/// Tag 16 px di strip.
class _Tag extends StatelessWidget {
  const _Tag(this.teks, {required this.latar, required this.warna});

  final String teks;
  final Color latar;
  final Color warna;

  @override
  Widget build(BuildContext context) => Container(
    height: 16,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: latar,
      borderRadius: BorderRadius.circular(2),
    ),
    alignment: Alignment.center,
    child: Text(teks, style: ZyText.tag.copyWith(color: warna)),
  );
}

class _Tren extends ConsumerWidget {
  const _Tren();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(teknikalProvider(kodeIhsgYahoo)).value?.ringkasan;
    final tren = trenIhsg(tutup: r?.tutup, ma20: r?.ma20, ma50: r?.ma50);
    final (latar, warna) = switch (tren) {
      TrenIhsg.naik => (ZyColors.tagSegarBg, ZyColors.up),
      TrenIhsg.turun => (ZyColors.tagNegBg, ZyColors.tagNegFg),
      _ => (ZyColors.tagInfoBg, ZyColors.textBright),
    };
    return _Label(
      judul: 'Tren IHSG',
      isi: tren == null
          ? const Text(teksKosong, style: ZyText.isiTabelAngka)
          : _Tag('${tren.simbol} ${tren.label}', latar: latar, warna: warna),
    );
  }
}

/// Jumlah naik, tetap, turun dengan batang proporsinya. Angkanya selalu
/// ditulis, jadi batang bukan satu-satunya penanda (aturan f).
class _Arah extends StatelessWidget {
  const _Arah({required this.daftar, required this.siang});

  final List<BarisPemindai>? daftar;

  /// Siang hari, yang belum transaksi disebut di Kondisi pasar, bukan "dari N".
  final bool siang;

  static Widget _teks(String t, Color warna) =>
      Text(t, style: ZyText.isiTabelAngka.copyWith(color: warna));

  @override
  Widget build(BuildContext context) {
    final d = daftar;
    final arah = d == null
        ? null
        : hitungArahSaham([for (final b in d) b.ubahPct]);
    if (arah == null) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(teksKosong, style: ZyText.isiTabelAngka),
          SizedBox(width: 8),
          ZyTag(
            ZyTagVarian.info,
            label: 'DAFTAR SAHAM MENUNGGU DATA HARIAN (K3)',
          ),
        ],
      );
    }
    final sebagian = !siang && arah.terisi < arah.total;
    Widget batang(int n, Color warna) => n == 0
        ? const SizedBox.shrink()
        : Expanded(
            flex: n,
            child: Container(
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              color: warna,
            ),
          );
    return SizedBox(
      width: 240,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _teks('▲ ${formatInt(arah.naik)} naik', ZyColors.up),
              _teks('${formatInt(arah.tetap)} tetap', ZyColors.textBright),
              _teks('▼ ${formatInt(arah.turun)} turun', ZyColors.tagNegFg),
              if (sebagian)
                Text('dari ${arah.terisi}', style: ZyText.catatan),
            ],
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: Row(
              children: [
                batang(arah.naik, ZyColors.up),
                batang(arah.tetap, ZyColors.batangTetap),
                batang(arah.turun, ZyColors.down),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// LS4. "Watchlist bergerak 3%": jumlah yang sekarang melewati batas. Klik
/// membuka Saham bergerak.
class _Bergerak extends ConsumerWidget {
  const _Bergerak();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siang = ref.watch(siangProvider);
    final pilihan = [
      for (final b
          in ref.watch(barisPemindaiProvider).value ?? const <BarisPemindai>[])
        if (b.adaWatchlist) b.kode,
    ];
    final ada =
        siang.status != FreshnessStatus.kosong &&
        siang.status != FreshnessStatus.dimatikan;
    final hasil = sahamBergerak(
      kode: pilihan,
      harga: siang.harga,
      hariIni: siang.hariIni,
      batas: batasGerakBawaan,
    );
    final naik = ada ? formatInt(hasil.naik.sekarang.length) : teksKosong;
    final turun = ada ? formatInt(hasil.turun.sekarang.length) : teksKosong;
    return _Bingkai(
      kunci: const Key('dd-strip-bergerak'),
      lebar: 1900,
      aktif: false,
      label:
          'Watchlist bergerak $batasGerakBawaan persen: $naik naik, '
          '$turun turun. Buka Saham bergerak',
      onTap: () => context.go(rutBergerak),
      child: _Label(
        judul: 'Watchlist bergerak $batasGerakBawaan%',
        isi: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '▲ $naik',
              style: ZyText.isiTabelAngka.copyWith(color: ZyColors.up),
            ),
            const SizedBox(width: 9),
            Text(
              '▼ $turun',
              style: ZyText.isiTabelAngka.copyWith(color: ZyColors.tagNegFg),
            ),
            const SizedBox(width: 14),
            Text(
              'Lihat',
              style: ZyText.keterangan.copyWith(color: ZyColors.accent),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bingkai tombol saringan di strip; menyala saat saringannya aktif.
class _Bingkai extends StatelessWidget {
  const _Bingkai({
    required this.kunci,
    required this.lebar,
    required this.aktif,
    required this.label,
    required this.onTap,
    required this.child,
  });

  final Key kunci;
  final int lebar;
  final bool aktif;
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Expanded(
    flex: lebar,
    child: ZyFocusable(
      key: kunci,
      radius: 0,
      selected: aktif,
      semanticLabel: label,
      onTap: onTap,
      builder: (context, hover, fokus) => Container(
        height: StripIhsg.tinggi - 1,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: aktif || hover ? ZyColors.rowSel : null,
          border: const Border(
            right: BorderSide(color: ZyColors.rowLine),
          ),
        ),
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: child,
        ),
      ),
    ),
  );
}

class _Tombol extends StatelessWidget {
  const _Tombol({
    required this.kunci,
    required this.lebar,
    required this.judul,
    required this.aktif,
    required this.jumlah,
    required this.simbol,
    required this.latar,
    required this.warna,
    required this.onTap,
  });

  final Key kunci;
  final int lebar;
  final String judul;
  final bool aktif;

  /// Null = datanya belum ada, ditulis "-".
  final int? jumlah;
  final String simbol;
  final Color latar;
  final Color warna;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = jumlah;
    return _Bingkai(
      kunci: kunci,
      lebar: lebar,
      aktif: aktif,
      label:
          '$judul: ${n == null ? teksKosong : '${formatInt(n)} saham'}. '
          'Saring Pemindai saham',
      onTap: onTap,
      child: _Label(
        judul: judul,
        isi: n == null
            ? const Text(teksKosong, style: ZyText.isiTabelAngka)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Tag('$simbol${formatInt(n)}', latar: latar, warna: warna),
                  const SizedBox(width: 7),
                  const Text('saham', style: ZyText.keterangan),
                ],
              ),
      ),
    );
  }
}

/// JB19. "Jenuh bawah": jumlah pantau dan berbalik selalu berkata; batal ikut
/// ditulis bila ada, supaya jumlahnya sama dengan chip Pemindai (DD51).
class _Jenuh extends StatelessWidget {
  const _Jenuh({
    required this.ringkas,
    required this.aktif,
    required this.onTap,
  });

  final RingkasJenuh ringkas;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final butir = [
      (KondisiJenuh.pantau, ringkas.pantau),
      (KondisiJenuh.berbalik, ringkas.berbalik),
      if (ringkas.batal > 0) (KondisiJenuh.batal, ringkas.batal),
    ];
    String teks(KondisiJenuh k, int n) =>
        '${k.simbol} ${formatInt(n)} ${k.kata.toLowerCase()}';
    final ucap = ringkas.ada
        ? [for (final (k, n) in butir) '$n ${k.kata.toLowerCase()}'].join(', ')
        : teksKosong;
    return _Bingkai(
      kunci: const ValueKey('strip-jenuh'),
      lebar: 2171,
      aktif: aktif,
      label: 'Jenuh bawah: $ucap. Buka daftarnya di Pemindai saham',
      onTap: onTap,
      child: _Label(
        judul: 'Jenuh bawah',
        isi: !ringkas.ada
            ? const Text(teksKosong, style: ZyText.isiTabelAngka)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Tag(
                    teks(butir.first.$1, butir.first.$2),
                    latar: ZyColors.tagSebagianBg,
                    warna: ZyColors.warn,
                  ),
                  for (final (k, n) in butir.skip(1)) ...[
                    const SizedBox(width: 7),
                    Text(teks(k, n), style: ZyText.keterangan),
                  ],
                ],
              ),
      ),
    );
  }
}
