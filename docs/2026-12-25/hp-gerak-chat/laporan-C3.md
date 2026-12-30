# Laporan C3 — layar chat dan tombol Tanya di HP

27 Des 2026. Cabang `fitur/chat-hp-20261227` (belum di-push).

## Selesai

- Tombol "Tanya" 72 px di kanan dock (DK2, DK3, DK4) dengan keadaan Tanya, Proses (cincin berputar 1,6 detik), dan Siap. Hanya tampil bila fitur chat tersedia (CP3).
- Keping "Tanya" di kepala kartu chart tab Detail.
- Layar `/chat` di luar kerangka tab, tanpa dock: keadaan kosong dengan tiga pertanyaan contoh, gelembung pertanyaan, penanda HP, Laptop, Claude, kartu keadaan, jawaban, keping konteks, kotak tulis, "Bukan saran investasi".
- CP13: daftar dibaca tiap 2 detik hanya selama ada pertanyaan yang belum berakhir dan app terlihat. Di latar berhenti; saat dibuka lagi dibaca sekali.
- CP14 sampai CP17: semua baris tabel, batal mengembalikan teks, hentikan, kirim ulang (baris baru dulu), ketuk dua kali mengirim sekali, teks tetap di kotak sampai diterima server.
- CP18 sampai CP20: kalimat utama, baris tiga kolom, angka bertanda "?", keterangan penutupan, Salin.
- CP21, CP22: konteks menurut tab, id jawaban terakhir yang dibuka disimpan di HP (`seluler.chatDibaca`).
- Daftar tidak meloncat saat pengguna membaca ke atas. Teks 200% di 360x740 dengan papan ketik tidak meluap.
- Data chat di memori dibuang saat keluar akun.

Berkas baru: `lib/core/chat_hp/tampilan_chat_hp.dart`, `lib/features/seluler/{data_chat_hp,isi_chat_hp,layar_chat_hp,tombol_tanya_hp}.dart`. Ikon baru: obrolan, obrolanSiap, sarankan, turun.

## Tes

- `test/core/chat_hp/tampilan_chat_hp_test.dart` dan `test/features/seluler/chat_hp_seluler_test.dart`.
- Tangkapan layar tiap keadaan dibandingkan dengan acuan 36 sampai 39. Golden yang sudah ada tidak berubah.
- `flutter analyze` bersih; `flutter test` penuh 4.318 lulus.

## Tidak dikerjakan

- Riwayat chat dan hapus chat (C4). Tombol riwayat disembunyikan.
- Lampiran gambar (C5, menunggu SQL 027). Tombol gambar disembunyikan.
- Menu busur (B1).
- Belum dicoba di HP sungguhan dengan laptop dan Supabase. Semua pengujian memakai repositori contoh.

## Beda dari gambar

- Saat Proses atau Siap, tombol Tanya membuka chat yang sedang dijawab atau yang jawabannya belum dibuka, bukan konteks tab (USULAN).
- Keping konteks berputar saham terpilih, IHSG, Umum seperti artboard; tidak ada daftar pilihan saham.
- Baris angka mengikuti CP18: nama tebal sampai koma pertama. Butir tanpa koma tebal seluruhnya (contoh "Volume dibanding rata-rata 20 hari").
- Teks sistem besar: judul layar chat dibatasi 1,3 kali, judul kosong 1,2 kali; keping "Tanya" pindah ke bawah judul kartu chart.
- Judul kartu chart 15 px (bukan 17) bila keping "Tanya" tampil, sesuai artboard 36.
- "Salin" memberi pesan bawah "Jawaban disalin" (USULAN). Judul kartu gagal "Claude tidak menjawab" (USULAN).

## PERLU DICEK

- "Laptop belum menjawab" dihitung dari jam server dibanding jam HP. Bila jam HP meleset, kartu muncul terlalu cepat atau lambat.
- Saklar di desktop masih berlabel "Terima permintaan analisa dari HP" padahal sejak C2 juga menyalakan chat. Teks di HP (CP14) menyebut "Terima permintaan dari HP". Label desktop belum diubah.
