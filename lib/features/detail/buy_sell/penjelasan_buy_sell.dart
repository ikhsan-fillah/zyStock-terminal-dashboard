/// IN4. Panel penjelasan tab BUY SELL. Kalimat dan angka disalin dari
/// `docs/2026-12-29/buy-sell/ukuran/05`, `05g`, `05i` sampai `05m`.
library;

import 'package:flutter/material.dart';

import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';

enum TabPenjelasan {
  cara('Cara membacanya'),
  asal('Dari mana peluangnya'),
  uji('Hasil uji'),
  arti('Arti tiap label');

  const TabPenjelasan(this.label);

  final String label;
}

class PenjelasanBuySell extends StatefulWidget {
  const PenjelasanBuySell({
    required this.terkuat,
    this.siang = false,
    super.key,
  });

  /// Hari ini masih harga siang: kartu ketiga menambah dua butir (acuan 05).
  final bool siang;

  /// Saham terkuat tidak punya "Dari mana peluangnya" (IN4).
  final bool terkuat;

  @override
  State<PenjelasanBuySell> createState() => _PenjelasanState();
}

class _PenjelasanState extends State<PenjelasanBuySell> {
  TabPenjelasan _tab = TabPenjelasan.cara;

  @override
  Widget build(BuildContext context) {
    final tab = widget.terkuat && _tab == TabPenjelasan.asal
        ? TabPenjelasan.cara
        : _tab;
    return Container(
      decoration: BoxDecoration(
        color: ZyColors.panel,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: ZyColors.line)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Wrap(
              spacing: 22,
              children: [
                for (final t in TabPenjelasan.values)
                  if (!widget.terkuat || t != TabPenjelasan.asal)
                    ZyFocusable(
                      key: Key('bs-jelas-${t.name}'),
                      selected: t == tab,
                      radius: 0,
                      onTap: () => setState(() => _tab = t),
                      builder: (context, hover, _) => Container(
                        height: 36,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: t == tab
                                  ? ZyColors.accent
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        // Tanpa `alignment`: di dalam Wrap itu membuat
                        // tombol melebar satu baris penuh.
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            t.label,
                            style: ZyText.isiTabel.copyWith(
                              fontWeight: t == tab ? FontWeight.w600 : null,
                              color: t == tab ? ZyColors.text : ZyColors.dim,
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: switch (tab) {
              TabPenjelasan.cara =>
                widget.terkuat ? _caraTerkuat() : _caraTitik(widget.siang),
              TabPenjelasan.asal => _asal(),
              TabPenjelasan.uji => widget.terkuat ? _ujiTerkuat() : _ujiTitik(),
              TabPenjelasan.arti => _arti(),
            },
          ),
        ],
      ),
    );
  }
}

const TextStyle _isi = ZyText.isiTabel;

/// Gaya tag di judul kartu (acuan 05, 05g, 08).
enum _Tag { beli, jual, beliPersen, jualPersen, netral }

Widget _tag(String teks, _Tag gaya) {
  final (warna, latar, garis) = switch (gaya) {
    _Tag.beli => (ZyColors.bg0, ZyColors.up, null),
    _Tag.jual => (ZyColors.bg0, ZyColors.tagNegFg, null),
    _Tag.beliPersen => (ZyColors.up, ZyColors.tagSegarBg, ZyColors.up),
    _Tag.jualPersen => (
      ZyColors.tagNegFg,
      ZyColors.tagNegBg,
      ZyColors.tagNegFg,
    ),
    _Tag.netral => (ZyColors.text, Colors.transparent, ZyColors.dim),
  };
  return Container(
    height: 16,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: latar,
      borderRadius: BorderRadius.circular(2),
      border: garis == null ? null : Border.all(color: garis),
    ),
    child: Center(
      widthFactor: 1,
      child: Text(
        teks,
        style: _isi.copyWith(
          fontSize: 10,
          height: 1,
          fontWeight: FontWeight.w600,
          color: warna,
        ),
      ),
    ),
  );
}

Widget _kartu(List<Widget> judul, List<String> butir) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  decoration: BoxDecoration(
    border: Border.all(color: ZyColors.line),
    borderRadius: BorderRadius.circular(3),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(spacing: 7, children: judul),
      for (final (i, b) in butir.indexed)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 8 : 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 17, child: Text('•', style: _isi)),
              Expanded(
                child: Text(
                  b,
                  style: _isi.copyWith(color: ZyColors.textBright),
                ),
              ),
            ],
          ),
        ),
    ],
  ),
);

