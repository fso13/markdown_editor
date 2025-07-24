; Inno Setup Script for Flutter Windows Installer
; Save this file as: windows/installer.iss

[Setup]
AppName=Markdown Editor
AppVersion=1.0.1
DefaultDirName={pf}\MarkdownEditor
DefaultGroupName=MarkdownEditor
OutputDir=windows\installer
OutputBaseFilename=markdown_editor
Compression=lzma
SolidCompression=yes

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\MarkdownEditor"; Filename: "{app}\markdown_editor.exe"
Name: "{group}\Uninstall MarkdownEditor"; Filename: "{uninstallexe}"
Name: "{commondesktop}\MarkdownEditor"; Filename: "{app}\markdown_editor.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Создать ярлык на рабочем столе"; GroupDescription: "Дополнительные значки:"; Flags: unchecked

[Run]
Filename: "{app}\markdown_editor.exe"; Description: "Запустить MarkdownEditor"; Flags: nowait postinstall skipifsilent
