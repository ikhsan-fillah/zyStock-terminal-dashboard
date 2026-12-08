/// Kategori broker per saham B pada layar Saring saham (artboard 18): segmen
/// BIG/RITEL, ringkasan, dan empat kelompok dengan kolom 7D, 1M, 3M.
library;

import 'package:flutter/material.dart';

import '../../core/broker/kategori_broker.dart';
import '../../core/seluler/saring.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_saring.dart';
import 'komponen_ihsg.dart';

/// Penjelasan huruf kategori.
const String catatanKategori =
    'A = net beli kelompok, D = net jual, berapa pun besarnya. "-" berarti '
    'belum ada hari terisi di rentang itu atau hari 7D dan 1M belum lengkap. '
    'Konsisten bila 7D dan 1M sama, sama dengan kategori di tab Orbit desktop. '
    'Filter sektor aktif setelah data sektor ada.';

/// Status kategori: kosong bila tidak ada satu pun saham B yang terkelompok,
/// sebagian bila ada yang belum, basi bila datanya tertinggal.
FreshnessStatus statusKategori(
  List<SahamB> saham,
  SisiBroker sisi, {
  bool basi = false,
}) {
  var terisi = 0;
  var kosong = 0;
  for (final s in saham) {
    if (_kelompok(s, sisi) == KelompokSaring.belumAda) {
      kosong++;
    } else {
      terisi++;
    }
  }
  if (terisi == 0) {
    // Ada data tetapi harinya belum lengkap: sebagian, bukan kosong.
    return saham.any((s) => s.kategori != null)
        ? FreshnessStatus.sebagian
        : FreshnessStatus.kosong;
  }
  if (basi) return FreshnessStatus.basi;
  return kosong > 0 ? FreshnessStatus.sebagian : FreshnessStatus.segar;
}

KelompokSaring _kelompok(SahamB s, SisiBroker sisi) {
  final k = s.kategori;
  return k == null
      ? KelompokSaring.belumAda
      : kelompokSaring(sisi.dari(k), cukup: k.cukup);
}

/// Segmen BIG/RITEL, ringkasan, dan empat kelompok.
class IsiKategori extends StatelessWidget {
  /// Membuat isi.
  const IsiKategori(
    this.saham, {
    required this.sisi,
    required this.utama,
    required this.onSisi,
    required this.onBuka,
    this.basi = false,
    super.key,
  });

  /// Saham ber-B.
  final List<SahamB> saham;

  /// Sisi aktif.
  final SisiBroker sisi;

  /// Chip aktif; kelompok Distribusi didahulukan bila "Dist" (PUTUSAN 8 Des 2026).
  final PilihanSaring utama;

  /// Data broker tertinggal.
  final bool basi;

  /// Memilih sisi.
  final ValueChanged<SisiBroker> onSisi;

  /// Membuka satu saham.
  final ValueChanged<String> onBuka;

  @override
  Widget build(BuildContext context) {
    if (saham.isEmpty) {
      return const KartuKeadaan(
        'Penanda B diatur di app laptop.',
        judul: 'Belum ada saham B',
      );
    }
    final status = statusKategori(saham, sisi, basi: basi);
    final per = {
      for (final k in KelompokSaring.values)
        k: [
          for (final s in saham)
            if (_kelompok(s, sisi) == k) s,
        ],
    };
    final urutan = [
      if (utama == PilihanSaring.dist) ...[
        KelompokSaring.distribusi,
        KelompokSaring.akumulasi,
      ] else ...[
        KelompokSaring.akumulasi,
        KelompokSaring.distribusi,
      ],
      KelompokSaring.campur,
      KelompokSaring.belumAda,
    ];
    // Tanpa satu pun saham terkelompok, hitungannya belum bisa dibaca: "-".
    final adaHitungan = per[KelompokSaring.belumAda]!.length < saham.length;
    String angka(KelompokSaring k) => adaHitungan ? '${per[k]!.length}' : '-';
    final ubin = [
      _Ubin(
        angka(KelompokSaring.akumulasi),
        'Akum konsisten',
        WarnaSeluler.naik,
        ikon: JenisIkon.trenNaik,
      ),
      _Ubin(
        angka(KelompokSaring.distribusi),
        'Dist konsisten',
        WarnaSeluler.turun,
        ikon: JenisIkon.trenTurun,
      ),
      _Ubin(angka(KelompokSaring.campur), 'Campur', WarnaSeluler.teks),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Segmen(sisi, onSisi),
        const SizedBox(height: 20),
        if (status != FreshnessStatus.segar) ...[
          Align(alignment: Alignment.centerLeft, child: TagStatus(status)),
          const SizedBox(height: BentukSeluler.antarKartu),
        ],
        if (teksBesar(context))
          for (final u in ubin) ...[u, const SizedBox(height: 10)]
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < ubin.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: ubin[i]),
                ],
              ],
            ),
          ),
        for (final k in urutan)
          if (per[k]!.isNotEmpty) ...[
            const SizedBox(height: BentukSeluler.antarBagian),
            _Kelompok(k, per[k]!, sisi: sisi, onBuka: onBuka),
          ],
        const SizedBox(height: 20),
        Text(
          catatanKategori,
          textAlign: TextAlign.center,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
      ],
    );
  }
}

