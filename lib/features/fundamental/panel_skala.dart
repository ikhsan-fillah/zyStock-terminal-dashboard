import 'package:flutter/material.dart';

import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/fundamental/fundamental_calc.dart';
import '../../core/fundamental/fundamental_format.dart';
import '../../core/fundamental/fundamental_sumber.dart';
import '../../core/fundamental/fundamental_tampilan.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/fundamental_models.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'panel_status_fundamental.dart';

/// Panel skala penanda PER, PBV, ROE, DER. Hanya posisi, tanpa penilaian.
class PanelSkala extends StatelessWidget {
  /// Membuat panel.
  const PanelSkala({
    required this.status,
    required this.snapshot,
    required this.harga,
    super.key,
  });

  /// Status Keystats.
  final FreshnessStatus status;

  /// Keystats terbaru.
  final FundamentalSnapshot? snapshot;

  /// Harga acuan.
  final HargaAcuan? harga;

  @override
  Widget build(BuildContext context) {
    return PanelStatusFundamental(
      judul: 'Valuasi dan profitabilitas',
      status: status,
      kosong: 'Tidak ada penanda yang digambar.',
      builder: (context) {
        final per = hitungPer(harga?.close, snapshot?.epsTtm);
        final pbv = hitungPbv(harga?.close, snapshot?.nilaiBukuPerSaham);
        final r = rentangSkala;
        final s = snapshot;
        final yahoo = s?.perkiraan ?? false;
        // FS3. Di bawah skala yang ikut harga.
        final h = harga;
        String? ket(double? Function(double) hitung) {
          if (h?.waktuSiang == null) return null;
          final tutup = hitung(h!.penutupan!);
          return 'sementara, harga ${jamWib(h.waktuSiang!)}. Penutupan '
              '${tanggalSingkat(h.tanggal)} ${teksRasio(tutup)}';
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s != null)
              Text(
                keteranganSumber(s.source, s.periodeKode, s.capturedAt),
                key: const ValueKey('sumber-skala'),
                style: ZyText.catatan,
              ),
            _Skala(
              'PER (TTM)',
              per,
              teksRasio(per),
              r.per,
              teksRasio,
              perkiraan: yahoo,
              ket: ket((c) => hitungPer(c, s?.epsTtm)),
            ),
            _Skala(
              'PBV',
              pbv,
              teksRasio(pbv),
              r.pbv,
              teksRasio,
              perkiraan: yahoo,
              ket: ket((c) => hitungPbv(c, s?.nilaiBukuPerSaham)),
            ),
            _Skala(
              'ROE (TTM)',
              snapshot?.roeTtm,
              teksPersenPecahan(snapshot?.roeTtm),
              r.roe,
              (v) => v == null ? teksKosong : '${formatInt(v * 100)}%',
              perkiraan: yahoo,
              ket: 'dari laporan, tidak ikut harga',
            ),
            _Skala(
              'DER',
              snapshot?.der,
              teksRasio(snapshot?.der),
              r.der,
              teksRasio,
              perkiraan: yahoo,
            ),
            if (s != null && s.der == null)
              Text(
                'belum pasti: nol atau tidak ada data',
                style: ZyText.catatan.copyWith(color: ZyColors.warn),
              ),
            const Divider(height: 12, color: ZyColors.rowLine),
            _Baris(
              'Dividend yield',
              teksPersenPecahan(hitungYield(harga?.close, s?.dividenTtm)) +
                  (h?.waktuSiang != null &&
                          hitungYield(h!.close, s?.dividenTtm) != null
                      ? ', sementara'
                      : ''),
            ),
            _Baris('Ex-date dividen terakhir', formatTanggal(s?.dividenExDate)),
            const SizedBox(height: 4),
            const Text(
              'Penanda hanya menunjukkan posisi di skala. Tidak ada label '
              'bagus atau mahal, dan tidak ada skor.',
              style: ZyText.catatan,
            ),
            const Text(
              'Rentang tampilan (USULAN), bukan penilaian.',
              style: ZyText.catatan,
            ),
          ],
        );
      },
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.label, this.nilai);

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(child: Text(label, style: ZyText.catatan)),
        Text(nilai, style: ZyText.isiTabelAngka),
      ],
    ),
  );
}

class _Skala extends StatelessWidget {
  const _Skala(
    this.label,
    this.nilai,
    this.teks,
    this.rentang,
    this.teksUjung, {
    this.perkiraan = false,
    this.ket,
  });

  final String? ket;
  final bool perkiraan;
  final String label;
  final double? nilai;
  final String teks;
  final ({double min, double maks}) rentang;
  final String Function(double?) teksUjung;

  @override
  Widget build(BuildContext context) {
    final p = posisiSkala(nilai, rentang);
    final luar = switch (p?.luar) {
      -1 => ' · di bawah rentang',
      1 => ' · di atas rentang',
      _ => '',
    };
    // Tanda hanya untuk angka yang ada; "-" bukan perkiraan.
    final tandai = perkiraan && nilai != null;
    return Semantics(
      container: true,
      label:
          '$label: $teks$luar${tandai ? ' perkiraan' : ''}'
          '${ket == null ? '' : '. $ket'}',
      excludeSemantics: true,
      child: Padding(
        // FS3. Dirapatkan supaya keterangan harga tetap muat.
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(label, style: ZyText.isiTabel),
                if (tandai) ...[
                  const SizedBox(width: 6),
                  const Text('perkiraan', style: ZyText.catatan),
                ],
                const Spacer(),
                Text('$teks$luar', style: ZyText.isiTabelAngka),
              ],
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 10,
              child: LayoutBuilder(
                builder: (context, batas) => Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 4,
                      height: 2,
                      child: Container(color: ZyColors.lineControl),
                    ),
                    if (p != null)
                      Positioned(
                        key: ValueKey('penanda-$label'),
                        left: p.posisi * (batas.maxWidth - 4),
                        top: 0,
                        width: 4,
                        height: 10,
                        child: Container(color: ZyColors.text),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Text(teksUjung(rentang.min), style: ZyText.catatan),
                const Spacer(),
                Text(teksUjung(rentang.maks), style: ZyText.catatan),
              ],
            ),
            if (ket != null) Text(ket!, style: ZyText.catatan),
          ],
        ),
      ),
    );
  }
}
