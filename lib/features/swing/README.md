Fitur analisa swing (P12). UI hanya bicara ke provider Riverpod.

- `layar_swing.dart`: halaman `/swing` (daftar 300 | tengah | kanan 360), memakai saham terpilih global.
- `data_swing.dart`: analisa dari repositori (+ simulasi sample), donat, level yang disesuaikan (hanya di memori), status sentuhan per analisa (`statusAnalisaSwingProvider`: memuat, galat, ada, belum dievaluasi), dan antrean "perlu keputusan".
- `pemeriksaan.dart`: "Pemeriksaan data sebelum jalan" dari provider harga, ML, dan broker yang sudah ada.
- `permintaan_swing.dart`: menyalin kalimat satu saham ke clipboard dan status "MENUNGGU · MANUAL" (hanya di memori).
- `format_swing.dart`: format tampilan dan tag (`TagStatusSwing`/`TagStatusSentuh` untuk status sentuhan, `TagArahSwing` untuk arah).
- `panel_minta_analisa.dart`, `panel_hasil_analisa.dart`, `kartu_level.dart`, `chart_swing.dart`, `donat_hasil.dart`, `panel_donat_riwayat.dart`, `daftar_saham_swing.dart`: panel-panelnya.
- `analisa_b/tampilan_analisa_naik.dart`: kartu dan dialog "Analisa naik tinggi" dan "Keputusan Claude" (satu alur, `ModePutaran`).
- `panel_swing_ringkas.dart`: panel ringkas di kolom kanan baris 1 Utama.

Aplikasi TIDAK memanggil Claude dan TIDAK menulis apa pun ke database untuk swing.
