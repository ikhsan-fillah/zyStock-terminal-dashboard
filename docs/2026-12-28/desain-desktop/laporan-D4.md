# Laporan D4: Arti label (DD44 sampai DD48, DD35)

Dikerjakan 28 Des 2026. Acuan `04-arti-label`, `04b-arti-status-data`, `04c-arti-angka`.

## Selesai

- Teks Arti label di satu berkas `lib/core/saham/arti_label.dart` (DD46). Tes membacanya terhadap `ukuran/04*.md`, sama persis; entri "BUY dan SELL" dilewati (DD45).
- Panel 440 px (DD44): tiga tab, isi digulir, tinggi paling banyak sampai bar status. Ditutup dengan ×, Esc, atau tombol "Arti label".
- Tombol "Arti label" di ujung kanan baris tab.
- DD35: di Detail hanya Perhatian yang membuka Arti label; di Analisa swing, Berita, dan Fundamental semua sel membukanya pada entri itu; sel yang sama menutup; sel yang dibuka berlatar `rowSel`.
- DD47: tiap "Lihat di" membuka halaman dan sub tabnya.
- DD48: kalimat keterbatasan ada dan diuji.
- Gambar: `hasil/D4/`.

## Tabel cocok

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Judul, × , baris tab | ukuran 04 | dibaca dari `kotak-uji.json`, toleransi 1 px | sama |
| Entri Label saham (6) | y79 sampai y953,6 | sama | sama |
| Entri Status data (7) | 04b | sama | sama |
| Entri Angka (5) | 04c | sama | sama |
| Tombol Arti label | x1331,3 y41 96,7×34 | kanan 1428, y41, tinggi 34 | sama (toleransi lebar 1,5 px) |
| Teks, warna tag, huruf | ukuran 04, 04b, 04c | sama | sama |
| Letak panel di halaman saham | tepat di bawah kepala (y76) | y132, di bawah bar saham | **beda**, lihat PERLU DICEK 1 |

## Tidak dikerjakan

- "Buka penjelasan angka" di Jurnal (DD47): tombolnya belum ada di app. Dikerjakan bersama Jurnal di D11.
- Entri "BUY dan SELL": paket BUY SELL.

## PERLU DICEK

1. **DD44 bertentangan dengan DD35.** Panel yang mulai di y76 menutupi sel Perhatian dan Analisa swing, sehingga "menekan sel yang sama menutupnya" tidak bisa dilakukan. Saya mulai di bawah bar saham pada halaman saham (USULAN). IHSG, Belajar teknikal, dan Orbit tetap y76.
2. "Lihat di" menutup panel supaya tempat tujuannya terlihat (USULAN). DD44 hanya menyebut ×, Esc, dan tombol.
3. Entri Status data dan Lot tidak punya "Lihat di", mengikuti kanvas, walau DD47 menulis "tiap entri".
4. Warna tag ENTRY di Arti label mengikuti kanvas (biru). Bar saham memakai warna status sentuh yang sudah ada.
5. Latar tombol "Arti label" saat panel terbuka tidak digambar kanvas; dipakai `rowSel` (USULAN).
6. Tombol chat melayang menimpa sudut kanan bawah panel; isi panel masih bisa digulir melewatinya.

## Pemeriksaan

- Tes desain, shell, core, dan seluruh golden lulus. 9 golden desktop diperbarui (hanya area tombol baru). Golden `seluler_*` tidak berubah.
- `flutter analyze` dan tes penuh belum dijalankan di tahap ini; dijalankan berkala dan di akhir (keputusan 26 Des 2026).
