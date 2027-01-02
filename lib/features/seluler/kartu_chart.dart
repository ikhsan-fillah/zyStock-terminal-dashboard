/// Kartu chart Detail (artboard 3) dan potongan yang dipakai layar penuh:
/// baris OHLC dan tombol indikator.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/chart/rentang_chart.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/seluler/detail_saham.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../data/repositories/providers_chat_hp.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/chart/data_chart.dart';
import 'data_detail.dart';
import 'data_jenuh_hp.dart';
import '../../core/idx/kode_saham.dart';
import 'grafik_candle.dart';
import 'tanda_chart.dart';
import 'komponen_ihsg.dart';
import 'tombol_tanya_hp.dart';

/// Tinggi chart di kartu; bidang di bawah harga menambah tinggi, jadi bidang
/// harga tidak menyusut.
double tinggiChartKartu(KonfigChart k) =>
    262 + (k.volume ? 60 : 0) + (k.macd ? 82 : 0) + (k.rsi ? 70 : 0);

/// MC3. Rentang di kartu Detail.
const List<(String, int)> rentangKartuHp = [
  ('30H', 30),
  ('60H', 60),
  ('90H', 90),
  ('120H', 120),
];

/// MC1. Delapan tombol indikator, sama di kartu dan chart penuh.
List<(String, bool, KonfigChart)> tombolIndikatorHp(KonfigChart k) => [
  ('MA20', k.ma20, k.salin(ma20: !k.ma20)),
  ('MA50', k.ma50, k.salin(ma50: !k.ma50)),
  ('Bollinger', k.bollinger, k.salin(bollinger: !k.bollinger)),
  ('S/R', k.sr, k.salin(sr: !k.sr)),
  ('Fibo', k.fibo, k.salin(fibo: !k.fibo)),
  ('Volume', k.volume, k.salin(volume: !k.volume)),
  ('Stoch RSI', k.rsi, k.salin(rsi: !k.rsi)),
  ('MACD', k.macd, k.salin(macd: !k.macd)),
];

/// "Entry 8.400 sampai 8.600" (label di chart hanya "Entry"), atau null bila
/// analisa tidak punya zona entry.
String? teksZonaEntry(SwingDetail? s) {
  final bawah = s?.analisa.zonaBawah, atas = s?.analisa.zonaAtas;
  if (bawah == null || atas == null) return null;
  return 'Entry ${teksHarga(bawah)} sampai ${teksHarga(atas)}';
}

/// Angka bar yang ditunjuk (garis silang), atau bar terakhir yang terlihat.
class OhlcDetail extends ConsumerWidget {
  /// Membuat baris. [tegak] menyusun satu angka per baris (layar penuh).
  const OhlcDetail(
    this.data, {
    this.tegak = false,
    this.penuh = false,
    super.key,
  });

  /// Memakai jendela chart penuh.
  final bool penuh;

  /// Bar saham.
  final DataChart data;

  /// Satu angka per baris.
  final bool tegak;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (data.kosong) return const SizedBox.shrink();
    final silang =
        ref.watch(susurDetailProvider) ??
        ref.watch(silangDetailProvider); // SC2
    final geser = ref
        .watch(penuh ? jendelaPenuhProvider : jendelaDetailProvider)
        .jepit(data.jumlah)
        .geser;
    final i = (silang ?? data.jumlah - 1 - geser).clamp(0, data.jumlah - 1);
    final b = data.bar[i];
    String harga(double? v) => formatHargaKode(data.kode, v);
    final tanggal =
        '${namaHariSingkat(b.tradeDate)} ${b.tradeDate.day} '
        '${namaBulanSingkat(b.tradeDate.month)}';
    final gaya = HurufSeluler.isi(
      13,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks2,
    );
    final isi = [
      Text(tanggal, style: gaya),
      Text('B ${harga(b.open)}', style: gaya),
      Text('T ${harga(b.high)}', style: gaya),
      Text('R ${harga(b.low)}', style: gaya),
      // MC9: harga bar hari ini belum penutupan.
      Text(
        '${data.adaHariIni && i == data.jumlah - 1 ? 'H' : 'C'} '
        '${harga(b.close)}',
        style: gaya,
      ),
      Text('Vol ${teksVolumeLot(b.volume)}', style: gaya),
      TeksPerubahan(persen: data.perubahanPersen(i), ukuran: 13),
    ];
    return tegak
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: isi)
        : Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: isi,
          );
  }
}

