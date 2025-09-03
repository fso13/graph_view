; Inno Setup Script for Flutter Windows Installer
; Save this file as: windows/installer.iss

[Setup]
AppName=Markdown Editor
AppVersion=1.0.1
DefaultDirName={pf}\AdventureGraphEditor
DefaultGroupName=AdventureGraphEditor
OutputDir=windows\installer
OutputBaseFilename=graph_view
Compression=lzma
SolidCompression=yes

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\AdventureGraphEditor"; Filename: "{app}\graph_view.exe"
Name: "{group}\Uninstall AdventureGraphEditor"; Filename: "{uninstallexe}"
Name: "{commondesktop}\AdventureGraphEditor"; Filename: "{app}\graph_view.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Создать ярлык на рабочем столе"; GroupDescription: "Дополнительные значки:"; Flags: unchecked

[Run]
Filename: "{app}\graph_view.exe"; Description: "Запустить AdventureGraphEditor"; Flags: nowait postinstall skipifsilent
