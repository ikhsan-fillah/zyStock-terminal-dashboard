/// Rumus gerak murni app HP (GD). Nilai acuannya di
/// `docs/2026-12-25/hp-gerak-chat/contoh/gerak.json`.
library;

/// GD4: tarikan sejauh [d] melewati ujung, ditahan supaya tidak pernah
/// melebihi [m].
double karet(double d, double m) =>
    d.sign * m * (1 - 1 / (d.abs() * 0.55 / m + 1));

/// [x] ditahan di antara [bawah] dan [atas].
double jepit(double x, double bawah, double atas) =>
    x < bawah ? bawah : (x > atas ? atas : x);

/// Titik sejauh [t] (0 sampai 1) dari [a] ke [b].
double antara(double a, double b, double t) => a + (b - a) * t;

/// Keputusan saat jari dilepas (LB3): lewat bila jaraknya lebih dari
/// [ambangJarak] atau kecepatannya lebih dari [ambangKecepatan]. Nilai negatif
/// berarti arahnya berlawanan.
bool lewatAmbang({
  required double jarak,
  required double ambangJarak,
  required double kecepatan,
  required double ambangKecepatan,
}) => jarak > ambangJarak || kecepatan > ambangKecepatan;
