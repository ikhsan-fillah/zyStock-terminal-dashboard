/// "Profil · ringkas" (D7, tab Fundamental di Detail): donat, tiga angka, dan
/// daftar pemegang di atas 1% yang bisa digulir.
library;

import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/fundamental/fundamental_format.dart';
import '../../core/fundamental/fundamental_tampilan.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/fundamental_models.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_scroll_behavior.dart';
import '../../ui/tema/zy_text.dart';
import 'data_fundamental.dart';
import 'panel_kepemilikan.dart';
import 'ringkas_bersama.dart';

/// Banyak baris yang muat tanpa digulir.
const int barisPemegangMuat = 6;

/// Persentase yang mengisi penuh batang tipis (60%).
const double _penuhBatang = 0.60;

/// Widget ringkas profil pemegang saham.
class RingkasProfil extends StatelessWidget {
  /// Membuat widget.
  const RingkasProfil({super.key});

  static const String _judul = 'Profil · ringkas';

  @override
  Widget build(BuildContext context) {
    return MuatRingkas(
      judul: _judul,
      builder: (context, kode, t, _) => _isi(kode, t),
    );
  }

  Widget _isi(String kode, TampilanFundamental t) {
    final status = t.profile;
    final tanpa =
        status == FreshnessStatus.kosong ||
        status == FreshnessStatus.dimatikan;
    final k = tanpa ? null : t.data.kepemilikan;
    final semua = tanpa ? const <Pemegang>[] : t.data.pemegang;
    final tampil = pemegangTampil(semua);
    final irisan = irisanKepemilikan([for (final p in semua) p.persen]);
    final lebih = tampil.length > barisPemegangMuat;

    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 136,
          child: Row(
            children: [
              Donat(irisan: irisan, ukuran: 120, tebal: 20, jariJari: 44),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _angka(
                      'Jumlah pemegang saham',
                      formatInt(k?.jumlahPemegang),
                      k?.jumlahPemegangPerubahan == null
                          ? null
                          : teksPerubahanPemegang(
                              k?.jumlahPemegang,
                              k?.jumlahPemegangPerubahan,
                            ),
                    ),
                    _angka(
                      'Total pemegang >1%',
                      teksPersenPecahan(irisan?.total),
                    ),
                    _angka(
                      'Terbesar',
                      teksPersenPecahan(tampil.firstOrNull?.persen),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 24,
          // Lurus dengan daftar, yang selalu menyisihkan ruang bilah.
          padding: const EdgeInsets.only(right: ZyScrollBehavior.ruang),
          child: _baris(
            nama: Text(
              'Pemegang >1% · ${tanpa ? teksKosong : tampil.length}',
              style: ZyText.catatan,
            ),
            batang: const Text('Kepemilikan', style: ZyText.catatan),
            persen: '%',
            mom: 'Δ MoM',
            gaya: ZyText.catatan,
          ),
        ),
        Expanded(
          child: tampil.isEmpty
              ? Center(
                  child: Text(
                    status == FreshnessStatus.dimatikan
                        ? 'Fundamental dimatikan. Tidak ada baris yang diisi.'
                        : 'Belum ada data pemegang saham untuk $kode. Tidak ada '
                              'baris yang diisi.',
                    textAlign: TextAlign.center,
                    style: ZyText.catatan,
                  ),
                )
              : Stack(
                  children: [
                    RuangGulirTetap(
                      child: ListView.builder(
                        key: const ValueKey('daftar-pemegang-ringkas'),
                        padding: EdgeInsets.zero,
                        itemExtent: 28,
                        itemCount: tampil.length,
                        itemBuilder: (context, i) => _pemegang(i, tampil[i]),
                      ),
                    ),
                    if (lebih)
                      Positioned(
                        key: const ValueKey('pudar-pemegang'),
                        left: 0,
                        // Tidak menutupi jalur bilah gulir.
                        right: ZyScrollBehavior.ruang,
                        bottom: 0,
                        height: 18,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  ZyColors.panel.withValues(alpha: 0),
                                  ZyColors.panel,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        // Terpaku di bawah daftar, tidak ikut tergulir.
        if (irisan != null)
          Container(
            key: const ValueKey('publik-lainnya'),
            height: 28,
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: ZyColors.line)),
            ),
            child: _baris(
              warna: ZyColors.donatSisa,
              nama: const Text(
                'Publik lainnya (sisa 100%)',
                maxLines: 1,
                softWrap: false,
                style: ZyText.isiTabel,
              ),
              persen: teksPersenPecahan(irisan.sisa),
              mom: '',
              gaya: ZyText.isiTabelAngka,
            ),
          ),
        SizedBox(
          height: 22,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Profile · diperbarui ${formatTanggal(k?.tanggalUpdate)}'
                  ' · Δ MoM: satuan belum dipastikan',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: ZyText.catatan,
                ),
              ),
              if (lebih)
                Text(
                  '${tampil.length} pemegang · gulir daftar',
                  style: ZyText.catatan,
                ),
            ],
          ),
        ),
      ],
    );

    return ZyPanel(
      judul: _judul,
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ZyStatusTag(status),
          const SizedBox(width: 8),
          const TombolLihatLengkap(),
        ],
      ),
      child: SizedBox(
        height: tinggiIsiRingkas,
        child: status == FreshnessStatus.basi
            ? Opacity(opacity: 0.6, child: isi)
            : isi,
      ),
    );
  }

  static Widget _angka(String label, String nilai, [String? tambahan]) =>
      Semantics(
        container: true,
        label: '$label: $nilai${tambahan == null ? '' : ', $tambahan'}',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: ZyText.catatan),
              Row(
                children: [
                  Text(
                    nilai,
                    key: ValueKey('profil-$label'),
                    style: ZyText.hargaBesar.copyWith(fontSize: 16),
                  ),
                  if (tambahan != null) ...[
                    const SizedBox(width: 8),
                    Text(tambahan, style: ZyText.isiTabelAngka),
                  ],
                ],
              ),
            ],
          ),
        ),
      );

  static Widget _pemegang(int i, Pemegang p) {
    final persen = p.persen;
    final panjang = persen == null
        ? 0.0
        : (persen / _penuhBatang).clamp(0.0, 1.0);
    final warna = persen == null ? null : warnaPemegang(i);
    return Semantics(
      container: true,
      label:
          '${p.nama}: ${teksPersenPecahan(persen)}, perubahan '
          '${teksPerubahanMom(p.perubahanMom)}',
      excludeSemantics: true,
      child: _baris(
        warna: warna,
        nama: Text(
          p.nama,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ZyText.isiTabel,
        ),
        batang: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: panjang,
          child: Container(height: 4, color: warna),
        ),
        persen: teksPersenPecahan(persen),
        mom: teksPerubahanMom(p.perubahanMom),
        gaya: ZyText.isiTabelAngka.copyWith(fontSize: 11),
      ),
    );
  }

  static Widget _baris({
    required Widget nama,
    required String persen,
    required String mom,
    required TextStyle gaya,
    Color? warna,
    Widget? batang,
  }) {
    Widget kanan(String t, double lebar) => SizedBox(
      width: lebar,
      child: Text(
        t,
        textAlign: TextAlign.right,
        maxLines: 1,
        softWrap: false,
        style: gaya,
      ),
    );
    return Row(
      children: [
        Container(width: 9, height: 9, color: warna),
        const SizedBox(width: 6),
        Expanded(child: nama),
        const SizedBox(width: 8),
        SizedBox(width: 110, child: batang),
        kanan(persen, 62),
        kanan(mom, 86),
      ],
    );
  }
}
