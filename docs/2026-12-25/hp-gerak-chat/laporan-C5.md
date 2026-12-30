# Laporan C5 — gambar di chat HP

27 Des 2026. Cabang `fitur/chat-hp-20261227` (belum di-push). Syarat terpenuhi: `sql/027_chat_hp_gambar.sql` disetujui dan diterapkan Ikhsan 27 Des 2026, diperiksa dengan kueri baca-saja.

## Selesai

- HP: tombol gambar di kotak tulis, lembar "Lampirkan gambar" (Galeri, Kamera), satu gambar per pesan, peringatan selalu tampil di sampingnya, sakelar "Sertakan data ..." mati bawaannya (CG1, CG3).
- Gambar diolah `olahGambarChat` yang sudah ada; hanya hasil olahan yang diunggah (CG2).
- Unggah dulu, baru baris pesan. Gagal: kartu "Gambar gagal terkirim" dengan "Kirim ulang" dan "Ubah dulu". Unggahan bisa dihentikan (CG4).
- Laptop: unduh, periksa, simpan ke riwayat laptop, hapus dari bucket, baru claude. Gagal: `gagal` dengan alasan "gambar tidak terbaca di laptop" (CG5).
- Jawaban dari gambar bertag "Dari gambar" dan "Tidak dicek dengan data app" (CG6).
- Salinan gambar disimpan di HP per akun; ikut terhapus bersama chat atau pertanyaannya, dan saat keluar akun. Salinan milik chat yang terhapus otomatis 30 hari dipangkas saat daftar chat terbaca. Tidak ada: "Gambar tidak ada di HP ini" (CG7).
- Berkas di bucket dihapus saat pertanyaan batal, gagal, kedaluwarsa, atau dihapus; saat app dibuka, berkas sendiri yang lebih tua dari 1 hari dibuang (CG8).
- `.storage` hanya boleh di `chat_hp_repository.dart` dan hanya bucket `chat-hp-gambar`, dijaga tes kebijakan (CG9).
- Paket baru: `image_picker` 1.2.4. Tidak ada izin baru di manifest proyek.

Berkas baru: `lib/data/seluler/sumber_gambar_hp.dart`, `test/features/seluler/chat_hp_gambar_test.dart`. Penyedia `pengolahGambarChatProvider` dipindah ke `olah_gambar_chat.dart` supaya kode HP tidak ikut menarik paket desktop. Ikon baru: gambar dan kamera.

## Tes

- Semua kasus di daftar tahap C5: batal memilih, bukan gambar, terlalu besar, unggah gagal lalu kirim ulang, gambar yang tertinggal saat app dimatikan sistem, laptop menghapus dari bucket, sisa berkas lebih dari 1 hari, sakelar mati dan hidup, berkas hilang di HP. Ditambah: batalkan unggahan, "Ubah dulu", keyboard terbuka dan teks 200% di 360x740.
- Tangkapan layar dibandingkan dengan acuan 41.
- `flutter analyze` bersih.

## Tidak dikerjakan

- Belum dicoba di HP sungguhan dengan Supabase. Unggah, unduh, hapus, dan daftar berkas di Storage sungguhan belum pernah dijalankan dari kode ini; di tes semuanya tiruan.
- Kamera dan Galeri sungguhan belum dicoba (termasuk `retrieveLostData`).

## Beda dari gambar

- "Mengunggah gambar" tanpa persen: pustakanya tidak memberi kemajuan (CG4).
- Chat tentang pasar (tanpa kode saham) menulis "Sertakan data app" (USULAN).
- Lembar pilih sumber memakai lembar bawah app yang sudah ada (ada pegangannya).

## PERLU DICEK

- Bila Android mematikan app selama kamera terbuka, app dibuka lagi di layar utama. Gambarnya terpasang begitu chat dibuka; tulisan yang sempat diketik tidak kembali.
- "Kirim ulang" untuk pertanyaan bergambar yang gagal memakai salinan di HP, karena berkas di server sudah dihapus. Bila salinannya tidak ada, app meminta gambarnya dilampirkan lagi.
- Gagal unduh di laptop karena jaringan sesaat juga berakhir `gagal` (sesuai CG5); pemakai harus menekan "Kirim ulang".
