import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/kategori_broker.dart' show ArahKategori;
import '../../core/pemindai/pemindai.dart' show FilterPemindai;
import '../../core/pemindai/sinyal.dart' show LabelSinyal;
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../ihsg/data_pemindai.dart' show barisPemindaiProvider;

/// Penanda Orbit satu saham untuk dipakai di panel lain di desktop (watchlist
/// Detail dan panel Analisa). Isinya sama dengan label di daftar tab Orbit:
/// ▲ Big akumulasi, ▼ Big distribusi (konsisten 7D dan 1M), ↗ sinyal naik,
/// ↘ sinyal turun. Sumbernya satu: angka harian dari server (K3), sama dengan
/// Pemindai dan Orbit. Sinyal NETRAL dan sinyal yang belum terhitung tidak
/// diberi label (Orbit juga begitu).
///
/// Sinyal memakai aturan awal 4o: belum di-backtest, bukan prediksi.
class PenandaOrbit {
  /// Membuat penanda.
  const PenandaOrbit({this.arahBig, this.sinyal});

  /// Tanpa penanda sama sekali.
  static const PenandaOrbit tidakAda = PenandaOrbit();

  /// [ArahKategori.akumulasi] atau [ArahKategori.distribusi]; null bila Big
  /// tidak konsisten atau datanya tidak ada.
  final ArahKategori? arahBig;

  /// [LabelSinyal.naik] atau [LabelSinyal.turun]; null untuk NETRAL dan
  /// sinyal yang belum terhitung.
  final LabelSinyal? sinyal;

  /// Tidak ada satu pun label yang perlu ditampilkan.
  bool get kosong => arahBig == null && sinyal == null;

  @override
  bool operator ==(Object other) =>
      other is PenandaOrbit &&
      other.arahBig == arahBig &&
      other.sinyal == sinyal;

  @override
  int get hashCode => Object.hash(arahBig, sinyal);
}

/// Penanda Orbit untuk [kode]. [PenandaOrbit.tidakAda] selama daftar harian
/// belum terbaca atau kode tidak ada di dalamnya.
final penandaOrbitProvider = Provider.family<PenandaOrbit, String>((ref, kode) {
  final daftar = ref.watch(barisPemindaiProvider).value;
  if (daftar == null) return PenandaOrbit.tidakAda;
  for (final b in daftar) {
    if (b.kode != kode) continue;
    // Aturan Big akum./dist. satu-satunya: filter Pemindai (sama dengan chip
    // "Big akum." dan "Big dist."). Bila keduanya lolos sekaligus (tidak
    // seharusnya), tidak ada yang ditampilkan daripada memilih diam-diam.
    final akum = FilterPemindai.bigAkum.lolos(b);
    final dist = FilterPemindai.bigDist.lolos(b);
    final ArahKategori? arah = akum == dist
        ? null
        : (akum ? ArahKategori.akumulasi : ArahKategori.distribusi);
    final s = b.sinyal;
    final label = s != null && s.terhitung ? s.label : null;
    return PenandaOrbit(
      arahBig: arah,
      sinyal: label == LabelSinyal.naik || label == LabelSinyal.turun
          ? label
          : null,
    );
  }
  return PenandaOrbit.tidakAda;
});

/// Teks lengkap untuk pembaca layar dan tooltip. Kosong bila tak ada penanda.
String teksPenandaOrbit(PenandaOrbit p) => [
  if (p.arahBig == ArahKategori.akumulasi) 'Big akumulasi konsisten 7D dan 1M',
  if (p.arahBig == ArahKategori.distribusi)
    'Big distribusi konsisten 7D dan 1M',
  if (p.sinyal == LabelSinyal.naik)
    'Sinyal naik (aturan awal, belum di-backtest, bukan prediksi)',
  if (p.sinyal == LabelSinyal.turun)
    'Sinyal turun (aturan awal, belum di-backtest, bukan prediksi)',
].join('\n');

Color _warnaArah(ArahKategori a) =>
    a == ArahKategori.akumulasi ? ZyColors.up : ZyColors.down;

