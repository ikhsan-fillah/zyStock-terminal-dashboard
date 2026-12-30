/// Semua warna zyStock. SATU-SATUNYA tempat nilai hex boleh ada
/// (docs/fase1/prompt-fase1-build.md Lampiran C.1).
library;

import 'package:flutter/painting.dart';

import '../../core/chart/nada_histogram.dart';

/// Palet zyStock. Semua anggota statis dan konstan.
abstract final class ZyColors {
  // Latar dan garis.
  /// Latar jendela dan kolom input.
  static const Color bg0 = Color(0xFF0A0E13);

  /// Bar atas, tab, bar status.
  static const Color bg1 = Color(0xFF0D1319);

  /// Latar panel.
  static const Color panel = Color(0xFF10161D);

  /// Baris terpilih dan tombol aktif.
  static const Color rowSel = Color(0xFF17212C);

  /// Garis panel.
  static const Color line = Color(0xFF222C38);

  /// Garis kontrol (tombol, input).
  static const Color lineControl = Color(0xFF2C3846);

  /// Garis grid chart.
  static const Color gridLine = Color(0xFF1A232E);

  /// Garis pemisah antarbaris tabel.
  static const Color rowLine = Color(0xFF18212B);

  // Teks.
  /// Teks utama.
  static const Color text = Color(0xFFDCE4EE);

  /// Teks terang sekunder.
  static const Color textBright = Color(0xFFB9C5D3);

  /// Teks redup.
  static const Color dim = Color(0xFF93A1B3);

  /// Teks paling redup (catatan, sumber).
  static const Color mute = Color(0xFF7D8B9E);

  // Desain desktop 28 Des (DD10). USULAN: nama token.
  /// Teks tab yang tidak dipilih.
  static const Color tabPasif = Color(0xFFA9B6C6);

  /// Teks tab yang dipilih.
  static const Color tabAktif = Color(0xFFFFFFFF);

  /// Kotak di dalam panel swing.
  static const Color kotakDalam = Color(0xFF0B1117);

  /// Garis tombol "Analisa naik tinggi".
  static const Color naikTinggiGaris = Color(0xFF6A5A9E);

  /// Latar baris status analisa yang menuntut keputusan (kanvas 07).
  static const Color statusSwingLatar = Color(0xFF1C1A12);

  /// Latar baris "TERSIMPAN".
  static const Color suksesLatar = Color(0xFF0F2119);

  /// Garis baris "TERSIMPAN".
  static const Color suksesGaris = Color(0xFF1F4A35);

  // Semantik.
  /// Naik.
  static const Color up = Color(0xFF3DD68C);

  /// Pita "Keadaan per hari" tab BUY SELL (ukuran 08).
  static const Color pitaPudar = Color(0xFF2E9E78);
  static const Color pitaDimainkan = Color(0xFF4C82C4);

  /// Turun.
  static const Color down = Color(0xFFFF6B6B);

  /// Peringatan, sebagian, MA20.
  static const Color warn = Color(0xFFF2B544);

  /// Aksen, MA50, fokus keyboard.
  static const Color accent = Color(0xFF5AAEFF);

  /// ML dan RSI.
  static const Color ml = Color(0xFFB49CFF);

  /// TP2 (hijau muda) di donat swing.
  static const Color tp2 = Color(0xFFA8F0CF);

  /// Garis support (S/R pivot) di chart Detail.
  static const Color supportSr = Color(0xFF4FD1C5);

  /// Garis resistance (S/R pivot) di chart Detail.
  static const Color resistSr = Color(0xFFFF9F7A);

  /// Level Fibonacci kunci (38,2% dan 61,8%).
  static const Color fiboKunci = Color(0xFFE6C15A);

  /// Level Fibonacci lain.
  static const Color fiboBiasa = Color(0xFFB59B4A);

  // Tag: pasangan latar dan teks.
  /// Tag segar: latar.
  static const Color tagSegarBg = Color(0xFF10281D);

  /// Tag segar: teks.
  static const Color tagSegarFg = Color(0xFF3DD68C);

  /// Tag sebagian: latar.
  static const Color tagSebagianBg = Color(0xFF3A2B0E);

  /// Tag sebagian: teks.
  static const Color tagSebagianFg = Color(0xFFF2B544);

  /// Tag basi/negatif: latar.
  static const Color tagNegBg = Color(0xFF3A1717);

  /// Tag basi/negatif: teks.
  static const Color tagNegFg = Color(0xFFFF8A8A);

  /// Tag kosong/info: latar.
  static const Color tagInfoBg = Color(0xFF1B2430);

  /// Tag kosong/info: teks.
  static const Color tagInfoFg = Color(0xFF93A1B3);

  /// Tag ML: latar.
  static const Color tagMlBg = Color(0xFF1E1A33);

  /// Tag ML: teks.
  static const Color tagMlFg = Color(0xFFB49CFF);

  /// Tag teknikal: latar.
  static const Color tagTeknikalBg = Color(0xFF16283D);

