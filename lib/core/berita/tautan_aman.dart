/// Pemeriksaan tautan berita.
library;

/// Pesan bila tautan ditolak (tombol nonaktif).
const String pesanTautanTidakAman =
    'Tautan tidak dibuka: skemanya bukan http atau https.';

/// Mengurai [url] menjadi [Uri] yang boleh dibuka, atau null bila ditolak.
///
/// URL berita berasal dari data yang tidak tepercaya, jadi hanya skema `http`
/// dan `https` dengan host yang terisi yang lolos. `javascript:`, `file:`,
/// `data:`, `ftp:` dan skema lain ditolak. Tidak melempar.
Uri? uriAman(String? url) {
  if (url == null) return null;
  final bersih = url.trim();
  if (bersih.isEmpty) return null;
  final uri = Uri.tryParse(bersih);
  if (uri == null) return null;
  final skema = uri.scheme.toLowerCase();
  if (skema != 'http' && skema != 'https') return null;
  if (uri.host.isEmpty) return null;
  return uri;
}