Widget _tigaKartu(List<Widget> anak) => IntrinsicHeight(
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, a) in anak.indexed) ...[
        if (i > 0) const SizedBox(width: 12),
        Expanded(child: a),
      ],
    ],
  ),
);

Widget _judulKartu(String teks) =>
    Text(teks, style: _isi.copyWith(fontWeight: FontWeight.w600));

Widget _caraTitik(bool siang) => _tigaKartu([
  _kartu(
    [_tag('▲ BUY', _Tag.beli), _tag('▼ SELL', _Tag.jual)],
    [
      'Titik terendah atau tertinggi dari 10 hari sebelum sampai 10 hari '
          'sesudahnya.',
      'Letaknya tepat, tetapi baru pasti 10 hari bursa kemudian. Klik '
          'tandanya untuk melihat harga saat itu.',
      'BUY muncul lagi sebelum SELL kalau dasar barunya lebih rendah. SELL '
          'muncul lagi kalau puncak barunya lebih tinggi.',
    ],
  ),
  _kartu(
    [_tag('▲ BUY 75%', _Tag.beliPersen), _tag('▼ SELL 75%', _Tag.jualPersen)],
    [
      'Calon dasar atau puncak yang belum genap 10 hari.',
      'Persennya adalah peluang calon itu tetap menjadi dasar atau puncak, '
          'dihitung dari riwayat saham itu sendiri.',
      'Klik tandanya untuk melihat angka gabungan, potensi awal, dan '
          'perubahannya per hari.',
      'Tekan dan tahan untuk melihat rentangnya. Lepas untuk menutup.',
      'Calon hilang kalau harga menembusnya.',
    ],
  ),
  _kartu(
    [_judulKartu('Yang dipakai untuk memutuskan')],
    [
      'Lihat calonnya, bukan tanda penuh di masa lalu.',
      'Bandingkan potensi awal dengan potensi sekarang.',
      'Tiga centang di Keadaan sekarang memeriksa StochRSI, candle, dan MACD.',
      if (siang) ...[
        'BUY atau SELL bergaris putus-putus tanpa isi berarti sementara: dari '
            'harga siang, belum punya persen, dan bisa gugur sebelum bursa '
            'tutup.',
        // LS-a, LS-e.
        'Tanda sementara ada di candle hari ini, hari tandanya muncul. '
            'Sesudah penutupan, tandanya pindah ke candle dasar atau puncaknya.',
        'Lilin tanpa isi adalah hari ini yang belum selesai.',
      ],
    ],
  ),
]);

Widget _caraTerkuat() => _tigaKartu([
  _kartu(
    [_tag('▲ BUY', _Tag.beli)],
    [
      'Tren naik: harga di atas MA50, MA50 di atas MA200, dan MA50 menanjak.',
      'Saham terkuat: kenaikan 60 harinya termasuk 20% teratas saham likuid.',
      'Pemicunya salah satu: menembus titik tertinggi 20 hari dengan volume, '
          'volume bangun, atau %K memotong naik lagi saat uptrend masih hidup.',
    ],
  ),
  _kartu(
    [_tag('▼ SELL', _Tag.jual)],
    [
      'StochRSI %K memotong %D ke bawah dari 80 ke atas.',
      'Harga sudah naik jauh, minimal 10% di atas MA20.',
      'Candle merah, atau badannya di bawah 50% dengan ekor di atas. Candle '
          'hijau penuh menahan SELL sampai 3 hari.',
    ],
  ),
  _kartu(
    [_tag('Tren patah', _Tag.netral)],
    [
      'Harga tutup di bawah titik terendah 10 hari sebelumnya.',
      'Ini akhir dari satu BUY, digambar sebagai ujung bidang biru.',
    ],
  ),
]);

