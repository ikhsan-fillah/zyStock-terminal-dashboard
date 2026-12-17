/// Rentang tampilan chart. Murni Dart.
library;

/// Rentang tampilan: jumlah bar terakhir yang digambar. Data yang dimuat dan
/// indikator yang dihitung memakai SEMUA bar; rentang hanya memotong gambar.
enum RentangChart {
  /// 60 hari bursa (artboard).
  h60(60, '60H'),

  /// 90 hari bursa (artboard).
  h90(90, '90H'),

  /// 120 hari bursa (artboard).
  h120(120, '120H'),

  /// 1 tahun, 250 bar (hari bursa). PUTUSAN: disetujui Ikhsan di P8.
  y1(250, '1Y');

  const RentangChart(this.jumlahBar, this.label);

  /// Jumlah bar terakhir yang digambar.
  final int jumlahBar;

  /// Label tombol.
  final String label;

  /// Jendela (awal, jumlah) untuk deret sepanjang [total] bar. Bila bar lebih
  /// sedikit dari rentang, seluruhnya dipakai.
  ({int awal, int jumlah}) jendela(int total) {
    final n = total < jumlahBar ? total : jumlahBar;
    return (awal: total - n, jumlah: n);
  }
}

/// Indikator yang bisa dinyalakan. Bollinger disiapkan tetapi disembunyikan di
/// Utama; Detail (P11) menampilkannya.
class KonfigChart {
  /// Membuat konfigurasi. Bawaan: MA20, MA50, Volume, RSI, MACD hidup.
  const KonfigChart({
    this.ma20 = true,
    this.ma50 = true,
    this.volume = true,
    this.rsi = true,
    this.macd = true,
    this.bollinger = false,
    this.sr = false,
    this.fibo = false,
    this.gap = false,
  });

  /// Garis MA20.
  final bool ma20;

  /// Garis MA50.
  final bool ma50;

  /// Area volume.
  final bool volume;

  /// Area RSI 14.
  final bool rsi;

  /// Area MACD 12/26/9.
  final bool macd;

  /// Pita Bollinger (20, 2). Tidak ada tombolnya di Utama.
  final bool bollinger;

  /// Garis support dan resist dari pivot (N3). Hanya di Detail.
  final bool sr;

  /// Fibonacci retracement otomatis (N3). Hanya di Detail.
  final bool fibo;

  /// Zona gap harga yang belum tertutup (v3b, PUTUSAN Ikhsan 17 Des 2026).
  /// Hanya di Detail.
  final bool gap;

  /// Salinan dengan nilai yang diubah.
  KonfigChart salin({
    bool? ma20,
    bool? ma50,
    bool? volume,
    bool? rsi,
    bool? macd,
    bool? bollinger,
    bool? sr,
    bool? fibo,
    bool? gap,
  }) => KonfigChart(
    ma20: ma20 ?? this.ma20,
    ma50: ma50 ?? this.ma50,
    volume: volume ?? this.volume,
    rsi: rsi ?? this.rsi,
    macd: macd ?? this.macd,
    bollinger: bollinger ?? this.bollinger,
    sr: sr ?? this.sr,
    fibo: fibo ?? this.fibo,
    gap: gap ?? this.gap,
  );

  @override
  bool operator ==(Object other) =>
      other is KonfigChart &&
      other.ma20 == ma20 &&
      other.ma50 == ma50 &&
      other.volume == volume &&
      other.rsi == rsi &&
      other.macd == macd &&
      other.bollinger == bollinger &&
      other.sr == sr &&
      other.fibo == fibo &&
      other.gap == gap;

  @override
  int get hashCode =>
      Object.hash(ma20, ma50, volume, rsi, macd, bollinger, sr, fibo, gap);
}
