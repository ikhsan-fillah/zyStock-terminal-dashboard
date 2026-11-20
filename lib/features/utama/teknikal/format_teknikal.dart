import 'dart:ui' show Color;

import '../../../core/format/format_angka.dart';
import '../../../core/format/perubahan.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/teknikal/ringkasan_teknikal.dart';
import '../../../ui/komponen/zy_change_text.dart';
import '../../../ui/tema/zy_colors.dart';
import '../chart/tooltip_chart.dart' show teksPerubahan;

/// Satu nilai teknikal siap tampil: teks utama, arah (▲ ▼ ◆), dan kata
/// penjelas. Dipakai bersama panel Ringkasan teknikal dan tabel Pemindai.
///
/// Data kosong: [teks] "-", arah kosong, warna netral (aturan d). Warna
/// bukan satu-satunya penanda: arah selalu ▲ ▼ ◆ dengan tanda, dan zona RSI
/// selalu berupa kata (aturan f).
class SelTeknikal {
  /// Membuat sel.
  const SelTeknikal({
    required this.teks,
    this.arah = ZyArah.kosong,
    this.kata,
    this.warna = ZyColors.dim,
  });

  /// Sel kosong: "-" netral dengan [kata] opsional (mis. "butuh 50 bar").
  const SelTeknikal.kosong([this.kata])
      : teks = teksKosong,
        arah = ZyArah.kosong,
        warna = ZyColors.dim;

  /// Teks nilai, mis. "▲ +1,25%", "62,3", "1,32×", atau "-".
  final String teks;

  /// Arah terhadap acuan; kosong bila tidak berlaku.
  final ZyArah arah;

  /// Kata atau catatan pendek, mis. "di atas MA20", "jenuh beli".
  final String? kata;

  /// Warna teks nilai.
  final Color warna;

  /// Apakah nilainya kosong ("-").
  bool get kosong => teks == teksKosong;
}

SelTeknikal _persenBerarah(
  double? persen, {
  required String atas,
  required String bawah,
  required String sama,
  required String butuh,
  bool netral = false,
}) {
  final tampil = bulatkanUntukTampil(persen, 2);
  if (tampil == null) return SelTeknikal.kosong(butuh);
  final arah = ZyArah.dari(tampil);
  return SelTeknikal(
    teks: teksPerubahan(arah, tampil),
    arah: arah,
    kata: switch (arah) {
      ZyArah.naik => atas,
      ZyArah.turun => bawah,
      ZyArah.nol || ZyArah.kosong => sama,
    },
    warna: netral ? ZyColors.text : arah.warna,
  );
}

/// Tutup vs MA20: selisih persen, "di atas/di bawah MA20".
SelTeknikal selTutupVsMa20(RingkasanTeknikal? r) => _persenBerarah(
      r?.tutupVsMa20Persen,
      atas: 'di atas MA20',
      bawah: 'di bawah MA20',
      sama: 'sama dengan MA20',
      butuh: 'butuh ${ButuhBar.n20} bar',
    );

/// MA20 vs MA50: selisih persen, "MA20 di atas/di bawah MA50".
SelTeknikal selMa20VsMa50(RingkasanTeknikal? r) => _persenBerarah(
      r?.ma20VsMa50Persen,
      atas: 'MA20 di atas MA50',
      bawah: 'MA20 di bawah MA50',
      sama: 'MA20 sama dengan MA50',
      butuh: 'butuh ${ButuhBar.ma50} bar',
    );

/// RSI 14: angka 1 desimal dan kata zona. Jenuh beli/jual berwarna amber,
/// dan SELALU disertai kata.
SelTeknikal selRsi(RingkasanTeknikal? r) {
  final rsi = r?.rsi14;
  if (rsi == null) return const SelTeknikal.kosong('butuh ${ButuhBar.rsi} bar');
  final zona = zonaRsi(rsi);
  return SelTeknikal(
    teks: formatDesimal(rsi, 1),
    kata: zona.kata,
    warna: zona == ZonaRsi.netral ? ZyColors.text : ZyColors.warn,
  );
}

/// MACD histogram: nilai berarah, dengan garis dan sinyal sebagai catatan.
SelTeknikal selMacd(RingkasanTeknikal? r) {
  final h = bulatkanUntukTampil(r?.macdHistogram, 2);
  if (h == null) return const SelTeknikal.kosong('butuh ${ButuhBar.macd} bar');
  final arah = ZyArah.dari(h);
  final besaran = formatDesimal(h.abs(), 2);
  final garis = formatDesimal(r!.macdGaris, 2);
  final sinyal = formatDesimal(r.macdSinyal, 2);
  return SelTeknikal(
    teks: arah == ZyArah.nol
        ? '${arah.simbol} $besaran'
        : '${arah.simbol} ${arah.tanda}$besaran',
    arah: arah,
    kata: 'garis $garis · sinyal $sinyal',
    warna: arah.warna,
  );
}

/// ATR 14: nilai dalam harga (2 desimal untuk indeks, 1 untuk saham) dan
/// persen dari tutup. Bukan arah, jadi warna netral.
SelTeknikal selAtr(String kode, RingkasanTeknikal? r) {
  final atr = r?.atr14;
  if (atr == null) return const SelTeknikal.kosong('butuh ${ButuhBar.atr} bar');
  final persen = r!.atrPersen;
  return SelTeknikal(
    teks: formatDesimal(atr, isIndeks(kode) ? 2 : 1),
    kata: persen == null ? null : '${formatDesimal(persen, 2)}% dari harga',
    warna: ZyColors.text,
  );
}

/// Volume vs rata-rata 20 bar: kelipatan ("1,32×") dengan ▲ ▼ ◆ terhadap 1
/// dan kata. Volume tinggi bukan "baik" atau "buruk", jadi warna netral.
SelTeknikal selVolume(RingkasanTeknikal? r) {
  final rasio = bulatkanUntukTampil(r?.volumeRasio, 2);
  if (rasio == null) return const SelTeknikal.kosong('butuh ${ButuhBar.n20} bar');
  final arah = ZyArah.dari(rasio - 1);
  return SelTeknikal(
    teks: '${formatDesimal(rasio, 2)}×',
    arah: arah,
    kata: switch (arah) {
      ZyArah.naik => '${arah.simbol} di atas rata² 20 bar',
      ZyArah.turun => '${arah.simbol} di bawah rata² 20 bar',
      ZyArah.nol || ZyArah.kosong => '${ZyArah.nol.simbol} sama dengan rata² 20 bar',
    },
    warna: ZyColors.text,
  );
}

/// Support / Resist 20 bar: "terendah / tertinggi".
SelTeknikal selSupportResist(String kode, RingkasanTeknikal? r) {
  final s = r?.support20;
  final t = r?.resist20;
  if (s == null || t == null) {
    return const SelTeknikal.kosong('butuh ${ButuhBar.n20} bar');
  }
  return SelTeknikal(
    teks: '${formatHargaKode(kode, s)} / ${formatHargaKode(kode, t)}',
    kata: 'terendah / tertinggi',
    warna: ZyColors.text,
  );
}