/// Tabel sederhana: kolom pertama lebih lebar, sisanya rata kanan.
Widget _tabel(List<List<String>> baris, {List<int>? lebar}) => Table(
  columnWidths: {
    for (final (i, w) in (lebar ?? const [2]).indexed)
      i: FlexColumnWidth(w.toDouble()),
  },
  children: [
    for (final (r, b) in baris.indexed)
      TableRow(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        children: [
          for (final (i, sel) in b.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              child: Text(
                sel,
                textAlign: i == 0 ? TextAlign.left : TextAlign.right,
                style: r == 0 ? ZyText.keterangan : _isi,
              ),
            ),
        ],
      ),
  ],
);

Widget _catatan(String t) => Padding(
  padding: const EdgeInsets.only(top: 8),
  child: Text(t, style: ZyText.catatan),
);

const _jarakPeluang = [
  ['1 hari', '26%', '42%', '54%', '67%', '79%', '89%'],
  ['2 hari', '29%', '44%', '60%', '73%', '83%', '91%'],
  ['3 hari', '31%', '49%', '62%', '75%', '84%', '94%'],
  ['5 hari', '30%', '57%', '73%', '81%', '91%', '97%'],
  ['7 hari', '44%', '65%', '83%', '93%', '97%', '99%'],
  ['9 hari', '62%', '88%', '97%', '99%', '100%', '100%'],
];

Widget _asal() => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(
      child: _tabel(
        [
          const [
            'Calon dasar sudah bertahan',
            'Jarak harga sampai 0,5',
            '0,5–1',
            '1–1,5',
            '1,5–2',
            '2–3',
            'di atas 3',
          ],
          ..._jarakPeluang,
        ],
        lebar: const [2, 2, 1, 1, 1, 1, 1],
      ),
    ),
    const SizedBox(width: 24),
    const Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            'Angka di tanda adalah angka saham itu: tabel gabungan ini digeser '
            'menurut rekam jejaknya sendiri. Klik tanda untuk melihat angka '
            'gabungannya.',
            style: _isi,
          ),
          Text(
            'Pada uji 2023–2026 angka per saham sedikit kurang tepat daripada '
            'gabungan (galat 0,1605 dibanding 0,1590), jadi bandingkan '
            'keduanya.',
            style: _isi,
          ),
          Text(
            'Jarak dihitung dari calon ke harga tutup, dalam kelipatan gerak '
            'harian rata-rata (ATR 14). Angkanya dari 2010–2022, lalu dicek ke '
            '2023–2026: calon dengan peluang 85% benar 87%, dan calon dengan '
            'peluang 56% benar 55%.',
            style: _isi,
          ),
          Text(
            'Rentang menunjukkan peluang yang sama di kondisi pasar yang '
            'berbeda. Di 2023–2026, 88% kuartal jatuh di dalam rentang itu.',
            style: _isi,
          ),
          Text(
            'Makin tinggi peluangnya, makin jauh harga sudah naik dari dasar. '
            'StochRSI, candle, dan MACD hanya menambah 1–3 poin.',
            style: _isi,
          ),
        ],
      ),
    ),
  ],
);

Widget _ujiTitik() => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    _tabel(const [
      [
        'BUY dan SELL saat potensi mencapai 90%',
        'Untung 2010–2022',
        'Rata-rata 2010–2022',
        'Untung 2023–2026',
        'Rata-rata 2023–2026',
      ],
      ['Saham tenang', '34%', '−1,0%', '28%', '−1,7%'],
      ['Semua saham ramai', '35%', '−0,2%', '33%', '−0,4%'],
      ['Saham terkuat', '35%', '+1,5%', '35%', '+1,1%'],
      ['Sedang dimainkan', '38%', '+1,2%', '34%', '+1,1%'],
      ['Dimainkan dan terkuat', '39%', '+3,8%', '35%', '+1,8%'],
    ]),
    _catatan(
      'Beli dan jual di harga buka esok harinya, setelah biaya. Baris terakhir '
      'terdiri dari 464 dan 292 transaksi, dengan rentang 95% +0,9% sampai '
      '+6,6% dan −1,0% sampai +4,5%. Periode kedua belum pasti untung.',
    ),
    const SizedBox(height: 12),
    _tabel(const [
      [
        'Candle hari itu, sempat naik minimal 2%',
        'Besoknya 2010–2022',
        '5 hari 2010–2022',
        'Besoknya 2023–2026',
        '5 hari 2023–2026',
      ],
      ['Dimainkan, candle penuh', '+0,6%', '+1,2%', '+1,0%', '+1,6%'],
      ['Dimainkan, garis atas di atas 50%', '+0,2%', '+1,1%', '+0,2%', '+0,2%'],
      ['Tenang, candle penuh', '0,0%', '−0,2%', '−0,4%', '−0,9%'],
      ['Tenang, garis atas di atas 50%', '+0,2%', '+0,5%', '+0,1%', '+0,1%'],
    ]),
    _catatan(
      'Candle penuh menandakan lanjut hanya di saham yang dimainkan. Saham '
      'tenang bergerak di bawah 3% sehari.',
    ),
  ],
);