  /// Tag teknikal: teks.
  static const Color tagTeknikalFg = Color(0xFF5AAEFF);

  /// JB10. Latar tag "Berbalik" (jenuh bawah).
  static const Color jenuhBerbalikBg = Color(0xFF10263D);

  // Kotak "Batal bila".
  /// Latar kotak "Batal bila" (merah gelap).
  static const Color batalBg = Color(0xFF160D0F);

  /// Garis kotak "Batal bila".
  static const Color batalGaris = Color(0xFF4A2024);

  /// Teks isi kotak "Batal bila".
  static const Color batalTeks = Color(0xFFE3C4C6);

  // Peringatan jujur.
  /// Kotak peringatan jujur: latar.
  static const Color warnBoxBg = Color(0xFF2A2410);

  /// Kotak peringatan jujur: garis.
  static const Color warnBoxLine = Color(0xFF4A3D14);

  /// Kotak peringatan jujur: teks.
  static const Color warnBoxText = Color(0xFFE6D3A0);

  // Batang volume/histogram redup.
  /// Batang naik redup.
  static const Color volUp = Color(0xFF2A7A56);

  /// Batang turun redup.
  static const Color volDown = Color(0xFF8F4343);

  // Stoch RSI dan MACD seperti TradingView (30 Des 2026). WI10: rona garis
  // dari gambar Ikhsan yang dicerahkan (USULAN), warna batang hasil ukur.
  /// WI1. Garis %K.
  static const Color stochK = Color(0xFF2E9B57);

  /// WI1. Garis %D.
  static const Color stochD = Color(0xFFDB3030);

  /// WI2. Garis MACD.
  static const Color macdGaris = Color(0xFF2F6FED);

  /// WI2. Garis sinyal.
  static const Color macdSinyal = Color(0xFFDB3030);

  /// WI1, WI2. Tebal %K dan garis MACD.
  static const double tebalGarisUtama = 1.8;

  /// WI1, WI2. Tebal %D dan garis sinyal.
  static const double tebalGarisKedua = 1.3;

  /// WI3. Batang di atas nol, membesar.
  static const Color histNaikKuat = Color(0xFF206559);

  /// WI3. Batang di atas nol, mengecil.
  static const Color histNaikPudar = Color(0xFF65827D);

  /// WI3. Batang di bawah nol, membesar.
  static const Color histTurunKuat = Color(0xFF8F3838);

  /// WI3. Batang di bawah nol, mengecil.
  static const Color histTurunPudar = Color(0xFF8D7576);

  /// WI3. Warna batang untuk satu nada.
  static Color histogram(NadaHistogram nada) => switch (nada) {
    NadaHistogram.naikKuat => histNaikKuat,
    NadaHistogram.naikPudar => histNaikPudar,
    NadaHistogram.turunKuat => histTurunKuat,
    NadaHistogram.turunPudar => histTurunPudar,
  };

  /// WI6. Garis batas 80 dan 20.
  static const Color garisBatasStoch = Color(0xFF787B86);

  /// WI6. Pita 20 sampai 80.
  static const Color pitaStoch = Color(0xFF151D28);

  /// DD50. Batang "tetap" di strip IHSG.
  static const Color batangTetap = Color(0xFF4A5B70);

  // Panel statistik Berita (kanvas Berita).
  /// Segmen netral pada bar sentimen per saham.
  static const Color beritaNetral = Color(0xFF6E7F95);

  /// Batang berita per hari (selain hari terbaru).
  static const Color beritaBatang = Color(0xFF3B4B5E);

  // Broker flow (USULAN, docs/fase2 implementasi-tab-broker 5.5).
  /// Garis kelompok Big.
  static const Color flowBig = accent;

  /// Garis kelompok Ritel.
  static const Color flowRitel = warn;

  /// Palet garis broker, urut. Dipakai indeks bebas terkecil.
  static const List<Color> flowPalet = [
    Color(0xFF4FD1C5),
    Color(0xFFB49CFF),
    Color(0xFFFF7AB6),
    Color(0xFFA3E635),
    Color(0xFFE5E7EB),
    Color(0xFFC08457),
    Color(0xFF9CA3AF),
    Color(0xFFD946EF),
  ];

  // Fundamental (kanvas Detail 25 Nov, USULAN).
  /// Batang pendapatan.
  static const Color fundPendapatan = beritaNetral;

  /// Batang laba bersih.
  static const Color fundLaba = accent;

  /// Batang rugi (angkanya juga bertanda minus).
  static const Color fundRugi = down;

  /// Warna irisan pemegang saham, berputar.
  static const List<Color> donatPemegang = [accent, supportSr, ml, warn];

  /// Irisan "Publik lainnya".
  static const Color donatSisa = beritaBatang;

  /// Bayangan menu yang menutupi isi (pemilih saham): hitam 55%. USULAN.
  static const Color bayanganMenu = Color(0x8C000000);

  // Tab Orbit (kanvas 3D, 1c).
  /// Latar kanvas Orbit.
  static const Color orbitLatar = Color(0xFF05080C);

