/// H5: chip "Jenuh bawah" di Saring saham (HJ8 sampai HJ12): lima baris di tab
/// IHSG dan daftar penuh dengan tiga blok jumlah, urutan, dan lintasan jarak.
/// Angkanya dari server; app hanya menyaring dan mengurutkan.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/orbit/orbit_model.dart';
import '../../core/pemindai/daftar_jenuh.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/pemindai/teks_jenuh.dart';
import '../../core/seluler/istilah.dart';
import '../../core/seluler/jenuh_hp.dart';
import '../../core/seluler/saring.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../../ui/tema_seluler/tahan_intip.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/penanda_jenuh_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../ihsg/data_pemindai.dart'
    show barisPemindaiProvider, kondisiJenuhProvider;
import '../utama/data_utama.dart' show barUtamaProvider;
import 'data_jenuh_hp.dart';
import 'data_saring.dart';
import 'komponen_ihsg.dart';
import 'lembar_intip.dart';
import 'lembar_istilah.dart';
import 'panel_saring_ihsg.dart';
import 'rute_seluler.dart';
import 'mekar_seluler.dart';

TextStyle get _catatan =>
    HurufSeluler.isi(13, warna: WarnaSeluler.teks3, tinggi: 1.4);

/// Bagian "Saring saham" di tab IHSG saat chip jenuh bawah aktif.
class BagianJenuhIhsg extends ConsumerWidget {
  /// Membuat bagian. [orbit] hanya untuk angka chip lain.
  const BagianJenuhIhsg({required this.orbit, super.key});

  /// Snapshot Orbit, atau null.
  final OrbitSnapshot? orbit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(keadaanJenuhHpProvider);
    final r = k.ringkas;
    final d = orbit;
    void semua() => context.go(rutSaringSeluler);
    final daftar = urutJenuh(k.semua);
    return BagianIhsg(
      judul: 'Saring saham',
      keterangan: r == null || k.tanggal == null
          ? null
          : '${r.dihitung} saham, ${tanggalSingkat(k.tanggal!)}',
      status: k.memuat || k.status == FreshnessStatus.segar ? null : k.status,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BarisChipSaring(
            jumlah: d == null || d.terisiPada(0).isEmpty
                ? null
                : hitungSaring(d),
            pilihan: ref.watch(pilihanSaringProvider),
            onPilih: (p) {
              ref.read(saringJenuhProvider.notifier).atur(false);
              ref.read(pilihanSaringProvider.notifier).pilih(p);
            },
            jenuhAktif: true,
            jumlahJenuh: r?.jumlah,
            onJenuh: () {},
          ),
          const SizedBox(height: BentukSeluler.antarKartu),
          Material(
            color: WarnaSeluler.permukaan,
            borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_keadaan(ref, k) case final w?)
                  Padding(padding: const EdgeInsets.all(20), child: w)
                else if (daftar.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      '0 saham dalam kondisi jenuh bawah.',
                      style: HurufSeluler.isi(15),
                    ),
                  )
                else
                  for (final (i, b)
                      in daftar.take(batasSaringIhsg).indexed) ...[
                    if (i > 0)
                      const Divider(height: 1, color: WarnaSeluler.garis),
                    _BarisRingkas(b),
                  ],
                const Divider(height: 1, color: WarnaSeluler.garis),
                _Kaki(
                  daftar.isEmpty
                      ? 'Buka saring saham'
                      : 'Lihat semua ${daftar.length} saham',
                  semua,
                ),
              ],
            ),
          ),
          const SizedBox(height: BentukSeluler.antarKartu),
          // HJ8 dan HJ14.
          Text(kalimatKondisiJenuh, style: _catatan),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => tampilkanIstilah(context, Istilah.jenuhBawah),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, BentukSeluler.sentuhMinimum),
              ),
              child: const Text('Apa artinya?'),
            ),
          ),
        ],
      ),
    );
  }
}

/// HJ12. Isi pengganti daftar untuk status tanpa angka; null bila daftar boleh
/// tampil.
Widget? _keadaan(WidgetRef ref, KeadaanJenuhHp k) {
  if (k.memuat) return const KartuTunggu();
  Widget pesan(String judul, String teks, {VoidCallback? onCoba}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(judul, style: HurufSeluler.judul(20, berat: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(
        teks,
        style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2, tinggi: 1.45),
      ),
      if (onCoba != null)
        TextButton(onPressed: onCoba, child: const Text('Coba lagi')),
    ],
  );
  if (k.gagalDaftar) {
    return pesan(
      'Gagal dimuat',
      'Daftar saham gagal dimuat.',
      onCoba: () => ref.invalidate(barisPemindaiProvider),
    );
  }
  if (k.gagalKondisi) {
    return pesan(
      'Gagal dibaca',
      'Kondisi jenuh bawah gagal dibaca.',
      onCoba: () => ref.invalidate(kondisiJenuhProvider),
    );
  }
  return switch (k.status) {
    FreshnessStatus.dimatikan => pesan(
      'Dimatikan',
      'Jenuh bawah sedang dimatikan, jadi tidak dihitung.',
    ),
    FreshnessStatus.kosong => pesan(
      'Belum ada data',
      'Kondisi hari ini belum dihitung di server. Tarik ke bawah untuk '
          'memuat ulang.',
    ),
    _ => null,
  };
}

