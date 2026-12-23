Logika analisa swing murni (tanpa UI).

- `hitung_rr.dart`: R:R dari zona, SL, TP1, TP2 (galat "SL harus di bawah entry").
- `rencana_level.dart`: lima level yang bisa diubah pengguna; `disesuaikan` menentukan tag DISESUAIKAN.
- `kalimat_permintaan.dart`: kalimat yang DISALIN ke clipboard (satu saham, dan satu kalimat antrean untuk banyak saham); `targetSimpanSwing` satu konstanta (Q7).
- `istilah_swing.dart`: hasil, bias, arah tren (`ArahSwing`; `sideways` di sini arah, bukan hasil), sumber argumen, dan label keyakinan 5 tingkat.
- `status_sentuh.dart`: enum `StatusSentuh` (status sentuhan dari tabel `swing_status`; enum kedua selain `FreshnessStatus`, PERLU KEPUTUSAN). Teks tak dikenal menjadi `tidakDikenal` (tampil "-").
- `keputusan_swing.dart`: label "Keputusan" sesudah TP2 atau SL (tabel `swing_keputusan`) dan kalimat alasannya. Dihitung di database; app hanya menampilkan.
- `ringkasan_hasil.dart`: cacah untuk donat; hanya analisa selesai dihitung; ambang n kecil 30 (USULAN).
- `evaluasi_hasil.dart`: aturan penilaian hasil (USULAN), dipakai data contoh saja.
- `umur_analisa.dart`: hari bursa sejak analisa dan pergerakan harga, dari bar harga; juga kalimat rincian status sentuhan dan kalimat harga untuk satu baris status.
- `permintaan.dart`: pesan penolakan dan kapan permintaan dianggap masih menunggu.
- `wilson.dart`: interval Wilson untuk rekam jejak.
