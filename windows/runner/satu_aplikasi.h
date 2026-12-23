#ifndef RUNNER_SATU_APLIKASI_H_
#define RUNNER_SATU_APLIKASI_H_

#include <windows.h>

// zyStock: hanya satu app yang berjalan per sesi Windows. Membuka app lagi
// (mis. lewat Win + S) mengangkat jendela yang sudah ada, lalu keluar.
namespace satu_aplikasi {

// JANGAN diubah: dipakai untuk mengenali app yang sudah berjalan, termasuk dari
// versi sebelumnya.
constexpr const wchar_t kNamaMutex[] = L"Local\\zyStock.SatuAplikasi";
constexpr const wchar_t kPenandaJendela[] = L"zyStock.JendelaUtama";

// Menandai jendela utama. Dipanggil sebelum mesin Flutter disiapkan, supaya app
// kedua sudah bisa menemukannya selagi app pertama masih memuat.
inline void TandaiJendela(HWND jendela) {
  ::SetPropW(jendela, kPenandaJendela, reinterpret_cast<HANDLE>(1));
}

inline void LepasTanda(HWND jendela) {
  ::RemovePropW(jendela, kPenandaJendela);
}

inline BOOL CALLBACK CocokkanJendela(HWND jendela, LPARAM hasil) {
  if (::GetPropW(jendela, kPenandaJendela) == nullptr) {
    return TRUE;
  }
  *reinterpret_cast<HWND*>(hasil) = jendela;
  return FALSE;
}

// Mengangkat jendela app yang sudah berjalan. False bila jendelanya tidak
// ditemukan (mis. app lama sedang menutup), supaya app baru tetap terbuka.
inline bool AngkatJendelaLama() {
  HWND lama = nullptr;
  for (int coba = 0; coba < 10 && lama == nullptr; ++coba) {
    if (coba > 0) {
      ::Sleep(100);
    }
    ::EnumWindows(CocokkanJendela, reinterpret_cast<LPARAM>(&lama));
  }
  if (lama == nullptr) {
    return false;
  }
  // Jendela yang belum tampil masih memuat dan akan tampil sendiri. Memaksanya
  // tampil sebelum frame pertama membuat jendela putih.
  if (::IsWindowVisible(lama)) {
    if (::IsIconic(lama)) {
      ::ShowWindow(lama, SW_RESTORE);
    }
    ::SetForegroundWindow(lama);
  }
  return true;
}

// True bila app sudah berjalan, sehingga proses ini harus langsung keluar.
// Mutex sengaja tidak ditutup: dipegang sampai proses berakhir.
inline bool SudahBerjalan() {
  ::CreateMutexW(nullptr, FALSE, kNamaMutex);
  return ::GetLastError() == ERROR_ALREADY_EXISTS && AngkatJendelaLama();
}

}  // namespace satu_aplikasi

#endif  // RUNNER_SATU_APLIKASI_H_