/// Daftar penuh (HJ10) untuk layar Saring saham.
class IsiDaftarJenuh extends ConsumerWidget {
  /// Membuat isi.
  const IsiDaftarJenuh({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(keadaanJenuhHpProvider);
    final kalimat = Text(kalimatKondisiJenuh, style: _catatan);
    if (_keadaan(ref, k) case final w?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KartuSeluler(child: w),
          const SizedBox(height: 14),
          kalimat,
        ],
      );
    }
    final r = k.ringkas!;
    final filter = ref.watch(saringKondisiProvider);
    final urutan = ref.watch(urutanJenuhHpProvider);
    final daftar = [
      for (final b in urutJenuh(k.semua, urutan: urutan.urutan))
        if (filter == null || b.jenuh!.kondisi == filter) b,
    ];
    // JB13: IHSG hanya peringatan.
    final ihsg = barisIhsgJenuh(
      ref.watch(barUtamaProvider(kodeIhsgYahoo)).value,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BlokJumlah(
          jumlah: {
            KondisiJenuh.berbalik: r.berbalik,
            KondisiJenuh.pantau: r.pantau,
            KondisiJenuh.batal: r.batal,
          },
          filter: filter,
          onKetuk: ref.read(saringKondisiProvider.notifier).ketuk,
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: WarnaSeluler.permukaan2,
            borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final b in ihsg)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    b.teks,
                    style: HurufSeluler.isi(
                      13,
                      berat: FontWeight.w700,
                      warna: b.lemah ? WarnaSeluler.kunyit : WarnaSeluler.teks2,
                      tinggi: 1.4,
                    ),
                  ),
                ),
              kalimat,
            ],
          ),
        ),
        if (k.status == FreshnessStatus.sebagian) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: WarnaSeluler.permukaan2,
              borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
            ),
            child: Text(
              '${formatInt(r.belum)} saham belum masuk, jadi belum dihitung.',
              style: HurufSeluler.isi(
                13,
                berat: FontWeight.w700,
                warna: WarnaSeluler.kunyit,
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  filter?.kata ?? 'Semua kondisi',
                  style: HurufSeluler.judul(24, berat: FontWeight.w700),
                ),
              ),
            ),
            const TombolInfoIstilah(Istilah.jenuhBawah, ikon: JenisIkon.tanya),
          ],
        ),
        const SizedBox(height: 8),
        if (teksBesar(context))
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final u in UrutanJenuhHp.values)
                ChipPil(
                  label: u.label,
                  semantik: u.label,
                  terpilih: u == urutan,
                  onTekan: () =>
                      ref.read(urutanJenuhHpProvider.notifier).pilih(u),
                ),
            ],
          )
        else
          SegmenSeluler<UrutanJenuhHp>(
            pilihan: UrutanJenuhHp.values,
            nilai: urutan,
            label: (u) => u.label,
            onPilih: ref.read(urutanJenuhHpProvider.notifier).pilih,
          ),
        const SizedBox(height: 12),
        Material(
          color: WarnaSeluler.permukaan,
          borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (daftar.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    filter == null
                        ? '0 saham dalam kondisi jenuh bawah.'
                        : '0 saham ${filter.kata.toLowerCase()} hari ini.',
                    style: HurufSeluler.isi(15),
                  ),
                )
              else
                for (final (i, b) in daftar.indexed) ...[
                  if (i > 0)
                    const Divider(height: 1, color: WarnaSeluler.garis),
                  _BarisPenuh(b),
                ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Titik putih menunjukkan jarak harga dari support. Tiga kotak kecil: '
          'momentum, harga, volume.',
          style: _catatan,
        ),
        const SizedBox(height: 10),
        Text(
          'Harga dan kondisi per '
          '${k.tanggal == null ? teksKosong : tanggalSingkat(k.tanggal!)}. '
          'Semua ambang masih usulan.',
          textAlign: TextAlign.center,
          style: _catatan,
        ),
      ],
    );
  }
}

/// HJ10: tiga blok jumlah; lebarnya mengikuti jumlah.
class _BlokJumlah extends StatelessWidget {
  const _BlokJumlah({
    required this.jumlah,
    required this.filter,
    required this.onKetuk,
  });

