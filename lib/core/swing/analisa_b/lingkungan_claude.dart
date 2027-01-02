/// Penyaring environment untuk proses anak `claude` (G7).
///
/// Dart murni. Tujuannya: `claude` harus memakai login langganan, tidak pernah
/// kunci API per token. Karena itu SEMUA variabel berawalan [awalanEnvDibuang]
/// dibuang dari salinan environment yang diberikan ke proses anak. Penyaringan
/// memakai awalan (bukan nama lengkap) supaya nama variabel kunci tidak perlu
/// tertulis di lib/ (tes kebijakan tanpa_rahasia melarangnya).
library;

/// Awalan nama variabel yang dibuang dari environment anak (G7). Dibandingkan
/// tanpa membedakan huruf besar kecil, karena nama variabel Windows tidak
/// peka huruf.
const String awalanEnvDibuang = 'ANTHROPIC_';

bool _berawalanTerlarang(String nama) =>
    nama.toUpperCase().startsWith(awalanEnvDibuang);

/// Salinan [env] tanpa variabel berawalan [awalanEnvDibuang]. [env] tidak
/// diubah.
Map<String, String> saringLingkunganClaude(Map<String, String> env) => {
  for (final e in env.entries)
    if (!_berawalanTerlarang(e.key)) e.key: e.value,
};

/// Nama variabel berawalan [awalanEnvDibuang] yang ada di [env] induk, terurut.
/// Hanya NAMA yang dikembalikan, tidak pernah nilainya (nilai bisa berupa
/// kunci). Dipakai untuk peringatan G7.
List<String> variabelTerlarangDiLingkungan(Map<String, String> env) => [
  for (final k in env.keys)
    if (_berawalanTerlarang(k)) k,
]..sort();

/// Benar bila ada variabel berawalan [awalanEnvDibuang] di [env] induk. App
/// menampilkan peringatan G7 (variabel itu tetap dibuang dari proses anak).
bool adaVariabelTerlarangDiLingkungan(Map<String, String> env) =>
    env.keys.any(_berawalanTerlarang);
