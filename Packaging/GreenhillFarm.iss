#ifndef GameVersion
  #error "Pass the Godot project version with /DGameVersion."
#endif

[Setup]
AppId=GreenhillFarm.Desktop
AppName=Greenhill Farm
AppVersion={#GameVersion}
AppPublisher=Greenhill Farm
AppPublisherURL=https://github.com/bobaskox/Farming-game
DefaultDirName={localappdata}\Programs\Greenhill Farm
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\GreenhillFarm.exe
OutputDir=..\build\windows\dist
OutputBaseFilename=GreenhillFarm-{#GameVersion}-Windows-x64-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "polish"; MessagesFile: "compiler:Languages\Polish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "..\build\windows\game\GreenhillFarm.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\build\windows\game\GreenhillFarm.pck"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\build\windows\game\Licenses\*.txt"; DestDir: "{app}\Licenses"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Greenhill Farm"; Filename: "{app}\GreenhillFarm.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\Greenhill Farm"; Filename: "{app}\GreenhillFarm.exe"; WorkingDir: "{app}"; Tasks: desktopicon
