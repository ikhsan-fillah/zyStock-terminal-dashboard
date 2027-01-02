# Laporan G11: roda jam ringkasan dan ambang mendekati level

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru, tidak ada kueri baru.

## Selesai

- **JR1, JR2, JR3.** Pilihan 21.45 sampai 23.30, batas tunggu jam + 30 menit (paling lambat 23.59), dan penyusulan lewat tengah malam (U). Pemeriksa latar membaca jam dan ambang sendiri.
- **JR4, JR5.** Roda 180 px dengan karet, berhenti menurut posisi dan kecepatan, getar tiap butir; baru tersimpan saat Simpan. Pekerjaan latar tidak dijadwalkan ulang karena berjalan tiap 15 menit, tidak bergantung jam.
- **JR6.** Teks jam di Pengaturan, Izin notifikasi, dan Ringkasan mengikuti pilihan.
- **JR7, JR9.** Ambang 1% sampai 5% (kunci `seluler.notif.ambang_mendekati`); penggeser dengan kalimat dampak dari data asli; semua tulisan "2% atau kurang" mengikuti ambang.
- **JR8.** Satu fungsi `mendekatiAmbang` dipakai pemeriksa malam, daftar dan petak Analisa, tanda "mendekati level", dan tangga level di Detail.

## Keputusan yang perlu diketahui (U)

- Di ambang 2% hasilnya **persis penanda server**. Ambang lebih longgar menambahkan saham yang jaraknya masuk; lebih ketat hanya menyisakan penanda server yang jaraknya masuk. Dengan begitu hasil tidak bolak-balik antar ambang. Tes membuktikan jarak app sama dengan aturan `sql/012` pada 2%.
- Ringkasan yang tersimpan mencatat ambang saat disusun, jadi judulnya tetap benar walau ambang diubah sesudahnya.
- Ambang bukan 2% membuat tab Analisa membaca harga saham berjalan (data yang sama dengan lembarnya).
- Keterangan kanal notifikasi Android tidak lagi menyebut jam: "Satu notifikasi per hari bursa, sesudah jam ringkasan pilihanmu."

## Tes

- `jam_ambang_test.dart`, `jam_ambang_hp_test.dart`, tambahan di `pemeriksa_malam_test.dart`.
- Tiga tes lama disesuaikan karena teksnya memang berubah (kartu Pengaturan, kanal notifikasi) dan saklar "Mendekati level" kini dicari lewat kunci (barisnya punya dua aksi).
- Seluruh tes HP, core, kebijakan, dan golden HP: 1.030 lulus dan satu gagal (literal warna di topeng roda); sudah diperbaiki, lalu tes kebijakan dan jam/ambang lulus. `flutter analyze` bersih. Seluruh suite dijalankan di akhir G15.

## Beda dari gambar

- Kalimat dampak berbunyi "N dari M saham berjalan masuk." (batasan), bukan "analisa aktif masuk hitungan ini" (gambar 49).

## PERLU DICEK

- Belum dicoba di HP: notifikasi pada jam pilihan, dan penyusulan lewat tengah malam bila HP tertidur.