  /// Pusat gradien radial latar Orbit.
  static const Color orbitLatarTengah = Color(0xFF0E1722);

  /// Panel kaca gelap yang melayang di atas kanvas Orbit (rgba 12,18,26,.82).
  static const Color orbitKaca = Color(0xD10C121A);

  /// Warna cincin sektor (11 sektor IDX-IC, urut A sampai K). Bukan warna naik
  /// atau turun: cincin tipis hanya penanda gugus, nama sektor selalu ada.
  static const List<Color> sektorOrbit = [
    Color(0xFFF2994A),
    Color(0xFFD4B483),
    Color(0xFF8FA3BF),
    Color(0xFF9BD36B),
    Color(0xFFE58BC2),
    Color(0xFF56CCF2),
    Color(0xFF5AAEFF),
    Color(0xFFB49CFF),
    Color(0xFF4FD1C5),
    Color(0xFFF2C94C),
    Color(0xFFC77DFF),
    Color(0xFF93A1B3),
  ];

  // Logo (konsep K13 "Z yang naik", PUTUSAN Ikhsan 6 Des 2026).
  /// Latar logo zyStock (lavender).
  static const Color logoLatar = Color(0xFFB8B2FF);

  /// Goresan huruf Z dan panah pada logo zyStock.
  static const Color logoGaris = Color(0xFF0E1220);

  // Chat Claude (CH18, artboard 8c).
  /// Border gradasi kotak chat, dari kiri atas ke kanan bawah.
  static const List<Color> chatBingkai = [
    Color(0xFFF0A6FF),
    Color(0xFFC26BFF),
    Color(0xFF9A7BFF),
  ];

  /// Letak warna [chatBingkai].
  static const List<double> chatBingkaiLetak = [0, 0.45, 1];

  /// Cahaya kotak chat (#C26BFF 42%).
  static const Color chatCahaya = Color(0x6BC26BFF);

  /// Badan kotak chat.
  static const Color chatBadan = Color(0xFF1C2636);

  /// Kepala kotak chat, gradasi kiri ke kanan, dan garis bawahnya.
  static const List<Color> chatKepala = [Color(0xFF46287A), Color(0xFF2E2458)];
  static const Color chatKepalaGaris = Color(0xFF8A55D6);

  /// Tombol bulat: siap, dan ikonnya.
  static const Color chatTombol = Color(0xFFC27BFF);
  static const Color chatTombolIkon = Color(0xFF120D24);

  /// Latar baris data dan kolom tulis.
  static const Color chatJalur = Color(0xFF161F2D);

  /// Garis pemisah di dalam kotak.
  static const Color chatGaris = Color(0xFF33415A);

  /// Teks redup di dalam kotak.
  static const Color chatTeksRedup = Color(0xFFB3BFCE);

  /// Teks paling redup di dalam kotak.
  static const Color chatTeksPudar = Color(0xFFA3B0C1);

  /// Sorot tombol ikon dan baris riwayat.
  static const Color chatSorotTombol = Color(0xFF34415A);
  static const Color chatSorotBaris = Color(0xFF2C394E);

  /// Gelembung pertanyaan pengguna.
  static const Color chatPenggunaLatar = Color(0xFF3A3063);
  static const Color chatPenggunaGaris = Color(0xFF6A59AB);

  /// Teks ungu muda (menunggu jawaban, lencana "menjawab").
  static const Color chatUngu = Color(0xFFCDBEFF);
  static const Color chatUnguLatar = Color(0xFF2A2148);

  /// Tombol "Tanya" di kepala panel (artboard 8).
  static const Color chatTanyaLatar = Color(0xFF1E1A33);
  static const Color chatTanyaGaris = Color(0xFF5B4B94);

  /// Tombol saran pertanyaan.
  static const Color chatSaranLatar = Color(0xFF253145);
  static const Color chatSaranGaris = Color(0xFF43536B);

  /// Garis kolom tulis; [chatTombol] dipakai saat siap kirim.
  static const Color chatKolomGaris = Color(0xFF4A5B74);

  /// Tombol kirim.
  static const Color chatKirim = Color(0xFFC99BFF);
  static const Color chatKirimIkon = Color(0xFF170A2B);

  /// Garis tombol hentikan.
  static const Color chatHentiGaris = Color(0xFF6A2A2E);

  /// Garis pemisah "data diperbarui".
  static const Color chatPemisahGaris = Color(0xFF24405C);

  /// Kotak "Cek dulu".
  static const Color chatCekLatar = Color(0xFF1D1709);
  static const Color chatCekGaris = Color(0xFF4A3812);

  /// Konfirmasi hapus.
  static const Color chatHapusLatar = Color(0xFF2B1A20);
  static const Color chatHapusGaris = Color(0xFF6B4048);
  static const Color chatHapusTombolTeks = Color(0xFF2A0D10);

  /// Lencana "1 jawaban".
  static const Color chatLencanaTeks = Color(0xFF06121F);
}
