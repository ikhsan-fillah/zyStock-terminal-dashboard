/// "Fundamental · ringkas" (D7, tab Fundamental di Detail): enam KPI, batang 6
/// kuartal, dan perubahan laba setahun. Rumus sama dengan halaman penuh.
library;

import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/fundamental/fundamental_sumber.dart';
import '../../core/fundamental/fundamental_tampilan.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/fundamental_models.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'data_fundamental.dart';
import 'panel_kpi.dart';
import 'panel_kuartal.dart';
import 'ringkas_bersama.dart';

/// Banyak kuartal di widget ringkas.
const int kuartalRingkas = 6;

/// Teks perubahan laba setahun, mis.
/// "Laba Q3 2026 vs Q3 2025: ▲ +12,34%".
String teksYoy(List<KuartalLaba> kuartal) {
  final y = yoyLaba({for (final q in kuartal) q.periodeKode: q.labaBersih});
  if (y == null) return 'Laba setahun: $teksKosong';
  final p = y.perubahan;
  final nilai = p == null
      ? teksKosong
      : '${p > 0 ? '▲' : (p < 0 ? '▼' : '◆')} ${formatPersen(p * 100, 2)}';
  final perkiraan =
      p != null &&
      kuartal.any(
        (q) =>
            q.perkiraan &&
            (q.periodeKode == y.terbaru || q.periodeKode == y.banding),
      );
  return 'Laba ${labelKuartal(y.terbaru)} vs ${labelKuartal(y.banding)}: '
      '$nilai${y.bandingRugi ? ' (pembanding rugi)' : ''}'
      '${perkiraan ? ' (perkiraan)' : ''}';
}

/// Widget ringkas fundamental.
class RingkasFundamental extends StatelessWidget {
  /// Membuat widget.
  const RingkasFundamental({super.key});

  static const String _judul = 'Fundamental · ringkas';

  @override
  Widget build(BuildContext context) {
    return MuatRingkas(
      judul: _judul,
      builder: (context, kode, t, harga) => _isi(kode, t, harga),
    );
  }

  Widget _isi(String kode, TampilanFundamental t, HargaAcuan? harga) {
    final status = t.keystats;
    final tanpa =
        status == FreshnessStatus.kosong || status == FreshnessStatus.dimatikan;
    final s = tanpa ? null : t.data.snapshot;
    final semua = tanpa ? const <KuartalLaba>[] : t.data.kuartal;
    final enam = semua.length > kuartalRingkas
        ? semua.sublist(semua.length - kuartalRingkas)
        : semua;
    final isi = LayoutBuilder(
      builder: (context, batas) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: batas.maxWidth < 800 ? 270 : 400,
            child: _Kpi(
              susunKpi(s, harga),
              tanpa: tanpa,
              harga: harga,
              snapshot: s,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: enam.isEmpty
                ? Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: ZyColors.lineControl),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      status == FreshnessStatus.dimatikan
                          ? 'Fundamental dimatikan. Ditulis -, bukan 0.'
                          : 'Belum ada laporan kuartalan untuk $kode. Tidak ada '
                                'batang yang digambar dan tidak ada angka '
                                'pengisi.',
                      textAlign: TextAlign.center,
                      style: ZyText.catatan,
                    ),
                  )
                : _Batang(enam, semua),
          ),
        ],
      ),
    );
    return ZyPanel(
      judul: _judul,
      judulKustom: JudulPanelKode(_judul, labelKode(kode)),
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (s != null) ...[
            Text(
              'TTM ${s.periodeLabel ?? s.periodeKode}',
              style: ZyText.catatan,
            ),
            const SizedBox(width: 8),
          ],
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
}

class _Kpi extends StatelessWidget {
  const _Kpi(
    this.kpi, {
    required this.tanpa,
    required this.harga,
    required this.snapshot,
  });

  final List<Kpi> kpi;
  final FundamentalSnapshot? snapshot;
  final bool tanpa;
  final HargaAcuan? harga;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var baris = 0; baris < 3; baris++)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var k = 0; k < 2; k++)
                  Expanded(
                    // Kanvas 06e: tiap angka di selnya sendiri.
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 6, 6, 4),
                      decoration: BoxDecoration(
                        border: Border(
                          right: k == 0
                              ? const BorderSide(color: ZyColors.rowLine)
                              : BorderSide.none,
                          bottom: const BorderSide(color: ZyColors.rowLine),
                        ),
                      ),
                      child: _kotak(kpi[baris * 2 + k]),
                    ),
                  ),
              ],
            ),
          ),
        if (!tanpa && (harga?.basi ?? false))
          const Align(
            alignment: Alignment.centerLeft,
            child: ZyTag(ZyTagVarian.basi, label: 'HARGA BASI'),
          ),
        if (snapshot != null)
          Text(
            keteranganSumber(
              snapshot!.source,
              snapshot!.periodeKode,
              snapshot!.capturedAt,
            ),
            key: const ValueKey('sumber-ringkas'),
            style: ZyText.catatan,
          ),
        Text(
          tanpa || harga == null
              ? 'Rasio harga: $teksKosong'
              : 'dihitung dari penutupan ${formatTanggal(harga!.tanggal)}',
          style: ZyText.catatan,
        ),
      ],
    );
  }

  Widget _kotak(Kpi k) => Semantics(
    container: true,
    label: '${k.label}: ${k.nilai}${k.perkiraan ? ' perkiraan' : ''}. ${k.ket}',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(k.label, style: ZyText.catatan),
        Text(
          k.nilai,
          key: ValueKey('ringkas-${k.label}'),
          maxLines: 1,
          softWrap: false,
          style: ZyText.hargaBesar.copyWith(fontSize: 22),
        ),
        if (k.perkiraan) tagPerkiraan,
        Text(
          k.ket,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: ZyText.catatan,
        ),
      ],
    ),
  );
}

class _Batang extends StatelessWidget {
  const _Batang(this.enam, this.semua);

  final List<KuartalLaba> enam;

  /// Semua kuartal, untuk pembanding setahun.
  final List<KuartalLaba> semua;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '■ abu: pendapatan · ■ biru: laba bersih · ■ merah: rugi (−)',
          style: ZyText.catatan,
        ),
        Expanded(
          child: Semantics(
            container: true,
            label: enam.map(ringkasanKuartal).join('. '),
            child: CustomPaint(
              key: const ValueKey('batang-ringkas'),
              size: Size.infinite,
              painter: PainterKuartal(enam, denganMargin: false),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          keteranganSumberKuartal(enam),
          key: const ValueKey('sumber-batang'),
          style: ZyText.catatan,
        ),
        Text(
          teksYoy(semua),
          key: const ValueKey('yoy-laba'),
          style: ZyText.isiTabelAngka,
        ),
      ],
    );
  }
}
