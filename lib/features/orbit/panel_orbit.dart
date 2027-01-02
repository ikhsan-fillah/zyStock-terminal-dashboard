import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/broker/kategori_broker.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/indikator/sr_fibo.dart';
import '../../core/orbit/orbit_filter.dart';
import '../../core/orbit/orbit_model.dart';
import '../../core/pemindai/sinyal.dart';
import '../../core/teknikal/tren_pasar.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_kv_row.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/komponen/zy_toggle_group.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../ihsg/panel_pemindai.dart' show teksPersenArah, warnaArah;
import '../shell/rute.dart';
import '../../bersama/saham_terpilih.dart';
import '../utama/chart/data_chart.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/config/app_config.dart';
import '../../data/repositories/providers.dart';
import 'orbit_painter.dart' show warnaSektor;
import 'orbit_state.dart';

/// Panel kaca gelap yang melayang di atas kanvas (rgba 12,18,26,.82, garis
/// seperti panel lain, radius 6).
class PanelKaca extends StatelessWidget {
  /// Membuat panel kaca selebar [lebar].
  const PanelKaca({
    required this.lebar,
    required this.child,
    this.semanticLabel,
    super.key,
  });

  /// Lebar panel.
  final double lebar;

  /// Isi.
  final Widget child;

  /// Label untuk pembaca layar.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        width: lebar,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: ZyColors.orbitKaca,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(6),
        ),
        child: child,
      ),
    );
  }
}

/// Satu chip filter.
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.aktif, required this.onTap});

  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ZyFocusable(
      selected: aktif,
      semanticLabel: 'Filter $label',
      onTap: onTap,
      builder: (context, hover, fokus) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: aktif
              ? ZyColors.rowSel
              : (hover ? ZyColors.rowLine : Colors.transparent),
          border: Border.all(
            color: aktif ? ZyColors.accent : ZyColors.lineControl,
          ),
          borderRadius: BorderRadius.circular(3), // DD15
        ),
        child: Text(
          label,
          style: ZyText.keterangan.copyWith(
            color: aktif ? ZyColors.text : ZyColors.dim,
          ),
        ),
      ),
    );
  }
}

/// Panel "Orbit pasar" (kiri atas): filter, cari, tab Sektor dan Saham.
class PanelOrbitPasar extends ConsumerStatefulWidget {
  /// Membuat panel untuk [data].
  const PanelOrbitPasar({required this.data, super.key});

  /// Data Orbit.
  final OrbitSnapshot data;

  @override
  ConsumerState<PanelOrbitPasar> createState() => _PanelOrbitPasarState();
}

class _PanelOrbitPasarState extends ConsumerState<PanelOrbitPasar> {
  final TextEditingController _cari = TextEditingController();

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(orbitProvider);
    final n = ref.read(orbitProvider.notifier);
    final d = widget.data;
    final k = s.hariKe;
    ref.listen(orbitProvider.select((x) => x.query), (_, baru) {
      if (_cari.text != baru) {
        _cari.value = TextEditingValue(
          text: baru,
          selection: TextSelection.collapsed(offset: baru.length),
        );
      }
    });
    final terisi = d.terisiPada(k);
    final aktif = sahamAktif(
      d,
      k: k,
      filter: s.filter,
      sektorId: s.sektorId,
      q: s.query,
    );
    final jumlah = hitungFilter(d, k);
    final belum = d.belumAdaDataPada(k);
    return PanelKaca(
      lebar: 360,
      semanticLabel: 'Orbit pasar',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('Orbit pasar', style: ZyText.judulPanel),
              const Spacer(),
              Text(
                '${aktif.length} / ${terisi.length}',
                key: const ValueKey('orbit-jumlah'),
                style: ZyText.isiTabelAngka,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final f in FilterOrbit.values)
                _Chip(
                  label: '${f.label} ${jumlah[f] ?? 0}',
                  aktif: s.filter == f,
                  onTap: () => n.setFilter(f),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 28,
            child: TextField(
              controller: _cari,
              onChanged: n.cari,
              style: ZyText.isiTabel,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Cari kode (mis. BBCA)',
                hintStyle: ZyText.catatan,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: const BorderSide(color: ZyColors.lineControl),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: const BorderSide(color: ZyColors.accent),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ZyToggleGroup<TabOrbit>(
            kecil: true,
            value: s.tab,
            onChanged: n.setTab,
            items: [
              ZyToggleItem(TabOrbit.sektor, TabOrbit.sektor.label),
              ZyToggleItem(
                TabOrbit.saham,
                '${TabOrbit.saham.label} (${aktif.length})',
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Daftar yang menyusut di jendela pendek, supaya catatan di bawahnya
          // tetap terlihat.
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: s.tab == TabOrbit.sektor
                  ? _DaftarSektor(data: d, k: k)
                  : _DaftarSaham(data: d, aktif: aktif, k: k),
            ),
          ),
          if (belum > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '$belum saham belum punya data teknikal pada hari ini; '
                'tidak digambar.',
                key: const ValueKey('orbit-belum-ada-data'),
                style: ZyText.catatan,
              ),
            ),
          if (d.luarData.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '${d.luarData.length} saham lain di universe tidak punya bar '
                'dalam 10 hari bursa terakhir (data basi), jadi tidak ada di '
                'data harian dan tidak digambar.',
                key: const ValueKey('orbit-luar-data'),
                style: ZyText.catatan,
              ),
            ),
        ],
      ),
    );
  }
}

