# Build rilis Windows zyStock dalam satu perintah.
# Jalankan dari akar repo:
#   powershell -ExecutionPolicy Bypass -File scripts\build_windows.ps1
# Isi env/app.json tidak pernah dicetak.

$ErrorActionPreference = 'Stop'
$akar = Split-Path -Parent $PSScriptRoot
Set-Location $akar

function Gagal([string]$langkah, [string]$pesan) {
    Write-Host ""
    Write-Host "GAGAL pada langkah: $langkah" -ForegroundColor Red
    Write-Host $pesan -ForegroundColor Red
    exit 1
}

function Jalankan([string]$langkah, [scriptblock]$perintah) {
    Write-Host ""
    Write-Host "==> $langkah" -ForegroundColor Cyan
    & $perintah
    if ($LASTEXITCODE -ne 0) {
        Gagal $langkah "Perintah keluar dengan kode $LASTEXITCODE."
    }
}

# (a) Periksa env/app.json: ada, dan dua kunci tak kosong (nilai tidak dicetak).
Write-Host "==> (a) Memeriksa env/app.json" -ForegroundColor Cyan
$berkasEnv = Join-Path $akar 'env/app.json'
if (-not (Test-Path $berkasEnv)) {
    Gagal '(a) env/app.json' 'Berkas env/app.json tidak ada. Salin env/app.example.json lalu isi SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY.'
}
try {
    $isi = Get-Content $berkasEnv -Raw | ConvertFrom-Json
} catch {
    Gagal '(a) env/app.json' 'Berkas env/app.json bukan JSON yang valid.'
}
foreach ($kunci in @('SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY')) {
    $nilai = $isi.$kunci
    if ($null -eq $nilai -or [string]::IsNullOrWhiteSpace([string]$nilai)) {
        Gagal '(a) env/app.json' "Kunci $kunci kosong atau tidak ada."
    }
}
Write-Host "    dua kunci terisi."

# (b) Dependensi, analisis statis, uji.
Jalankan '(b1) flutter pub get' { flutter pub get }
Jalankan '(b2) flutter analyze' { flutter analyze }
Jalankan '(b3) flutter test' { flutter test }

# (c) Build rilis.
Jalankan '(c) flutter build windows --release' {
    flutter build windows --release --dart-define-from-file=env/app.json
}

# (d) Salin ke dist/zyStock-<tanggal>/ dan buat zip.
Write-Host ""
Write-Host "==> (d) Menyalin hasil build ke dist" -ForegroundColor Cyan
$sumber = Join-Path $akar 'build/windows/x64/runner/Release'
if (-not (Test-Path (Join-Path $sumber 'zystock.exe'))) {
    Gagal '(d) salin' "zystock.exe tidak ditemukan di $sumber."
}
$tanggal = Get-Date -Format 'yyyy-MM-dd'
$nama = "zyStock-$tanggal"
$dist = Join-Path $akar 'dist'
$tujuan = Join-Path $dist $nama
$zip = Join-Path $dist "$nama.zip"
New-Item -ItemType Directory -Force $dist | Out-Null
if (Test-Path $tujuan) { Remove-Item -Recurse -Force $tujuan }
if (Test-Path $zip) { Remove-Item -Force $zip }
Copy-Item -Recurse $sumber $tujuan
Compress-Archive -Path $tujuan -DestinationPath $zip

# (e) Ukuran dan lokasi.
$ukuranFolder = (Get-ChildItem $tujuan -Recurse -File | Measure-Object -Property Length -Sum).Sum
$ukuranZip = (Get-Item $zip).Length
Write-Host ""
Write-Host "SELESAI" -ForegroundColor Green
Write-Host ("Folder : {0}  ({1:N1} MB)" -f $tujuan, ($ukuranFolder / 1MB))
Write-Host ("Zip    : {0}  ({1:N1} MB)" -f $zip, ($ukuranZip / 1MB))
Write-Host ("Jalankan: {0}" -f (Join-Path $tujuan 'zystock.exe'))
