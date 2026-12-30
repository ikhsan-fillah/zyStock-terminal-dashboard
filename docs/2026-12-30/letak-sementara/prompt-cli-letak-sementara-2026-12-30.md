# Tanda sementara di candle hari ini, 30 Des 2026

Permintaan Ikhsan 30 Des 2026 09.37 WIB: BUY atau SELL sementara digambar di candle hari yang memunculkannya, yaitu candle hari ini. Kanvas 2b: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg

Mengganti satu butir LB4 di `docs/2026-12-29/buy-sell/`: "Letak tanda sementara di candle titiknya, yaitu hari bursa terakhir, bukan di candle hari ini."

| Nomor | Isi |
|---|---|
| LS-a | Tanda **baru** hari ini (`TandaSiang.baru`), baik masih berlaku maupun sudah gugur, digambar di candle hari ini. BUY di bawah `rendah` hari ini, SELL di atas `tinggi` hari ini. |
| LS-b | Neon tanda sementara ikut ke candle hari ini. Candle titiknya tanpa neon. Gugur tetap tanpa neon. |
| LS-c | Hitungan tidak berubah: titik, harga titik, batas gugur, jarak, riwayat, dan isi kartu tetap dari candle titiknya. Kartu tetap menyebut tanggal dan harga titik. |
| LS-d | Calon tadi malam dan tanda pasti tetap di candle titiknya, termasuk calon lama yang gugur hari ini. |
| LS-e | Sesudah penutupan, tanda baru itu menjadi calon biasa ("BUY 26%") dan digambar di candle dasar atau puncaknya. |
| LS-f | Pembaca layar: "BUY sementara, muncul hari ini. Titik 1.370, 28 Des. Belum punya persen. Buka kartu." |

## Prompt

```
Baca CLAUDE.md, lalu docs/2026-12-30/letak-sementara/prompt-cli-letak-sementara-2026-12-30.md
(aturan LS-a sampai LS-f) dan gambar di folder acuan/ di sebelahnya.

Cabang: fitur/harga-siang-20261229. Periksa git status dulu. Bila ada perubahan kode yang belum
dikomit (berkas baru di docs/ boleh) atau kodenya berbeda dari uraian ini, BERHENTI dan laporkan.
Jangan membuat cabang baru, jangan push, jangan menjalankan SQL.

1. lib/features/detail/buy_sell/lapisan_tanda.dart:
   - Beri DataTanda field opsional untuk tanggal candle tempat tanda digambar. Kosong berarti
     sama dengan `tanggal`. `tanggal` dan `harga` tetap milik titiknya, karena dipakai untuk
     mencari kartu, kunci widget, dan daftar "Tanda sebelumnya".
   - susunTanda mengisi field itu dengan tanggal bar hari ini hanya untuk TandaSiang yang `baru`.
     Tanggal hari ini diterima sebagai parameter, jangan memakai jam komputer. Pemanggil lain di
     tab_buy_sell.dart hanya menyusun daftar dan boleh tidak mengisinya.
   - Di LapisanTanda, tiga tempat memakai tanggal gambar: saringan `tampil`, `jangkar`, dan
     daftar candle untuk _Neon. Karena itu tanda tetap tampil walaupun candle titiknya di luar
     jendela, selama candle hari ini terlihat.
   - Ubah `ucapan` sesuai LS-f untuk tanda baru yang masih berlaku.
2. lib/features/detail/buy_sell/penjelasan_buy_sell.dart: sesudah kalimat "BUY atau SELL bergaris
   putus-putus ..." tambahkan butir "Tanda sementara ada di candle hari ini, hari tandanya
   muncul. Sesudah penutupan, tandanya pindah ke candle dasar atau puncaknya."
3. lib/core/buy_sell/siang.dart tidak diubah.
4. Tes widget: BUY sementara di kolom hari ini dan di bawah low-nya; SELL sementara di atas
   high-nya; neon hanya di kolom hari ini; tanda baru yang gugur di kolom hari ini tanpa neon;
   calon tadi malam dan calon lama yang gugur tidak berpindah; klik tetap membuka kartu
   sementara dengan tanggal dan harga titik yang benar.
5. Perbarui butir LB4 di docs/2026-12-29/buy-sell/ sesuai LS-a dan LS-d. Beri komentar nomor
   LS di kode.
6. Sekali di akhir: dart format, flutter analyze, flutter test. Golden yang berbeda dilihat dulu
   sebelum diperbarui. Bila ada yang gagal, ulangi hanya tes yang gagal.
7. Satu commit: "LS: tanda sementara di candle hari ini". git add per nama berkas, termasuk
   folder docs/2026-12-30/letak-sementara. Tanpa push.

Tutup dengan laporan: selesai, tidak dikerjakan, PERLU DICEK, hasil analyze dan jumlah tes.
```
