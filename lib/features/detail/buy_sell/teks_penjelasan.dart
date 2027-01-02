/// Teks dan angka penjelasan tanda BUY SELL (IN4), dipakai desktop dan HP
/// (MJ1). Tanpa tema.
library;

const List<String> butirTitikBalik = [
  'Titik terendah atau tertinggi dari 10 hari sebelum sampai 10 hari '
      'sesudahnya.',
  'Letaknya tepat, tetapi baru pasti 10 hari bursa kemudian. Klik '
      'tandanya untuk melihat harga saat itu.',
  'BUY muncul lagi sebelum SELL kalau dasar barunya lebih rendah. SELL '
      'muncul lagi kalau puncak barunya lebih tinggi.',
];

const List<String> butirCalon = [
  'Calon dasar atau puncak yang belum genap 10 hari.',
  'Persennya adalah peluang calon itu tetap menjadi dasar atau puncak, '
      'dihitung dari riwayat saham itu sendiri.',
  'Klik tandanya untuk melihat angka gabungan, potensi awal, dan '
      'perubahannya per hari.',
  'Tekan dan tahan untuk melihat rentangnya. Lepas untuk menutup.',
  'Calon hilang kalau harga menembusnya.',
];

/// [siang] menambah butir tanda sementara.
List<String> butirPutusan(bool siang) => [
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
];

const List<String> butirTerkuatBuy = [
  'Tren naik: harga di atas MA50, MA50 di atas MA200, dan MA50 menanjak.',
  'Saham terkuat: kenaikan 60 harinya termasuk 20% teratas saham likuid.',
  'Pemicunya salah satu: menembus titik tertinggi 20 hari dengan volume, '
      'volume bangun, atau %K memotong naik lagi saat uptrend masih hidup.',
];

const List<String> butirTerkuatSell = [
  'StochRSI %K memotong %D ke bawah dari 80 ke atas.',
  'Harga sudah naik jauh, minimal 10% di atas MA20.',
  'Candle merah, atau badannya di bawah 50% dengan ekor di atas. Candle '
      'hijau penuh menahan SELL sampai 3 hari.',
];

const List<String> butirTrenPatah = [
  'Harga tutup di bawah titik terendah 10 hari sebelumnya.',
  'Ini akhir dari satu BUY, digambar sebagai ujung bidang biru.',
];

const List<String> paragrafAsal = [
  'Angka di tanda adalah angka saham itu: tabel gabungan ini digeser '
      'menurut rekam jejaknya sendiri. Klik tanda untuk melihat angka '
      'gabungannya.',
  'Pada uji 2023–2026 angka per saham sedikit kurang tepat daripada '
      'gabungan (galat 0,1605 dibanding 0,1590), jadi bandingkan '
      'keduanya.',
  'Jarak dihitung dari calon ke harga tutup, dalam kelipatan gerak '
      'harian rata-rata (ATR 14). Angkanya dari 2010–2022, lalu dicek ke '
      '2023–2026: calon dengan peluang 85% benar 87%, dan calon dengan '
      'peluang 56% benar 55%.',
  'Rentang menunjukkan peluang yang sama di kondisi pasar yang '
      'berbeda. Di 2023–2026, 88% kuartal jatuh di dalam rentang itu.',
  'Makin tinggi peluangnya, makin jauh harga sudah naik dari dasar. '
      'StochRSI, candle, dan MACD hanya menambah 1–3 poin.',
];

const List<List<String>> tabelUjiPotensi = [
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
];

const String catatanUjiPotensi =
    'Beli dan jual di harga buka esok harinya, setelah biaya. Baris terakhir '
    'terdiri dari 464 dan 292 transaksi, dengan rentang 95% +0,9% sampai '
    '+6,6% dan −1,0% sampai +4,5%. Periode kedua belum pasti untung.';

const List<List<String>> tabelUjiCandle = [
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
];

const String catatanUjiCandle =
    'Candle penuh menandakan lanjut hanya di saham yang dimainkan. Saham '
    'tenang bergerak di bawah 3% sehari.';

const List<List<String>> tabelUjiTerkuat = [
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
];

const String catatanUjiTerkuat =
    'Dari 759 BUY di 2010–2022 hanya 36% yang untung, dan 30% dari 342 BUY '
    'di 2023–2026. Rata-ratanya positif karena beberapa kenaikan yang sangat '
    'besar. Tanpa lima untung terbesar, 2023–2026 menjadi rugi 2,0% per BUY, '
    'jadi keuntungannya belum terbukti.';

const List<List<String>> tabelArtiLabel = [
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
];

const String catatanArtiLabel =
    'Peluang harga sempat naik atau turun 10% dalam 3 minggu setelah label '
    'muncul. Hampir semua label hasilnya mirip saham lain, jadi awalnya mati '
    'dan hanya keterangan.';
