# 0. Persiapan (langsung lanjut ke M1)

Tidak menulis kode app. Tidak berhenti dan tidak bertanya di akhir tahap ini.

1. `git status`, `git branch --show-current`, `git fetch origin`. Pastikan `git merge-base --is-ancestor 9270b8d origin/main` berhasil.
2. Buat cabang `fitur/hp-buy-sell-harga-siang-20261231` dari `origin/main`:
   - Berkas tak terlacak (`??`) milik pekerjaan lain dibiarkan. Jangan dihapus, dipindah, atau dikomit.
   - Tidak ada berkas terlacak yang berubah: `git switch -c fitur/hp-buy-sell-harga-siang-20261231 origin/main`.
   - Ada berkas terlacak yang berubah, atau git menolak pindah: JANGAN stash, reset, checkout paksa, atau hapus. Buat salinan kerja terpisah: `git worktree add ../zyStock-hp-buy-sell -b fitur/hp-buy-sell-harga-siang-20261231 origin/main`, salin folder paket ini dan `env/app.json` ke sana (tanpa menampilkan isinya), lalu kerjakan semua tahap di sana. Catat di `progres.md`.
   - Cabang itu sudah ada: pindah ke sana dan lanjut dari `progres.md`.
3. Buat `progres.md` di folder paket ini dari bentuk di bawah. Isi "Tes sebelum paket" dari `docs/2026-12-29/harga-siang/hasil-uji.md`: 4.853 tes dijalankan, 13 dilewati, 3 golden IHSG gagal saat itu lalu dibetulkan. Jangan menjalankan tes sekarang.
4. Pastikan nama di `peta-kode.md` masih ada (grep). Yang hilang atau berubah ditulis di "PERLU DICEK" beserta penggantinya.
5. Baca `CLAUDE.md`, `aturan-umum.md`, dan bagian "Aturan yang dipakai ulang" serta MU di batasan.
6. Komit hanya folder `docs/2026-12-31/hp-buy-sell-harga-siang/`: `0: paket dokumen`. Lanjut ke `01-m1-harga-siang.md`.

Bentuk `progres.md`:
```
# Progres
Cabang: … | Folder kerja: … | Tes sebelum paket: …
| Tahap | Status | Commit | Tes yang ditulis (belum dijalankan) |
|---|---|---|---|
## Keputusan kecil yang saya ambil
## PERLU DICEK
## Belum dikerjakan dan alasannya
```
