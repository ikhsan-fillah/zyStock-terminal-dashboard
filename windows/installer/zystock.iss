; zyStock: skrip Inno Setup untuk installer Windows (pemakaian pribadi).
;
; Jangan dikompilasi langsung. Pakai scripts\build_installer.ps1, yang mengirim:
;   /DAppVersion=<versi dari pubspec.yaml>
;   /DSourceDir=<...>\build\windows\x64\runner\Release
;   /DOutputDir=<...>\dist
;
; Pemasangan per pengguna: tanpa hak administrator, ke %LOCALAPPDATA%\Programs\zyStock.
; Pintasan masuk ke Start Menu, sehingga muncul di Win + S dan di daftar Apps.
; Skrip ini tidak memuat rahasia. env/app.json tidak ikut dipaket.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #error "SourceDir belum diisi. Jalankan lewat scripts\build_installer.ps1."
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist"
#endif

#define AppName "zyStock"
#define AppExe "zystock.exe"

[Setup]
; AppId JANGAN diubah. Nilai yang sama membuat pemasangan berikutnya menjadi pembaruan.
AppId={{1FF2C869-C612-49F1-9EC9-9F2362335552}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=zyStock (pribadi)
DefaultDirName={localappdata}\Programs\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
; Pemasangan per pengguna. Pengguna bisa memilih "semua pengguna" di halaman awal, yang meminta admin.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
; Flutter Windows membutuhkan Windows 10 atau lebih baru.
MinVersion=10.0
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename=zyStock-Setup-{#AppVersion}
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName} {#AppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
; Tutup aplikasi yang sedang berjalan saat memperbarui. Jangan dibuka lagi otomatis.
CloseApplications=yes
RestartApplications=no
; Menulis ke {app} dan pintasan Start Menu hanya untuk akun ini.
ChangesAssociations=no

[Languages]
; PERLU DICEK: bahasa Indonesia untuk teks pemasang, bila Inno Setup yang terpasang menyediakannya.
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Buat pintasan di Desktop"; GroupDescription: "Pintasan tambahan:"; Flags: unchecked

[Files]
; Seluruh isi folder Release: zystock.exe, flutter_windows.dll, plugin, dan folder data.
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"
Name: "{group}\Copot {#AppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "Jalankan {#AppName} sekarang"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent
