# Membangun installer Windows zyStock (Inno Setup) dalam satu perintah.
# Jalankan dari akar repo:
#   powershell -ExecutionPolicy Bypass -File scripts\build_installer.ps1
# Opsi -LewatBuild: pakai folder Release yang sudah ada, tanpa flutter build.
#
# Prasyarat di Windows: Flutter stable, Visual Studio (Desktop development with C++),
# dan Inno Setup 6. Pasang Inno Setup dari https://jrsoftware.org/isdl.php (installer .exe biasa),
# atau dengan winget bila terpasang: winget install --id JRSoftware.InnoSetup -e
#
# Isi env/app.json tidak pernah dicetak. env/app.json dan berkas env tidak ikut dipaket.

param([switch]$LewatBuild)

$ErrorActionPreference = 'Stop'
$akar = Split-Path -Parent $PSScriptRoot
Set-Location $akar

function Gagal([string]$langkah, [string]$pesan) {
    Write-Host ""
    Write-Host "GAGAL pada langkah: $langkah" -ForegroundColor Red
    Write-Host $pesan -ForegroundColor Red
    exit 1
}

# (a) Versi dari pubspec.yaml (bagian sebelum '+').
Write-Host "==> (a) Membaca versi dari pubspec.yaml" -ForegroundColor Cyan
$baris = Select-String -Path (Join-Path $akar 'pubspec.yaml') -Pattern '^version:\s*(\d+\.\d+\.\d+)' | Select-Object -First 1
if (-not $baris) {
    Gagal '(a) versi' 'Baris "version: x.y.z" tidak ditemukan di pubspec.yaml.'
}
$versi = $baris.Matches[0].Groups[1].Value
Write-Host "    versi $versi"

# (b) Build rilis, kecuali -LewatBuild.
if (-not $LewatBuild) {
    Write-Host ""
    Write-Host "==> (b1) Memeriksa env/app.json (isi tidak dicetak)" -ForegroundColor Cyan
    $berkasEnv = Join-Path $akar 'env/app.json'
    if (-not (Test-Path $berkasEnv)) {
        Gagal '(b1) env/app.json' 'Berkas env/app.json tidak ada. Salin env/app.example.json lalu isi SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY.'
    }
    try {
        $isiEnv = Get-Content $berkasEnv -Raw | ConvertFrom-Json
    } catch {
        Gagal '(b1) env/app.json' 'Berkas env/app.json bukan JSON yang valid.'
    }
    foreach ($kunci in @('SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY')) {
        $nilai = $isiEnv.$kunci
        if ($null -eq $nilai -or [string]::IsNullOrWhiteSpace([string]$nilai)) {
            Gagal '(b1) env/app.json' "Kunci $kunci kosong atau tidak ada."
        }
    }
    Write-Host "    dua kunci terisi."

    Write-Host ""
    Write-Host "==> (b2) flutter build windows --release" -ForegroundColor Cyan
    flutter build windows --release --dart-define-from-file=env/app.json
    if ($LASTEXITCODE -ne 0) {
        Gagal '(b2) flutter build' "Perintah keluar dengan kode $LASTEXITCODE."
    }
}

# (c) Periksa keluaran build.
$sumber = Join-Path $akar 'build/windows/x64/runner/Release'
Write-Host ""
Write-Host "==> (c) Memeriksa folder Release" -ForegroundColor Cyan
if (-not (Test-Path (Join-Path $sumber 'zystock.exe'))) {
    Gagal '(c) Release' "zystock.exe tidak ditemukan di $sumber. Jalankan tanpa -LewatBuild."
}
$bocor = Get-ChildItem -Path $sumber -Recurse -File | Where-Object {
    $_.Name -eq 'app.json' -or $_.Name -like '*.env' -or $_.Name -like '.env*'
}
if ($bocor) {
    Gagal '(c) Release' "Berkas konfigurasi ditemukan di folder build: $($bocor[0].FullName). Hapus dan ulangi build."
}
Write-Host "    siap dipaket."

# (d) Cari ISCC.exe (compiler Inno Setup).
Write-Host ""
Write-Host "==> (d) Mencari Inno Setup (ISCC.exe)" -ForegroundColor Cyan
$iscc = $null
$cmd = Get-Command ISCC.exe -ErrorAction SilentlyContinue
if ($cmd) { $iscc = $cmd.Source }
if (-not $iscc) {
    # Mencari 'Inno Setup *' agar versi 6, 7, dan yang lebih baru ikut terbaca.
    $induk = @(${env:ProgramFiles(x86)}, $env:ProgramFiles, (Join-Path $env:LOCALAPPDATA 'Programs')) |
        Where-Object { $_ -and (Test-Path $_) }
    foreach ($folder in $induk) {
        $ditemukan = Get-ChildItem -Path $folder -Filter 'Inno Setup *' -Directory -ErrorAction SilentlyContinue |
            Sort-Object Name -Descending |
            ForEach-Object { Join-Path $_.FullName 'ISCC.exe' } |
            Where-Object { Test-Path $_ } |
            Select-Object -First 1
        if ($ditemukan) { $iscc = $ditemukan; break }
    }
}
if (-not $iscc) {
    Gagal '(d) Inno Setup' 'ISCC.exe tidak ditemukan di folder Program Files atau %LOCALAPPDATA%\Programs. Pasang Inno Setup 6 atau yang lebih baru dari https://jrsoftware.org/isdl.php, lalu jalankan skrip ini lagi.'
}
Write-Host "    $iscc"

# (e) Kompilasi installer.
$skrip = Join-Path $akar 'windows/installer/zystock.iss'
$keluaran = Join-Path $akar 'dist'
New-Item -ItemType Directory -Force $keluaran | Out-Null
Write-Host ""
Write-Host "==> (e) Mengompilasi installer" -ForegroundColor Cyan
& $iscc "/DAppVersion=$versi" "/DSourceDir=$sumber" "/DOutputDir=$keluaran" $skrip
if ($LASTEXITCODE -ne 0) {
    Gagal '(e) ISCC' "Inno Setup keluar dengan kode $LASTEXITCODE."
}

# (f) Hasil.
$hasil = Join-Path $keluaran "zyStock-Setup-$versi.exe"
if (-not (Test-Path $hasil)) {
    Gagal '(f) hasil' "Installer tidak ditemukan di $hasil."
}
$ukuran = (Get-Item $hasil).Length
$hash = (Get-FileHash $hasil -Algorithm SHA256).Hash
Write-Host ""
Write-Host "SELESAI" -ForegroundColor Green
Write-Host ("Installer : {0}  ({1:N1} MB)" -f $hasil, ($ukuran / 1MB))
Write-Host "SHA256    : $hash"
Write-Host "Pasang dengan mengklik dua kali berkas itu. Setelah itu zyStock muncul di Win + S."