class _Segmen extends StatelessWidget {
  const _Segmen(this.sisi, this.onSisi);

  final SisiBroker sisi;
  final ValueChanged<SisiBroker> onSisi;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(5),
    decoration: const ShapeDecoration(
      color: WarnaSeluler.permukaan,
      shape: StadiumBorder(),
    ),
    child: Row(
      children: [
        for (final s in SisiBroker.values)
          Expanded(
            child: Semantics(
              container: true,
              button: true,
              selected: s == sisi,
              label: 'Kelompok ${s.label}',
              excludeSemantics: true,
              onTap: () => onSisi(s),
              child: Material(
                color: s == sisi ? WarnaSeluler.teks : Colors.transparent,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onSisi(s),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: BentukSeluler.sentuhMinimum,
                    ),
                    child: Center(
                      heightFactor: 1,
                      child: Text(
                        s.label,
                        style: HurufSeluler.isi(
                          15,
                          berat: FontWeight.w700,
                          warna: s == sisi
                              ? WarnaSeluler.dasar
                              : WarnaSeluler.teks2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Ubin extends StatelessWidget {
  const _Ubin(this.angka, this.label, this.warna, {this.ikon});

  final String angka;
  final String label;
  final Color warna;
  final JenisIkon? ikon;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$label: $angka',
    excludeSemantics: true,
    child: KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(angka, style: HurufSeluler.judul(32, warna: warna)),
          Text.rich(
            TextSpan(
              children: [
                if (ikon case final i?)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: IkonSeluler(
                        i,
                        ukuran: 15,
                        tebal: 2.6,
                        warna: WarnaSeluler.teks2,
                      ),
                    ),
                  ),
                TextSpan(text: label),
              ],
            ),
            style: HurufSeluler.isi(
              13,
              berat: FontWeight.w700,
              warna: WarnaSeluler.teks2,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Lebar kolom kode pada tabel kategori.
const double _lebarKode = 72;

class _Kelompok extends StatelessWidget {
  const _Kelompok(
    this.kelompok,
    this.saham, {
    required this.sisi,
    required this.onBuka,
  });

  final KelompokSaring kelompok;
  final List<SahamB> saham;
  final SisiBroker sisi;
  final ValueChanged<String> onBuka;

  @override
  Widget build(BuildContext context) {
    final (judul, keterangan, warna, ikon) = switch (kelompok) {
      KelompokSaring.akumulasi => (
        'Akumulasi',
        '7D dan 1M sama',
        WarnaSeluler.naik,
        JenisIkon.trenNaik,
      ),
      KelompokSaring.distribusi => (
        'Distribusi',
        '7D dan 1M sama',
        WarnaSeluler.turun,
        JenisIkon.trenTurun,
      ),
      KelompokSaring.campur => (
        'Campur',
        '7D dan 1M beda',
        WarnaSeluler.teks,
        null,
      ),
      KelompokSaring.belumAda => (
        'Belum ada data',
        null,
        WarnaSeluler.teks,
        null,
      ),
    };
    final berkolom = kelompok != KelompokSaring.belumAda && !teksBesar(context);
    final kecil = HurufSeluler.isi(
      13,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks3,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          runSpacing: 4,
          children: [
            Semantics(
              header: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (ikon != null) ...[
                    IkonSeluler(ikon, tebal: 2.6, warna: warna),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      judul,
                      style: HurufSeluler.judul(
                        24,
                        berat: FontWeight.w700,
                        warna: warna,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (keterangan != null) Text(keterangan, style: kecil),
          ],
        ),
        const SizedBox(height: BentukSeluler.antarKartu),
        if (berkolom) ...[
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  const SizedBox(width: _lebarKode),
                  for (final r in RentangKategori.values)
                    Expanded(
                      child: Text(
                        r.label,
                        textAlign: TextAlign.center,
                        style: kecil,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Material(
          color: WarnaSeluler.permukaan,
          borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < saham.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: WarnaSeluler.garis),
                if (kelompok == KelompokSaring.belumAda)
                  _BarisBelum(saham[i], onBuka: onBuka)
                else
                  _BarisKategori(saham[i], sisi: sisi, onBuka: onBuka),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _BarisKategori extends StatelessWidget {
  const _BarisKategori(this.saham, {required this.sisi, required this.onBuka});

  final SahamB saham;
  final SisiBroker sisi;
  final ValueChanged<String> onBuka;

  static String _kata(ArahKategori a) => switch (a) {
    ArahKategori.akumulasi => 'akumulasi',
    ArahKategori.distribusi => 'distribusi',
    ArahKategori.kosong => '-',
  };

  @override
  Widget build(BuildContext context) {
    final k = sisi.dari(saham.kategori!);
    final kode = Text(saham.kode, style: HurufSeluler.judul(20));
    return Semantics(
      container: true,
      button: true,
      label:
          '${saham.kode}, ${sisi.label}, '
          '${[for (final r in RentangKategori.values) '${r.label} ${_kata(k.arah(r))}'].join(', ')}',
      excludeSemantics: true,
      onTap: () => onBuka(saham.kode),
      child: InkWell(
        onTap: () => onBuka(saham.kode),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: teksBesar(context)
                // Teks besar: kolom tidak muat, tiap rentang jadi satu baris.
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      kode,
                      for (final r in RentangKategori.values)
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              r.label,
                              style: HurufSeluler.isi(
                                13,
                                warna: WarnaSeluler.teks3,
                              ),
                            ),
                            _Sel(k.arah(r)),
                          ],
                        ),
                    ],
                  )
                : Row(
                    children: [
                      SizedBox(
                        width: _lebarKode,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: kode,
                        ),
                      ),
                      for (final r in RentangKategori.values)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: _Sel(k.arah(r), lebarPenuh: true),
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

/// Satu huruf kategori: ikon dan huruf, tidak hanya warna. Kosong "-".
class _Sel extends StatelessWidget {
  const _Sel(this.arah, {this.lebarPenuh = false});

  final ArahKategori arah;
  final bool lebarPenuh;

  @override
  Widget build(BuildContext context) {
    if (arah == ArahKategori.kosong) {
      return Text(
        '-',
        textAlign: TextAlign.center,
        style: HurufSeluler.judul(20, berat: FontWeight.w700),
      );
    }
    final akum = arah == ArahKategori.akumulasi;
    final warna = akum ? WarnaSeluler.naik : WarnaSeluler.turun;
    return TagSeluler(
      arah.kode,
      lebarPenuh: lebarPenuh,
      latar: akum ? WarnaSeluler.naikTipis : WarnaSeluler.turunTipis,
      warna: warna,
      depan: IkonSeluler(
        akum ? JenisIkon.trenNaik : JenisIkon.trenTurun,
        ukuran: 14,
        tebal: 2.6,
        warna: warna,
      ),
    );
  }
}

class _BarisBelum extends StatelessWidget {
  const _BarisBelum(this.saham, {required this.onBuka});

  final SahamB saham;
  final ValueChanged<String> onBuka;

  @override
  Widget build(BuildContext context) {
    final k = saham.kategori;
    final status = k == null
        ? FreshnessStatus.kosong
        : FreshnessStatus.sebagian;
    // Hari terisi menjelaskan mengapa huruf belum boleh dibaca.
    final sebab = k?.ketersediaan?.teksRentang.take(2).join(', ');
    return Semantics(
      container: true,
      button: true,
      label: [saham.kode, namaStatus(status), ?sebab].join(', '),
      excludeSemantics: true,
      onTap: () => onBuka(saham.kode),
      child: InkWell(
        onTap: () => onBuka(saham.kode),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(saham.kode, style: HurufSeluler.judul(20)),
                    TagStatus(status),
                  ],
                ),
                if (sebab != null)
                  Text(
                    sebab,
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
