import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/daftar_jenuh.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/pemindai/pemindai.dart';
import '../../bersama/jam.dart';
import '../../core/berita/hari_bursa.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart'
    show hariBursaSeharusnya, tanggalSingkat;
import '../../ui/komponen/penanda_jenuh.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_scroll_behavior.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/chart/data_chart.dart';
import 'buka_detail.dart';
import 'data_pemindai.dart';
import 'panel_pemindai.dart';

/// Lebar tiap kolom sebagai bobot (flex), dari lebar di kanvas 05b. Kolom B
/// tidak digambar di kanvas tetapi dipertahankan (DD57).
const Map<KolomJenuh, int> _bobot = {
  KolomJenuh.kode: 80,
  KolomJenuh.b: 32,
  KolomJenuh.kondisi: 132,
  KolomJenuh.sejak: 122,
  KolomJenuh.tutup: 84,
  KolomJenuh.ubah: 110,
  KolomJenuh.stoch: 118,
  KolomJenuh.support: 98,
  KolomJenuh.jarak: 98,
  KolomJenuh.syarat: 350,
  KolomJenuh.catatan: 178,
};

bool _rataKanan(KolomJenuh k) => switch (k) {
  KolomJenuh.tutup ||
  KolomJenuh.ubah ||
  KolomJenuh.stoch ||
  KolomJenuh.support ||
  KolomJenuh.jarak => true,
  _ => false,
};

Widget _kolom(KolomJenuh k, Widget isi) => Expanded(
  flex: _bobot[k]!,
  child: Padding(
    padding: EdgeInsets.only(left: k == KolomJenuh.kode ? 0 : 8),
    child: isi,
  ),
);

/// JB18, DD57. Tabel Pemindai saat chip "Jenuh bawah" aktif: baris keterangan
/// (status, IHSG, kalimat JB11), judul kolom, dan daftar yang mengisi sisa
/// tinggi panel. Menekan satu baris membuka Detail saham.
class TabelJenuh extends ConsumerWidget {
  /// Membuat tabel dari [semua] baris Pemindai.
  const TabelJenuh({required this.semua, super.key});

  /// Seluruh baris Pemindai.
  final List<BarisPemindai> semua;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kondisi = ref.watch(kondisiJenuhProvider);
    final cari = ref.watch(cariKodeProvider).trim().toUpperCase();
    final urutan = ref.watch(urutanJenuhProvider);
    final ringkas = ringkasJenuh(semua);
    final tampil = urutJenuh(semua, cari: cari, urutan: urutan);
    final acuan = hariBursaSeharusnya(ref.watch(waktuSekarangProvider));
    final Widget isi;
    if (kondisi.hasError) {
      isi = const ZyEmptyState(
        judul: 'Kondisi jenuh bawah gagal dibaca',
        penjelasan: 'Daftar saham lain di panel ini tidak terpengaruh.',
        tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
      );
    } else if (!ringkas.ada) {
      // JB20. Kosong menyebut alasannya; "-" bukan "0 saham".
      isi = const ZyEmptyState(
        judul: 'Kondisi jenuh bawah belum tersedia',
        penjelasan:
            'Belum ada saham yang dihitung: server belum mengisi tabel '
            'kondisinya, atau tanggalnya belum sama dengan angka harian.',
        status: FreshnessStatus.kosong,
      );
    } else {
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Lurus dengan daftar, yang selalu menyisihkan ruang bilah.
          Padding(
            padding: const EdgeInsets.only(right: ZyScrollBehavior.ruang),
            child: _Kepala(urutan: urutan),
          ),
          Expanded(
            child: tampil.isEmpty
                ? Center(
                    child: Text(
                      cari.isEmpty
                          ? '0 saham dalam kondisi jenuh bawah.'
                          : 'Tidak ada $cari di daftar jenuh bawah.',
                      style: ZyText.catatan,
                    ),
                  )
                : RuangGulirTetap(
                    child: ListView.builder(
                      itemCount: tampil.length,
                      itemExtent: PanelPemindai.tinggiBaris,
                      itemBuilder: (_, i) =>
                          _BarisJenuh(baris: tampil[i], acuan: acuan),
                    ),
                  ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Keterangan(semua: semua, ringkas: ringkas, galat: kondisi.hasError),
        Expanded(child: isi),
      ],
    );
  }
}

