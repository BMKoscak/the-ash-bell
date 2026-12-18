; The Ash Bell - Windows installer (Inno Setup 6).
; Build:  ISCC.exe /DAppVersion=1.6.0 tools\installer\ashbell.iss
; Packs ..\ashbell_build\windows (game, pack, Terrain3D library, soundtrack, credits)
; into ..\ashbell_build\TheAshBell-<version>-Setup.exe

#ifndef AppVersion
  #define AppVersion "1.6.0"
#endif
#define BuildDir "..\..\..\ashbell_build\windows"

[Setup]
AppId={{6B0E3A51-5D2B-4E0B-9C51-ASHBELL18910}
AppName=The Ash Bell
AppVersion={#AppVersion}
AppVerName=The Ash Bell {#AppVersion}
AppPublisher=Blind Dragon Studios
AppPublisherURL=https://blind-dragon-studios.tech
AppSupportURL=https://blind-dragon-studios.itch.io/the-ash-bell
AppUpdatesURL=https://blind-dragon-studios.itch.io/the-ash-bell
DefaultDirName={autopf}\Blind Dragon Studios\The Ash Bell
DefaultGroupName=The Ash Bell
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\..\..\ashbell_build
OutputBaseFilename=TheAshBell-{#AppVersion}-Setup
SetupIconFile=..\..\assets\brand\the_ash_bell.ico
UninstallDisplayIcon={app}\TheAshBell.exe
UninstallDisplayName=The Ash Bell
WizardStyle=modern dark
WizardSizePercent=110
WizardImageFile=wizard_100.bmp,wizard_150.bmp,wizard_200.bmp,wizard_250.bmp
WizardSmallImageFile=small_100.bmp,small_150.bmp,small_200.bmp,small_250.bmp
WizardImageStretch=yes
Compression=lzma2/ultra64
SolidCompression=yes
LZMANumBlockThreads=4
DiskSpanning=no
VersionInfoVersion={#AppVersion}.0
VersionInfoCompany=Blind Dragon Studios
VersionInfoDescription=The Ash Bell Setup
VersionInfoProductName=The Ash Bell

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Messages]
WelcomeLabel1=The Ash Bell
WelcomeLabel2=Red Hollow, 1891. The chapel bell rang from beneath the earth, and the dead came back into the street.%n%nThis will install The Ash Bell {#AppVersion} on your computer. About 1.6 GB of space is needed.
FinishedHeadingLabel=Red Hollow is waiting
FinishedLabel=The Ash Bell is installed. Six chambers, one bell. Keep your lantern lit.

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop shortcut"; GroupDescription: "Shortcuts:"

[Files]
Source: "{#BuildDir}\TheAshBell.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildDir}\TheAshBell.pck"; DestDir: "{app}"; Flags: ignoreversion nocompression
Source: "{#BuildDir}\*.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildDir}\README.txt"; DestDir: "{app}"; Flags: ignoreversion isreadme
Source: "{#BuildDir}\ASSET_CREDITS.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildDir}\Soundtrack\*"; DestDir: "{app}\Soundtrack"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{autoprograms}\The Ash Bell"; Filename: "{app}\TheAshBell.exe"
Name: "{autoprograms}\The Ash Bell Soundtrack"; Filename: "{app}\Soundtrack"
Name: "{autodesktop}\The Ash Bell"; Filename: "{app}\TheAshBell.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\TheAshBell.exe"; Description: "Play The Ash Bell"; Flags: nowait postinstall skipifsilent
