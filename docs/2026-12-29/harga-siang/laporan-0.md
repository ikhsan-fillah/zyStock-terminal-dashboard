# Laporan tahap 0: harga siang di IHSG, Saham bergerak, Fundamental

30 Des 2026. Tanpa kode app. Analyze, tes, dan build tidak dijalankan.

## Git
- Tidak ada berkas terlacak yang berubah sebelum mulai. `git fetch` berhasil.
- Pangkal: ujung `fitur/catatan-maju-20261229` (`a803bd7`). `origin/main` belum memuatnya.
- Cabang baru: `fitur/harga-siang-20261229`.
- Z2 paket 1 dan 2: Ikhsan menyatakan aman (30 Des). Rincian uji per butir tidak dicatat.
- `URUTAN-2026-12-29.md` sudah terkomit sebelumnya (`e1ad491`).

## Pembanding tes
- `catatan-maju/hasil-uji.md`: 4.828 lulus, 13 dilewati.
- Sesudahnya ditambah 4 tes (gulir daftar calon 2, cahaya neon 2), jadi harapannya 4.832 lulus,
  13 dilewati. Tes penuh belum dijalankan sejak tambahan itu; yang dijalankan hanya golden, Detail,
  dan BUY SELL (334 lulus).

## Berkas dan provider
Semua ada: StripIhsg, UkuranIhsg, panel_pemindai, panel_peta_panas, panel_chart_ihsg,
panel_teknikal_ihsg, panel_status_berita_swing, kondisiPasarProvider, barisPemindaiProvider,
hargaAcuanProvider, HargaAcuan, TampilanFundamental, susunKpi, panel_skala, dan provider siang
(siangProvider, hargaSiangProvider, potretSiangProvider, titikSiangProvider).

## Pemakai barisPemindaiProvider
| Pemakai | Berkas |
|---|---|
| Tab IHSG | panel_pemindai, panel_peta_panas, strip_ihsg, data_pasar, data_pemindai |
| Bar saham dan pemilih saham | bar_saham, data_bar_saham, pemilih_saham |
| Orbit | penanda_orbit |
| HP | data_jenuh_hp, data_saring, panel_jenuh_saring |
| Analisa B | analisa_naik_notifier |
| Penyegar data | pembaru_live |

Isinya tidak diubah (LS1): harga siang digabung di lapisan tab IHSG sendiri, jadi HP, analisa B,
Orbit, dan bar saham tetap menerima angka penutupan seperti sekarang.

## Pemakai hargaAcuanProvider
Hanya halaman Fundamental (layar_fundamental) dan sub tab Fundamental di Detail (ringkas_bersama).

## PERLU DICEK
1. FS2 menyebut `hargaAcuanProvider` tetap penutupan "untuk HP, analisa B, chat, dan ML".
   Kenyataannya keempatnya tidak memakai provider itu. Tidak menghalangi: provider lama dibiarkan,
   dan halaman serta sub tab memakai satu sumber baru.
2. LS7 menambah baris "Harga siang" di panel Status data. Chat membaca daftar yang sama
   (statusDataIhsgProvider, chat/isi_panel_chat), jadi baris itu ikut masuk ke isi panel yang
   dikirim chat. HP tidak memakainya.
3. CHANGELOG.md dan aturan n belum ada di cabang ini (PR #16), jadi versi tidak dinaikkan.