class _DaftarSektor extends ConsumerWidget {
  const _DaftarSektor({required this.data, required this.k});

  final OrbitSnapshot data;
  final int k;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(orbitProvider);
    final tata = sektorTata(data);
    final rata = ringkasSektor(data, k);
    return ListView(
      shrinkWrap: true,
      children: [
        for (var i = 0; i < rata.length; i++)
          ZyFocusable(
            selected: s.sektorId == rata[i].sektor.id,
            semanticLabel:
                'Sektor ${rata[i].sektor.nama}, ${rata[i].jumlah} saham, '
                'rata-rata ubah ${teksPersenArah(rata[i].rataUbahPct)}',
            onTap: () =>
                ref.read(orbitProvider.notifier).pilihSektor(rata[i].sektor.id),
            builder: (context, hover, fokus) => Container(
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              color: s.sektorId == rata[i].sektor.id
                  ? ZyColors.rowSel
                  : (hover ? ZyColors.rowLine : Colors.transparent),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: warnaSektor(i),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      rata[i].sektor.nama,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: ZyText.isiTabel,
                    ),
                  ),
                  Text('${rata[i].jumlah}', style: ZyText.isiTabelAngka),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 74,
                    child: Text(
                      teksPersenArah(rata[i].rataUbahPct),
                      textAlign: TextAlign.right,
                      style: ZyText.isiTabelAngka.copyWith(
                        color: warnaArah(rata[i].rataUbahPct),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (tata.isEmpty) const Text('-', style: ZyText.catatan),
      ],
    );
  }
}

class _DaftarSaham extends ConsumerWidget {
  const _DaftarSaham({
    required this.data,
    required this.aktif,
    required this.k,
  });