/// Tombol pil nyala atau mati.
class TombolIndikator extends StatelessWidget {
  /// Membuat tombol.
  const TombolIndikator({
    required this.label,
    required this.nyala,
    required this.onTekan,
    super.key,
  });

  /// Nama indikator.
  final String label;

  /// Apakah menyala.
  final bool nyala;

  /// Membalik.
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    toggled: nyala,
    label: label,
    excludeSemantics: true,
    onTap: onTekan,
    child: Material(
      color: nyala ? WarnaSeluler.lavender : WarnaSeluler.permukaan2,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTekan,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: BentukSeluler.sentuhMinimum,
            minWidth: BentukSeluler.sentuhMinimum,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              // Dikecilkan seperlunya supaya "Bollinger" tidak patah.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: HurufSeluler.isi(
                    15,
                    berat: FontWeight.w800,
                    warna: nyala ? WarnaSeluler.dasar : WarnaSeluler.teks2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Contoh garis di legenda: utuh (MA20) atau putus-putus (MA50).
class _Legenda extends StatelessWidget {
  const _Legenda({required this.teks, required this.warna, this.putus = false});

  final String teks;
  final Color warna;
  final bool putus;

  @override
  Widget build(BuildContext context) {
    Widget potong(double lebar) => Container(
      width: lebar,
      height: 3,
      margin: EdgeInsets.only(right: putus ? 3 : 0),
      color: warna,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (putus) ...[potong(7), potong(7)] else potong(18),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            teks,
            style: HurufSeluler.isi(13, berat: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Kartu chart candle di tab Detail.
class KartuChart extends ConsumerWidget {
  /// Membuat kartu.
  const KartuChart({
    required this.hasil,
    required this.label,
    required this.onPenuh,
    this.swing,
    this.jenuh,
    this.gagalMuatLagi = false,
    this.memuatLagi = false,
    this.onCoba,
    super.key,
  });

  /// Bar dan indikator.
  final DataDetail hasil;

  /// Ringkasan untuk pembaca layar.
  final String label;

  /// Membuka layar penuh.
  final VoidCallback onPenuh;

  /// Analisa swing untuk garis level.
  final SwingDetail? swing;

  /// HJ3. Kondisi jenuh bawah untuk garis support.
  final RingkasJenuhHp? jenuh;

  /// Bar lama gagal dimuat (data lama tetap tampil).
  final bool gagalMuatLagi;

  /// Bar lama sedang dimuat.
  final bool memuatLagi;

  /// Mencoba memuat lagi.
  final VoidCallback? onCoba;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = hasil.data;
    final konfig = ref.watch(konfigDetailProvider);
    final jendela = ref.watch(jendelaDetailProvider).jepit(data.jumlah);
    final lebar = jendela.lebar;
    final garis = jenuhChartHp(jenuh, [for (final b in data.bar) b.tradeDate]);
    final support = jenuh?.kondisi == null ? null : jenuh?.support;
    var supportKeluar = false;
    if (support != null && !data.kosong) {
      // Rentang sumbu tidak bergantung ukuran kanvas.
      final sumbu = sceneCandle(
        data: data,
        konfig: konfig,
        jendela: jendela,
        ukuran: const Size(320, 262),
        analisa: swing?.analisa,
      ).petaHarga;
      supportKeluar = support < sumbu.terendah || support > sumbu.tertinggi;
    }
    void atur(KonfigChart k) => ref.read(konfigDetailProvider.notifier).atur(k);
    final adaChat = ref.watch(chatHpTersediaProvider).value ?? false;
    void tanya() => unawaited(bukaChatHp(context, data.kode));
    final tombol = tombolIndikatorHp(konfig);
    final kolom = teksBesar(context) ? 2 : 4;
    final catatan = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    double? ujung(List<double?> d) => d.isEmpty ? null : d.last;
    final zona = teksZonaEntry(swing);

    return KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Candle harian, '
                    '${data.jumlah < lebar ? data.jumlah : lebar} bar',
                    // Berkeping "Tanya": ukuran artboard 36 agar muat.
                    style: HurufSeluler.isi(
                      adaChat ? 15 : 17,
                      berat: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              if (adaChat && !teksBesar(context)) ...[
                KepingTanyaChart(onTekan: tanya),
                const SizedBox(width: 8),
              ],
              TombolBulat(
                ikon: JenisIkon.perbesar,
                latar: WarnaSeluler.permukaan2,
                label: 'Chart layar penuh',
                onTekan: onPenuh,
              ),
            ],
          ),
          if (adaChat && teksBesar(context)) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: KepingTanyaChart(onTekan: tanya),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              for (final (i, (nama, banyak)) in rentangKartuHp.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: TombolIndikator(
                    label: nama,
                    nyala: jendela.lebar == banyak && jendela.geser == 0,
                    onTekan: () => ref
                        .read(jendelaDetailProvider.notifier)
                        .atur(JendelaChart(lebar: banyak)),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          OhlcDetail(data),
          const SizedBox(height: 8),
          SizedBox(
            height: tinggiChartKartu(konfig),
            child: GrafikCandle(
              hasil: hasil,
              label: label,
              swing: swing,
              jenuh: garis,
              susur: true, // SC1
            ),
          ),
          StripTandaHp(data), // MT6
          if (memuatLagi) Text('Memuat bar lebih lama…', style: catatan),
          if (gagalMuatLagi) ...[
            Text('Bar lebih lama gagal dimuat.', style: catatan),
            if (onCoba != null)
              TombolPil(
                label: 'Coba lagi',
                ikon: JenisIkon.ulang,
                onTekan: onCoba,
              ),
          ],
          if (konfig.ma20 ||
              konfig.ma50 ||
              zona != null ||
              support != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                if (konfig.ma20)
                  _Legenda(
                    teks:
                        'MA20 ${formatHargaKode(data.kode, ujung(data.ma20))}',
                    warna: WarnaSeluler.lavender,
                  ),
                if (konfig.ma50)
                  _Legenda(
                    teks:
                        'MA50 ${formatHargaKode(data.kode, ujung(data.ma50))}',
                    warna: WarnaSeluler.teks, // TT4
                    putus: true,
                  ),
                if (support != null)
                  _Legenda(
                    teks:
                        'Support ${formatHargaKode(data.kode, support)}'
                        '${supportKeluar ? ' (di luar chart)' : ''}',
                    warna: WarnaSeluler.teks,
                  ),
                if (zona != null)
                  Text(
                    zona,
                    style: HurufSeluler.isi(13, berat: FontWeight.w700),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, batas) {
              final l = (batas.maxWidth - 8 * (kolom - 1)) / kolom;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (nama, nyala, baru) in tombol)
                    SizedBox(
                      width: l,
                      child: TombolIndikator(
                        label: nama,
                        nyala: nyala,
                        onTekan: () => atur(baru),
                      ),
                    ),
                ],
              );
            },
          ),
          // BT4: indeks tanpa tanda.
          if (!isIndeks(data.kode)) ...[
            const SizedBox(height: 12),
            const PilihanTandaHp(),
          ],
        ],
      ),
    );
  }
}