Widget _ujiTerkuat() => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    _tabel(const [
      [
        'Rata-rata per BUY setelah biaya',
        '2010–2022',
        'Rentang 95%',
        '2023–2026',
        'Rentang 95%',
      ],
      [
        'Versi sebelumnya',
        '+1,2%',
        '−0,7% sampai +3,6%',
        '−0,8%',
        '−4,2% sampai +2,2%',
      ],
      [
        'Versi ini, keluar saat tren patah',
        '+3,8%',
        '+0,8% sampai +7,2%',
        '+2,3%',
        '−4,3% sampai +8,9%',
      ],
      [
        'Versi ini, separuh keluar saat SELL',
        '+2,3%',
        '+0,4% sampai +4,2%',
        '+1,3%',
        '−3,2% sampai +5,9%',
      ],
      [
        'Versi ini, semua keluar saat SELL',
        '+0,5%',
        '−0,4% sampai +1,5%',
        '−0,3%',
        '−2,2% sampai +1,6%',
      ],
      [
        'Beli di hari acak, syarat saham sama',
        '+2,8%',
        '+0,4% sampai +5,6%',
        '+0,3%',
        '−4,7% sampai +5,4%',
      ],
    ]),
    _catatan(
      'Dari 759 BUY di 2010–2022 hanya 36% yang untung, dan 30% dari 342 BUY '
      'di 2023–2026. Rata-ratanya positif karena beberapa kenaikan yang sangat '
      'besar. Tanpa lima untung terbesar, 2023–2026 menjadi rugi 2,0% per BUY, '
      'jadi keuntungannya belum terbukti.',
    ),
  ],
);

Widget _arti() => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    _tabel(
      const [
        [
          'Label',
          'Syarat',
          '2010–2022 naik / turun 10%',
          '2023–2026 naik / turun 10%',
        ],
        [
          'Dekat support',
          'Harga 0–3% di atas titik terendah 20 hari.',
          '26% / 27%',
          '29% / 33%',
        ],
        ['Jenuh', 'StochRSI %K di bawah 20.', '28% / 27%', '30% / 34%'],
        [
          'K berbalik',
          '%K memotong %D ke atas setelah berada di bawah 20.',
          '27% / 28%',
          '32% / 34%',
        ],
        [
          'Jebol palsu',
          'Support 20 hari jebol, lalu candle hijau menutup di atasnya lagi dalam 1–5 hari.',
          '22% / 30%',
          '28% / 35%',
        ],
        [
          'Divergensi',
          'Harga membuat titik terendah baru, tetapi histogram MACD tidak ikut lebih rendah.',
          '28% / 29%',
          '30% / 35%',
        ],
        [
          'Puncak',
          'Harga sempat 15% di atas MA20 dan mencetak titik tertinggi 20 hari, lalu tutup di bawah titik terendah kemarin.',
          '47% / 39%',
          '48% / 50%',
        ],
        [
          'K turun',
          '%K memotong %D ke bawah setelah berada di atas 80.',
          '29% / 26%',
          '31% / 34%',
        ],
        [
          'Jebol support',
          'Harga tutup di bawah titik terendah 20 hari.',
          '29% / 29%',
          '32% / 34%',
        ],
        [
          'Saham ramai lain',
          'Pembanding, tanpa label apa pun.',
          '28% / 27%',
          '32% / 34%',
        ],
      ],
      lebar: const [2, 7, 2, 2],
    ),
    _catatan(
      'Peluang harga sempat naik atau turun 10% dalam 3 minggu setelah label '
      'muncul. Hampir semua label hasilnya mirip saham lain, jadi awalnya mati '
      'dan hanya keterangan.',
    ),
  ],
);