/// JB18. Baris di atas tabel: status dan tanggal, IHSG terhadap MA20 (JB13),
/// saham yang belum dihitung, dan kalimat JB11.
class _Keterangan extends ConsumerWidget {
  const _Keterangan({
    required this.semua,
    required this.ringkas,
    required this.galat,
  });

  final List<BarisPemindai> semua;
  final RingkasJenuh ringkas;
  final bool galat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ihsg = ref.watch(dataChartProvider(kodeIhsgYahoo)).value?.bar;
    // Acuan yang sama dengan tab Detail: hari bursa yang seharusnya, bukan
    // tanggal IHSG, supaya ingest yang gagal tetap terbaca basi. USULAN.
    final acuan = hariBursaSeharusnya(ref.watch(waktuSekarangProvider));
    final status = statusJenuh(semua, acuan: acuan);
    final tanggal = tanggalJenuh(semua);
    // Kosong dan gagal sudah bertag di keadaan kosongnya.
    final bertag = !galat && ringkas.ada;
    return Container(
      constraints: const BoxConstraints(minHeight: 31),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 14,
      runSpacing: 2,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 14,
          runSpacing: 2,
          children: [
            if (bertag) ZyStatusTag(status),
            if (bertag && tanggal != null)
              Text(
                'Data per ${tanggalSingkat(tanggal)}',
                style: ZyText.catatan,
              ),
            for (final b in barisIhsgJenuh(ihsg))
              Text(
                b.teks,
                style: ZyText.catatan.copyWith(
                  color: b.lemah ? ZyColors.warn : ZyColors.textBright,
                ),
              ),
            if (!galat && ringkas.belum > 0)
              Text(
                '${ringkas.belum} saham belum masuk, jadi belum dihitung.',
                style: ZyText.catatan.copyWith(color: ZyColors.warn),
              ),
          ],
        ),
        const Text(kalimatKondisiJenuh, style: ZyText.keterangan),
      ],
      ),
    );
  }
}

class _Kepala extends ConsumerWidget {
  const _Kepala({required this.urutan});

  final UrutanJenuh urutan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      key: const ValueKey('kepala-jenuh'),
      height: PanelPemindai.tinggiKepala,
      padding: const EdgeInsets.only(left: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          for (final k in KolomJenuh.values)
            _kolom(
              k,
              k.bisaDiurut
                  ? _Judul(
                      kolom: k,
                      aktif: urutan.kolom == k,
                      naik: urutan.naik,
                      onTap: () =>
                          ref.read(urutanJenuhProvider.notifier).klik(k),
                    )
                  : Text(k.label, maxLines: 1, style: ZyText.catatan),
            ),
        ],
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul({
    required this.kolom,
    required this.aktif,
    required this.naik,
    required this.onTap,
  });

  final KolomJenuh kolom;
  final bool aktif;
  final bool naik;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final panah = aktif ? (naik ? ' ↑' : ' ↓') : '';
    final arahKata = aktif ? (naik ? ', menaik' : ', menurun') : '';
    return ZyFocusable(
      radius: 2,
      selected: aktif,
      semanticLabel: 'Urutkan daftar jenuh menurut ${kolom.label}$arahKata',
      onTap: onTap,
      builder: (context, hover, fokus) => Align(
        alignment: _rataKanan(kolom)
            ? Alignment.centerRight
            : Alignment.centerLeft,
        child: Text(
          '${kolom.label}$panah',
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: ZyText.catatan.copyWith(
            color: aktif
                ? ZyColors.accent
                : (hover ? ZyColors.text : ZyColors.mute),
          ),
        ),
      ),
    );
  }
}

class _BarisJenuh extends ConsumerWidget {
  const _BarisJenuh({required this.baris, required this.acuan});

  final BarisPemindai baris;

  /// Hari bursa yang seharusnya sudah ada datanya.
  final DateTime acuan;

  static Widget _teks(String teks, {Color? warna, bool kanan = false}) => Text(
    teks,
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.ellipsis,
    textAlign: kanan ? TextAlign.right : TextAlign.left,
    style: ZyText.isiTabelAngka.copyWith(color: warna),
  );

  Widget _isi(KolomJenuh k) {
    final b = baris;
    final j = b.jenuh!;
    switch (k) {
      case KolomJenuh.kode:
        return _teks(labelKode(b.kode));
      case KolomJenuh.b:
        return _teks(b.adaB ? 'B' : '·');
      case KolomJenuh.kondisi:
        return Align(
          alignment: Alignment.centerLeft,
          child: TagJenuh(j.kondisi!),
        );
      case KolomJenuh.sejak:
        return _teks(switch (j.umurBar) {
          null => teksKosong,
          // Data basi: tanggalnya, bukan "Hari ini". USULAN.
          0 when j.tanggal != null && selisihHariBursa(j.tanggal!, acuan) > 0 =>
            tanggalSingkat(j.tanggal!),
          0 => 'Hari ini',
          final n => '${formatInt(n)} hari lalu',
        });
      case KolomJenuh.tutup:
        return _teks(
          b.tutup == null ? teksKosong : formatHargaKode(b.kode, b.tutup),
          kanan: true,
        );
      case KolomJenuh.ubah:
        return _teks(
          teksPersenArah(b.ubahPct),
          warna: warnaArah(b.ubahPct),
          kanan: true,
        );
      case KolomJenuh.stoch:
        return _teks(formatDesimal(b.stochK, 1), kanan: true);
      case KolomJenuh.support:
        return _teks(
          j.support == null ? teksKosong : formatHargaKode(b.kode, j.support),
          kanan: true,
        );
      case KolomJenuh.jarak:
        return _teks(formatPersen(jarakSupport(b), 1), kanan: true);
      case KolomJenuh.syarat:
        return _SelSyarat(
          syarat: syaratTampilJenuh(b),
          warna: j.kondisi!.warna,
        );
      case KolomJenuh.catatan:
        return _teks(catatanBarisJenuh(b) ?? teksKosong, warna: ZyColors.dim);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ZyFocusable(
    key: ValueKey('jenuh-${baris.kode}'),
    radius: 0,
    anakTetapTerbaca: true,
    semanticLabel: 'Buka ${labelKode(baris.kode)} di Detail saham',
    onTap: () => bukaDetailSaham(context, ref, baris.kode),
    builder: (context, hover, fokus) => Container(
      height: PanelPemindai.tinggiBaris,
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: hover ? ZyColors.rowSel : null,
        border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
      ),
      child: Row(
        children: [for (final k in KolomJenuh.values) _kolom(k, _isi(k))],
      ),
    ),
  );
}

/// JB18. Tiga titik, "n dari 3", lalu syarat yang belum (atau "lengkap").
/// Batal atau tidak ada data: "-".
class _SelSyarat extends StatelessWidget {
  const _SelSyarat({required this.syarat, required this.warna});

  final SyaratBerbalik? syarat;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    final s = syarat;
    if (s == null) return _BarisJenuh._teks(teksKosong);
    final butir = [s.momentum, s.harga, s.volume];
    const nama = ['momentum', 'harga', 'volume'];
    final kurang = [
      for (var i = 0; i < butir.length; i++)
        if (!butir[i]) nama[i],
    ];
    final jumlah = '${s.terpenuhi} dari 3';
    final keterangan = kurang.isEmpty
        ? 'lengkap'
        : 'kurang ${kurang.join(', ')}';
    return Semantics(
      container: true,
      label: 'Syarat berbalik $jumlah, $keterangan',
      excludeSemantics: true,
      child: Tooltip(
        message: '$jumlah, $keterangan',
        child: Row(
          children: [
            for (final ya in butir)
              Container(
                width: 9,
                height: 9,
                margin: const EdgeInsets.only(right: 3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ya ? warna : null,
                  border: ya ? null : Border.all(color: ZyColors.mute),
                ),
              ),
            const SizedBox(width: 3),
            Text(
              jumlah,
              maxLines: 1,
              softWrap: false,
              style: ZyText.isiTabelAngka,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                keterangan,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: ZyText.catatan,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