  final OrbitSnapshot data;
  final List<OrbitSaham> aktif;
  final int k;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(orbitProvider);
    final tata = sektorTata(data);
    final urut = urutUbah(aktif, k);
    if (data.terisiPada(k).isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Belum ada data saham pada hari ini.',
          key: ValueKey('orbit-belum-ada-saham'),
          style: ZyText.catatan,
        ),
      );
    }
    if (urut.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Tidak ada saham yang cocok dengan filter dan pencarian ini.',
          key: ValueKey('orbit-tidak-cocok'),
          style: ZyText.catatan,
        ),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      itemCount: urut.length,
      itemBuilder: (context, i) {
        final saham = urut[i];
        final h = saham.pada(k)!;
        final sektor = data.sektorDari(saham.sektorId) ?? sektorLainnya;
        final idx = tata.indexWhere((x) => x.id == sektor.id);
        final penanda = [
          if (h.volumeTinggi) '≈',
          if (saham.adaB) 'B', // WL12
          if (h.arahBig == ArahKategori.akumulasi) '▲',
          if (h.arahBig == ArahKategori.distribusi) '▼',
          if (h.sinyal?.label == LabelSinyal.naik) '↗',
          if (h.sinyal?.label == LabelSinyal.turun) '↘',
        ].join(' ');
        final ubah = teksPersenArah(h.ubahPct);
        return ZyFocusable(
          selected: s.terpilih == saham.kode,
          semanticLabel:
              '${saham.kode}, sektor ${sektor.nama}, ubah $ubah'
              '${saham.adaB ? ', saham B' : ''}'
              '${h.volumeTinggi ? ', volume tinggi' : ''}'
              '${h.sinyal?.terhitung == true ? ', sinyal ${h.sinyal!.teks}' : ''}',
          onTap: () => ref.read(orbitProvider.notifier).pilih(saham.kode),
          builder: (context, hover, fokus) => Container(
            height: 24,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            color: s.terpilih == saham.kode
                ? ZyColors.rowSel
                : (hover ? ZyColors.rowLine : Colors.transparent),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: warnaSektor(idx < 0 ? 0 : idx),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 52,
                  child: Text(
                    '${saham.adaB ? 'B ' : ''}${saham.kode}', // WL12
                    maxLines: 1,
                    softWrap: false,
                    style: ZyText.isiTabelAngka,
                  ),
                ),
                Expanded(
                  child: Text(
                    sektor.nama,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: ZyText.catatan,
                  ),
                ),
                Text(penanda, style: ZyText.catatan),
                const SizedBox(width: 6),
                SizedBox(
                  width: 74,
                  child: Text(
                    ubah,
                    textAlign: TextAlign.right,
                    style: ZyText.isiTabelAngka.copyWith(
                      color: warnaArah(h.ubahPct),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Panel "Cara membaca" (kanan atas), versi pendek kanvas 10-orbit (DD95).
class PanelLegenda extends ConsumerWidget {
  /// Membuat legenda.
  const PanelLegenda({super.key});

  /// Butir tanda saham B; bukan bintang (DD96, WL12).
  static const String butirSahamB = 'B = saham B, punya data broker';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final butir = <(Widget, String)>[
      (
        const _Bulat(20, ZyColors.orbitLatar, garis: ZyColors.up),
        'Tengah: IHSG, hijau naik, merah turun',
      ),
      (const _Bulat(10, ZyColors.up), 'Titik: saham. Besar titik = volume'),
      (
        const SizedBox(
          width: 20,
          height: 2,
          child: ColoredBox(color: ZyColors.up),
        ),
        'Garis makin terang = ubah harian makin besar',
      ),
      (
        const Text('- - -', maxLines: 1, style: ZyText.catatan),
        'Garis bergerak = volume ≥ 2× rata-rata',
      ),
      (
        const _Bulat(11, Colors.transparent, garis: ZyColors.mute),
        'Jarak dari IHSG = selisih harga dengan MA20',
      ),
      (
        const _Bulat(11, ZyColors.dim, garis: ZyColors.ml),
        'Warna tepi titik = sektor${contoh ? ' (kelompok contoh)' : ''}',
      ),
      // DD96: tanda saham B ditulis "B", bukan bintang.
      (
        Text('B', style: ZyText.isiTabelAngka.copyWith(color: ZyColors.warn)),
        butirSahamB,
      ),
    ];
    return PanelKaca(
      lebar: 360,
      semanticLabel: 'Cara membaca',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Cara membaca', style: ZyText.judulPanel),
          const SizedBox(height: 8),
          for (final (tanda, teks) in butir)
            SizedBox(
              height: 25,
              child: Row(
                children: [
                  SizedBox(width: 24, child: Center(child: tanda)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      teks,
                      maxLines: 2,
                      style: ZyText.catatan.copyWith(
                        fontSize: 11.5,
                        color: ZyColors.textBright,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 12, color: ZyColors.line),
          Text(
            'Seret untuk memutar, gulir untuk zoom, klik saham atau sektor '
            'untuk mendekat.',
            style: ZyText.catatan.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _Bulat extends StatelessWidget {
  const _Bulat(this.ukuran, this.isi, {this.garis});

  final double ukuran;
  final Color isi;
  final Color? garis;

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: isi,
      border: garis == null ? null : Border.all(color: garis!, width: 1.5),
    ),
  );
}

/// Kartu pilihan (kiri bawah): IHSG atau saham terpilih.
class KartuPilihan extends ConsumerWidget {
  /// Membuat kartu untuk [data].
  const KartuPilihan({required this.data, super.key});

  /// Data Orbit.
  final OrbitSnapshot data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(orbitProvider);
    final k = s.hariKe;
    if (s.terpilih == kodeIhsgOrbit) {
      return _KartuIhsg(data: data, k: k);
    }
    final saham = data.saham.where((x) => x.kode == s.terpilih).firstOrNull;
    if (saham == null) return _KartuIhsg(data: data, k: k);
    return _KartuSaham(data: data, saham: saham, k: k);
  }
}

String _angka(double? x, int digit) =>
    x == null ? '-' : formatDesimal(x, digit);

class _KartuIhsg extends ConsumerWidget {
  const _KartuIhsg({required this.data, required this.k});

  final OrbitSnapshot data;
  final int k;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = data.matahari?.pada(k);
    final tren = trenIhsg(tutup: h?.tutup, ma20: h?.ma20, ma50: h?.ma50);
    // S/R pivot dari bar IHSG sampai tanggal hari terpilih (N2, K10).
    final bar = ref.watch(dataChartProvider(kodeIhsgYahoo)).value?.bar;
    final tgl = data.tanggalPada(k);
    HasilSr? sr;
    if (bar != null && tgl != null && h?.tutup != null) {
      final sampai = [
        for (final b in bar)
          if (!b.tradeDate.isAfter(tgl) && b.high != null && b.low != null) b,
      ];
      if (sampai.isNotEmpty) {
        sr = hitungSupportResist(
          [for (final b in sampai) b.high!],
          [for (final b in sampai) b.low!],
          h!.tutup,
        );
      }
    }
    String sisi(List<LevelSr>? l) =>
        l == null || l.isEmpty ? teksKosong : formatDesimal(l.first.harga, 2);
    return PanelKaca(
      lebar: 360,
      semanticLabel: 'Kartu pilihan: IHSG',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('IHSG', style: ZyText.kodeBesar),
              const SizedBox(width: 8),
              ZyTag(
                ZyTagVarian.info,
                label: tren == null
                    ? teksKosong
                    : '${tren.simbol} ${tren.label}',
              ),
              const Spacer(),
              Text(
                teksPersenArah(h?.ubahPct),
                style: ZyText.angkaKunci.copyWith(color: warnaArah(h?.ubahPct)),
              ),
            ],
          ),
          Text(formatPenutupan(tgl), style: ZyText.catatan),
          const SizedBox(height: 6),
          ZyKvRow(label: 'Tutup', nilai: _angka(h?.tutup, 2)),
          ZyKvRow(
            label: 'MA20 / MA50',
            nilai: '${_angka(h?.ma20, 2)} / ${_angka(h?.ma50, 2)}',
          ),
          ZyKvRow(label: 'Stoch RSI %K', nilai: _angka(h?.stochK, 1)),
          ZyKvRow(label: 'Support terdekat (pivot)', nilai: sisi(sr?.support)),
          ZyKvRow(label: 'Resist terdekat (pivot)', nilai: sisi(sr?.resist)),
          const SizedBox(height: 6),
          ZyButton(
            label: 'Buka halaman IHSG',
            penuh: true,
            onPressed: () => context.go(rutIhsg),
          ),
        ],
      ),
    );
  }
}

class _KartuSaham extends ConsumerWidget {
  const _KartuSaham({required this.data, required this.saham, required this.k});

  final OrbitSnapshot data;
  final OrbitSaham saham;
  final int k;

  static String _teksKategori(KategoriKelompok? kk) =>
      kk == null ? teksKosong : kk.teks;

  static Color _warnaKategori(KategoriKelompok? kk) => switch (kk?.konsisten) {
    ArahKategori.akumulasi => ZyColors.up,
    ArahKategori.distribusi => ZyColors.down,
    _ => ZyColors.text,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = saham.pada(k);
    final sektor = data.sektorDari(saham.sektorId) ?? sektorLainnya;
    final alasan = h?.alasan.map((a) => a.teks).join(' · ') ?? '';
    final tagLabel = saham.adaB
        ? 'SAHAM B'
        : ((h?.perhatian ?? false) ? 'PERLU PERHATIAN' : 'SAHAM');
    final sinyal = h?.sinyal;
    final kat = saham.kategori;
    final katCukup = saham.adaB && (kat?.cukup ?? false);
    return PanelKaca(
      lebar: 360,
      semanticLabel: 'Kartu pilihan: ${saham.kode}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(saham.kode, style: ZyText.kodeBesar),
              const SizedBox(width: 8),
              ZyTag(ZyTagVarian.info, label: tagLabel),
              const Spacer(),
              Text(
                teksPersenArah(h?.ubahPct),
                style: ZyText.angkaKunci.copyWith(color: warnaArah(h?.ubahPct)),
              ),
            ],
          ),
          Text(
            'Sektor ${sektor.nama} · ${alasan.isEmpty ? teksKosong : alasan}',
            style: ZyText.catatan,
          ),
          const SizedBox(height: 6),
          Tooltip(
            message: sinyal == null || !sinyal.terhitung
                ? 'Sinyal belum terhitung. Belum di-backtest, bukan prediksi.'
                : sinyal.tooltip,
            child: ZyKvRow(
              label: 'Sinyal (belum di-backtest)',
              nilai: sinyal == null ? teksKosong : sinyal.teks,
            ),
          ),
          ZyKvRow(
            label: 'Tutup',
            nilai: h?.tutup == null
                ? teksKosong
                : formatHargaKode(saham.kode, h!.tutup),
          ),
          ZyKvRow(
            label: 'Jarak dari matahari = |vs MA20|',
            nilai: h?.vsMa20Pct == null
                ? teksKosong
                : '${formatDesimal(h!.vsMa20Pct!.abs(), 2)}%',
          ),
          ZyKvRow(label: 'vs MA50', nilai: teksPersenArah(h?.vsMa50Pct)),
          ZyKvRow(label: 'Stoch RSI %K', nilai: _angka(h?.stochK, 1)),
          ZyKvRow(
            label: 'Volume vs rata-rata 20 hari',
            nilai: h?.volRasio == null
                ? teksKosong
                : '${formatDesimal(h!.volRasio!, 2)}×'
                      '${h.volumeTinggi ? ' (tinggi)' : ''}',
          ),
          if (saham.adaB) ...[
            ZyKvRow(
              label: 'Big player',
              nilai: katCukup ? _teksKategori(kat?.big) : teksKosong,
              warnaNilai: katCukup ? _warnaKategori(kat?.big) : null,
            ),
            ZyKvRow(
              label: 'Ritel',
              nilai: katCukup ? _teksKategori(kat?.ritel) : teksKosong,
              warnaNilai: katCukup ? _warnaKategori(kat?.ritel) : null,
            ),
            if (!katCukup && kat?.ketersediaan != null)
              Text(
                'Belum bisa dibaca sebagai tren: ${kat!.ketersediaan!.teks}.',
                key: const ValueKey('orbit-kategori-belum-cukup'),
                style: ZyText.catatan,
              ),
          ],
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: ZyButton(
              label: 'Buka ${saham.kode} di Detail saham →',
              kecil: true,
              onPressed: () {
                ref.read(sahamTerpilihProvider.notifier).pilih(saham.kode);
                context.go(rutDetail);
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Panel Kondisi pasar (kanan bawah), dari semua saham pada hari terpilih.
class PanelKondisiOrbit extends ConsumerWidget {
  /// Membuat panel untuk [data].
  const PanelKondisiOrbit({required this.data, super.key});

  /// Data Orbit.
  final OrbitSnapshot data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(orbitProvider.select((x) => x.hariKe));
    final kd = kondisiOrbit(data, k);
    final m = kd.total;
    String dari(int n) => m == 0 ? teksKosong : '$n dari $m';
    return PanelKaca(
      lebar: 360,
      semanticLabel: 'Kondisi pasar',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('Kondisi pasar', style: ZyText.judulPanel),
              const Spacer(),
              ZyTag(ZyTagVarian.info, label: m == 0 ? teksKosong : '$m saham'),
            ],
          ),
          const SizedBox(height: 8),
          _BatangProporsi(kondisi: kd),
          const SizedBox(height: 6),
          ZyKvRow(label: 'Di atas MA20', nilai: dari(kd.diAtasMa20)),
          ZyKvRow(label: 'Di atas MA50', nilai: dari(kd.diAtasMa50)),
          ZyKvRow(
            label: 'Volume ≥ 2× rata-rata 20 hari',
            nilai: dari(kd.volumeTinggi),
          ),
          ZyKvRow(label: 'Perlu perhatian', nilai: dari(kd.perhatian)),
        ],
      ),
    );
  }
}

class _BatangProporsi extends StatelessWidget {
  const _BatangProporsi({required this.kondisi});

  final KondisiOrbit kondisi;

  @override
  Widget build(BuildContext context) {
    final k = kondisi;
    final total = k.adaUbah;
    Widget bagian(int n, Color warna) => n == 0
        ? const SizedBox.shrink()
        : Expanded(
            flex: n,
            child: Container(height: 8, color: warna),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: total == 0
              ? Container(height: 8, color: ZyColors.lineControl)
              : Row(
                  children: [
                    bagian(k.naik, ZyColors.up),
                    bagian(k.tetap, ZyColors.dim),
                    bagian(k.turun, ZyColors.down),
                  ],
                ),
        ),
        const SizedBox(height: 4),
        Semantics(
          label: total == 0
              ? 'Naik, tetap, turun: tidak ada data'
              : 'Naik ${k.naik}, tetap ${k.tetap}, turun ${k.turun}',
          excludeSemantics: true,
          child: total == 0
              ? const Text(teksKosong, style: ZyText.isiTabelAngka)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '▲ naik ${k.naik}',
                      style: ZyText.isiTabelAngka.copyWith(color: ZyColors.up),
                    ),
                    Text(
                      '◆ tetap ${k.tetap}'
                      '${k.adaUbah < k.total ? ' (dari ${k.adaUbah} terisi)' : ''}',
                      style: ZyText.isiTabelAngka.copyWith(color: ZyColors.dim),
                    ),
                    Text(
                      '▼ turun ${k.turun}',
                      style: ZyText.isiTabelAngka.copyWith(
                        color: ZyColors.down,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Baris waktu dan kontrol (tengah bawah).
class BarKontrolOrbit extends ConsumerWidget {
  /// Membuat bar untuk [data] selebar [lebar].
  const BarKontrolOrbit({required this.data, required this.lebar, super.key});

  /// Data Orbit.
  final OrbitSnapshot data;

  /// Lebar bar.
  final double lebar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(orbitProvider);
    final n = ref.read(orbitProvider.notifier);
    final tanggal = data.tanggalPada(s.hariKe);
    return PanelKaca(
      lebar: lebar,
      semanticLabel: 'Waktu dan kontrol',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ZyButton(
                label: s.sedangPutarUlang ? '⏸ Jeda' : '▶ Putar ulang',
                kecil: true,
                onPressed: n.togglePutarUlang,
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2,
                    activeTrackColor: ZyColors.accent,
                    inactiveTrackColor: ZyColors.lineControl,
                    thumbColor: ZyColors.accent,
                    overlayColor: ZyColors.accent.withValues(alpha: 0.12),
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                  ),
                  child: Semantics(
                    label: 'Hari ke belakang',
                    value: s.hariKe == 0
                        ? 'hari ini'
                        : '${s.hariKe} hari bursa ke belakang',
                    child: Slider(
                      min: 0,
                      max: (jumlahHariOrbit - 1).toDouble(),
                      divisions: jumlahHariOrbit - 1,
                      value: (jumlahHariOrbit - 1 - s.hariKe).toDouble(),
                      onChanged: (v) =>
                          n.setHari(jumlahHariOrbit - 1 - v.round()),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 112,
                child: Text(
                  s.hariKe == 0
                      ? 'Hari ini'
                      : '−${s.hariKe} hari · ${formatTanggal(tanggal)}',
                  textAlign: TextAlign.right,
                  style: ZyText.isiTabelAngka,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: [
              ZyButton(
                label: '◀',
                kecil: true,
                semanticLabel: 'Putar ke kiri',
                onPressed: () => n.putar(-0.3),
              ),
              ZyButton(
                label: '▶',
                kecil: true,
                semanticLabel: 'Putar ke kanan',
                onPressed: () => n.putar(0.3),
              ),
              ZyButton(
                label: '▲',
                kecil: true,
                semanticLabel: 'Miring ke atas',
                onPressed: () => n.miring(-0.15),
              ),
              ZyButton(
                label: '▼',
                kecil: true,
                semanticLabel: 'Miring ke bawah',
                onPressed: () => n.miring(0.15),
              ),
              ZyButton(
                label: '−',
                kecil: true,
                semanticLabel: 'Perkecil',
                onPressed: () => n.zoomKali(1 / 1.15),
              ),
              ZyButton(
                label: '+',
                kecil: true,
                semanticLabel: 'Perbesar',
                onPressed: () => n.zoomKali(1.15),
              ),
              ZyButton(
                label: 'Putar',
                kecil: true,
                selected: s.auto,
                semanticLabel: 'Putar otomatis',
                onPressed: n.toggleAuto,
              ),
              ZyButton(
                label: 'Pisahkan',
                kecil: true,
                selected: s.pisah,
                onPressed: n.togglePisah,
              ),
              ZyButton(
                label: s.modeLabel.teks,
                kecil: true,
                semanticLabel: 'Mode label',
                onPressed: n.siklusLabel,
              ),
              ZyButton(
                label: 'Atur ulang',
                kecil: true,
                onPressed: n.aturUlang,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