  final Map<KondisiJenuh, int> jumlah;
  final KondisiJenuh? filter;
  final ValueChanged<KondisiJenuh> onKetuk;

  @override
  Widget build(BuildContext context) {
    Widget blok(KondisiJenuh k, double? lebar) {
      final n = jumlah[k]!;
      final dipilih = filter == k;
      // Penuh bila sedang disaring atau (tanpa saringan) ada isinya.
      final penuh = n > 0 && (filter == null || dipilih);
      final tinta = penuh ? k.teksDiBlok : k.warnaHp;
      return Semantics(
        container: true,
        button: true,
        selected: dipilih,
        label: '${k.kata}, ${formatInt(n)} saham',
        excludeSemantics: true,
        onTap: () => onKetuk(k),
        child: SizedBox(
          width: lebar,
          child: Material(
            color: penuh
                ? k.warnaHp
                : dipilih
                ? k.latarHp
                : Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
              side: BorderSide(color: k.warnaHp, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onKetuk(k),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IkonJenuh(k, ukuran: 28, warna: tinta),
                    const SizedBox(height: 14),
                    Text(
                      formatInt(n),
                      style: HurufSeluler.judul(48, warna: tinta),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        k.kata,
                        style: HurufSeluler.isi(
                          14,
                          berat: FontWeight.w800,
                          warna: tinta,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    const urut = [
      KondisiJenuh.berbalik,
      KondisiJenuh.pantau,
      KondisiJenuh.batal,
    ];
    // HU2: pada teks besar disusun tegak.
    if (teksBesar(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, k) in urut.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            blok(k, null),
          ],
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, batas) {
        const jarak = 6.0;
        final lebar = lebarBlok(
          [for (final k in urut) jumlah[k]!],
          batas.maxWidth - jarak * 2,
          88,
        );
        return Row(
          children: [
            for (final (i, k) in urut.indexed) ...[
              if (i > 0) const SizedBox(width: jarak),
              blok(k, lebar[i]),
            ],
          ],
        );
      },
    );
  }
}

/// Umur baris dari angka server.
String _umur(WidgetRef ref, BarisPemindai b) {
  final j = b.jenuh!;
  final tanggal = j.tanggal;
  if (tanggal == null) return teksKosong;
  return teksUmurServer(
    j.kondisi!,
    umur: j.umurBar,
    mulai: j.mulai,
    tanggal: tanggal,
    hariBursa: hariBursaSeharusnya(ref.watch(waktuSekarangProvider)),
    sebutMulai: true,
  );
}

/// Baris yang membuka Detail; tekan lama mengintip.
class _Ketuk extends ConsumerWidget {
  const _Ketuk({required this.kode, required this.child});

  final String kode;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SumberMekar(
    kode: kode,
    child: MergeSemantics(
      child: Semantics(
        button: true,
        onLongPress: () => tampilkanIntip(context, kode),
        child: TahanIntip(
          onTahan: (t) => tampilkanIntip(context, kode, titik: t),
          child: InkWell(
            key: ValueKey('jenuh-baris-$kode'),
            onTap: () => bukaDetail(context, ref, kode),
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// Baris ringkas di tab IHSG.
class _BarisRingkas extends ConsumerWidget {
  const _BarisRingkas(this.baris);

  final BarisPemindai baris;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = baris.jenuh!.kondisi!;
    final jarak = jarakSupport(baris);
    return _Ketuk(
      kode: baris.kode,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(baris.kode, style: HurufSeluler.judul(20)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: ShapeDecoration(
                        color: k.latarHp,
                        shape: const StadiumBorder(),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IkonJenuh(k, ukuran: 16),
                          const SizedBox(width: 6),
                          Text(
                            k.kata,
                            style: HurufSeluler.isi(
                              13,
                              berat: FontWeight.w800,
                              warna: k.warnaHp,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Text(
                  formatHargaKode(baris.kode, baris.tutup),
                  style: HurufSeluler.judul(20, berat: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  '${_umur(ref, baris)}, '
                  '${jarak == null ? teksKosong : formatPersen(jarak, 1)} '
                  'dari support',
                  style: _catatan,
                ),
                TeksPerubahan(persen: baris.ubahPct, ukuran: 13),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris daftar penuh: kepala, lintasan jarak, support, syarat, catatan JB8.
class _BarisPenuh extends ConsumerWidget {
  const _BarisPenuh(this.baris);

  final BarisPemindai baris;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final j = baris.jenuh!;
    final k = j.kondisi!;
    final syarat = syaratTampilJenuh(baris);
    final catatan = catatanBarisJenuh(baris);
    final jarak = jarakSupport(baris);
    return _Ketuk(
      kode: baris.kode,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IkonJenuh(k, ukuran: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(baris.kode, style: HurufSeluler.judul(22)),
                          Wrap(
                            spacing: 4,
                            children: [
                              Text(
                                k.kata,
                                style: HurufSeluler.isi(
                                  13,
                                  berat: FontWeight.w800,
                                  warna: k.warnaHp,
                                ),
                              ),
                              Text(
                                _umur(ref, baris),
                                style: HurufSeluler.isi(
                                  13,
                                  warna: WarnaSeluler.teks2,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formatHargaKode(baris.kode, baris.tutup),
                            style: HurufSeluler.judul(22),
                          ),
                          TeksPerubahan(persen: baris.ubahPct, ukuran: 13),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _Lintasan(jarak: jarak, warna: k.warnaHp),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  'Support ${formatHargaKode(baris.kode, j.support)}',
                  style: _catatan,
                ),
                // Batal tidak punya syarat berbalik.
                if (k != KondisiJenuh.batal)
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(teksKurangBerbalik(syarat), style: _catatan),
                      if (syarat != null) _Kotak(syarat, k.warnaHp),
                    ],
                  ),
              ],
            ),
            if (catatan != null) Text(catatan, style: _catatan),
          ],
        ),
      ),
    );
  }
}

/// Tiga kotak momentum, harga, volume; artinya sudah ditulis di sampingnya.
class _Kotak extends StatelessWidget {
  const _Kotak(this.syarat, this.warna);

  final SyaratBerbalik syarat;
  final Color warna;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final ya in [syarat.momentum, syarat.harga, syarat.volume])
          Container(
            width: 14,
            height: 8,
            margin: const EdgeInsets.only(left: 4),
            decoration: ShapeDecoration(
              color: ya ? warna : WarnaSeluler.permukaan3,
              shape: const StadiumBorder(),
            ),
          ),
      ],
    ),
  );
}

/// Jarak dari titik harga ke angkanya.
const double _jarakAngka = 14;

/// HJ11: lintasan jarak harga dari garis support.
class _Lintasan extends StatelessWidget {
  const _Lintasan({required this.jarak, required this.warna});

  final double? jarak;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    final j = jarak;
    final gaya = HurufSeluler.isi(13, berat: FontWeight.w800);
    if (j == null) return Text(teksKosong, style: gaya);
    final skala = MediaQuery.textScalerOf(context);
    final tinggi = math.max(28.0, skala.scale(20));
    final angka = formatPersen(j, 1);
    // Lebar angka diukur supaya titik yang dipotong tetap menyisakan ruangnya.
    final ukur = TextPainter(
      text: TextSpan(text: angka, style: gaya),
      textDirection: TextDirection.ltr,
      textScaler: skala,
    )..layout();
    final ruangAngka = _jarakAngka + ukur.width + 2;
    ukur.dispose();
    return LayoutBuilder(
      builder: (context, batas) {
        final x = lintasanJarak(j, batas.maxWidth, ruangAngka: ruangAngka);
        return SizedBox(
          height: tinggi,
          child: Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _PainterLintasan(x.support, x.titik, warna),
                  ),
                ),
              ),
              Positioned(
                left: math.max(x.support, x.titik) + _jarakAngka,
                top: 0,
                bottom: 0,
                child: Center(child: Text(angka, style: gaya)),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PainterLintasan extends CustomPainter {
  const _PainterLintasan(this.support, this.titik, this.warna);

  final double support;
  final double titik;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    canvas
      ..drawRRect(
        RRect.fromLTRBR(
          support - 2.5,
          y - 14,
          support + 2.5,
          y + 14,
          const Radius.circular(2.5),
        ),
        Paint()..color = warna,
      )
      ..drawLine(
        Offset(support, y),
        Offset(titik, y),
        Paint()
          ..color = warna
          ..strokeWidth = 4,
      )
      ..drawCircle(Offset(titik, y), 8, Paint()..color = WarnaSeluler.teks);
  }

  @override
  bool shouldRepaint(_PainterLintasan lama) =>
      lama.support != support || lama.titik != titik || lama.warna != warna;
}

class _Kaki extends StatelessWidget {
  const _Kaki(this.teks, this.onTekan);

  final String teks;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: teks,
    excludeSemantics: true,
    onTap: onTekan,
    child: InkWell(
      onTap: onTekan,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  teks,
                  textAlign: TextAlign.center,
                  style: HurufSeluler.isi(
                    15,
                    berat: FontWeight.w800,
                    warna: WarnaSeluler.lavender,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const IkonSeluler(
                JenisIkon.menuju,
                ukuran: 18,
                warna: WarnaSeluler.lavender,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