Color _warnaSinyal(LabelSinyal l) =>
    l == LabelSinyal.naik ? ZyColors.up : ZyColors.down;

/// Versi ringkas untuk baris sempit: hanya simbol (▲ ▼ ↗ ↘) berwarna, dengan
/// tooltip dan label pembaca layar berisi teks lengkapnya. Memakai lebar tetap
/// [lebar] supaya kolom tidak bergeser; tanpa penanda sel dibiarkan kosong.
/// Ini pengecualian sadar atas aturan d: sel ini adalah penanda (ada atau
/// tidak), bukan nilai, jadi "tidak ada label" (termasuk daftar harian yang
/// belum terbaca) tidak ditulis "-". Angka dan status saham di baris yang sama
/// tetap mengikuti aturan d.
class PenandaOrbitRingkas extends ConsumerWidget {
  /// Membuat penanda ringkas untuk [kode].
  const PenandaOrbitRingkas({
    required this.kode,
    required this.lebar,
    super.key,
  });

  /// Kode saham.
  final String kode;

  /// Lebar sel.
  final double lebar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(penandaOrbitProvider(kode));
    if (p.kosong) return SizedBox(width: lebar);
    const gaya = TextStyle(
      fontSize: 10,
      height: 1.2,
      fontWeight: FontWeight.w700,
    );
    final teks = teksPenandaOrbit(p);
    return Semantics(
      container: true,
      label: teks.replaceAll('\n', ', '),
      excludeSemantics: true,
      child: Tooltip(
        message: teks,
        child: SizedBox(
          width: lebar,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.arahBig != null)
                  Text(
                    p.arahBig!.panah,
                    style: gaya.copyWith(color: _warnaArah(p.arahBig!)),
                  ),
                if (p.sinyal != null)
                  Text(
                    p.sinyal!.simbol,
                    style: gaya.copyWith(color: _warnaSinyal(p.sinyal!)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Versi berlabel teks untuk tempat yang lapang (header panel Analisa):
/// `▲ Big akum.`, `▼ Big dist.`, `↗ Sinyal naik`, `↘ Sinyal turun`. Tanpa
/// penanda tidak menggambar apa pun. Teks dan simbol selalu ikut, jadi warna
/// bukan satu-satunya penanda (aturan f).
class PenandaOrbitLabel extends ConsumerWidget {
  /// Membuat deretan label untuk [kode].
  const PenandaOrbitLabel({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(penandaOrbitProvider(kode));
    if (p.kosong) return const SizedBox.shrink();
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        if (p.arahBig == ArahKategori.akumulasi)
          const _Label(
            '▲ Big akum.',
            'Big akumulasi konsisten 7D dan 1M',
            ZyColors.tagSegarBg,
            ZyColors.tagSegarFg,
          ),
        if (p.arahBig == ArahKategori.distribusi)
          const _Label(
            '▼ Big dist.',
            'Big distribusi konsisten 7D dan 1M',
            ZyColors.tagNegBg,
            ZyColors.tagNegFg,
          ),
        if (p.sinyal == LabelSinyal.naik)
          const _Label(
            '↗ Sinyal naik',
            'Sinyal naik (aturan awal, belum di-backtest, bukan prediksi)',
            ZyColors.tagSegarBg,
            ZyColors.tagSegarFg,
          ),
        if (p.sinyal == LabelSinyal.turun)
          const _Label(
            '↘ Sinyal turun',
            'Sinyal turun (aturan awal, belum di-backtest, bukan prediksi)',
            ZyColors.tagNegBg,
            ZyColors.tagNegFg,
          ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.teks, this.keterangan, this.latar, this.huruf);

  final String teks;
  final String keterangan;
  final Color latar;
  final Color huruf;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: keterangan,
      excludeSemantics: true,
      child: Tooltip(
        message: keterangan,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: latar,
            borderRadius: BorderRadius.circular(2),
          ),
          child: Text(
            teks,
            maxLines: 1,
            style: ZyText.catatan.copyWith(
              color: huruf,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
