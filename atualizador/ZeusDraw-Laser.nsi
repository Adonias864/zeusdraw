Target amd64-unicode
!include "MUI2.nsh"
!include "x64.nsh"
!include "LogicLib.nsh"
!include "FileFunc.nsh"
Var ZeusUpdate
Var OldPid
Var RestartFlags

!define ZD_PROGID "ZeusDraw.Project"
!define ZD_THUMB "{BE080AA7-E61B-4B9C-91A7-5EEB85B48C31}"
!define ZD_SHELL_THUMB "{E357FCCD-A995-4576-B01F-234630154E96}"

Name "ZeusDraw"
!ifndef ZEUS_OUTFILE
!define ZEUS_OUTFILE "../ZeusDraw-Instalador-Windows-x64.exe"
!endif
OutFile "${ZEUS_OUTFILE}"
InstallDir "$LOCALAPPDATA\Programs\ZeusDraw"
RequestExecutionLevel user
SetCompressor zlib
CRCCheck force
BrandingText "ZeusDraw | Editor vetorial + Laser"

VIProductVersion "0.59.0.8"
VIAddVersionKey "ProductName" "ZeusDraw"
VIAddVersionKey "ProductVersion" "0.59.0.8"
VIAddVersionKey "FileDescription" "Instalador do ZeusDraw para Windows x64"
VIAddVersionKey "FileVersion" "0.59.0.8"
VIAddVersionKey "LegalCopyright" "Base TraceDraw, distribuída sob MIT ou Apache-2.0"

!define MUI_ICON "../release-zeus/marca/ZeusDraw.ico"
!define MUI_UNICON "../release-zeus/marca/ZeusDraw.ico"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "header.bmp"
!define MUI_WELCOMEFINISHPAGE_BITMAP "welcome.bmp"
!define MUI_WELCOMEPAGE_TITLE "Instalar o ZeusDraw"
!define MUI_WELCOMEPAGE_TEXT "Instale o ZeusDraw e o ZeusLaser no Windows. Um atalho do ZeusDraw será criado na área de trabalho."
!define MUI_FINISHPAGE_RUN "$INSTDIR\ZeusDraw.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Abrir o ZeusDraw"
!define MUI_ABORTWARNING
!define MUI_UNABORTWARNING

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "PortugueseBR"

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_OK|MB_ICONSTOP "Este instalador precisa do Windows de 64 bits."
    Abort
  ${EndIf}
  ${GetParameters} $0
  ClearErrors
  ${GetOptions} $0 "/ZeusDrawUpdate" $1
  IfErrors init_done
  StrCpy $ZeusUpdate 1
  StrCpy $INSTDIR "$LOCALAPPDATA\Programs\ZeusDraw"
  IfFileExists "$INSTDIR\ZeusDraw.exe" 0 update_abort
  IfFileExists "$INSTDIR\Desinstalar.exe" 0 update_abort
  ClearErrors
  ${GetOptions} $0 "/OldPid=" $OldPid
  IfErrors update_abort
  IntCmp $OldPid 0 update_abort update_abort 0
  ClearErrors
  ${GetOptions} $0 "/SafeGpu" $1
  IfErrors +2
  StrCpy $RestartFlags "--renderer=software --no-splash"
  System::Call 'kernel32::OpenProcess(i 0x00100000, i 0, i $OldPid) p.r2'
  StrCmp $2 0 init_done
  System::Call 'kernel32::WaitForSingleObject(p r2, i 60000) i.r3'
  System::Call 'kernel32::CloseHandle(p r2)'
  IntCmp $3 0 init_done update_abort update_abort
update_abort:
  SetErrorLevel 1
  Abort
init_done:
FunctionEnd

Section "ZeusDraw"
  SetShellVarContext current
  StrCmp $ZeusUpdate 1 0 install_path
  SetOutPath "$EXEDIR\Stage"
  Goto extract_editor
install_path:
  SetOutPath "$INSTDIR"
extract_editor:
  ClearErrors
  File /oname=ZeusDraw.exe "../laser-bundle/bundle/ZeusDraw.exe"
  IfErrors files_failed
  StrCmp $ZeusUpdate 1 apply_update
  File /oname=Abrir-Compatibilidade.cmd "../release-zeus/Abrir-Compatibilidade.cmd"
  File /oname=Exemplo.tdraw "../release-zeus/Exemplo.tdraw"
  File /oname=LEIA-ME.txt "../laser-bundle/bundle/LEIA-ME.txt"
  File /oname=Licencas-e-creditos.zip "Licencas-e-creditos.zip"
  IfErrors files_failed
  SetOverwrite ifnewer
  File "/oname=ZeusDrawMiniaturas.dll" "../installer-zdraw/ZeusDrawMiniaturas.dll"
  SetOverwrite on
  IfErrors files_failed
  SetOutPath "$INSTDIR\LaserGRBL"
  File /r "../laser-bundle/bundle/LaserGRBL/*"
  IfErrors files_failed
  SetOutPath "$APPDATA\LaserGRBL"
  SetOverwrite off
  File "../laser-bundle/official/userappdata/LaserGRBL/StandardMaterials.psh"
  SetOverwrite on
  IfErrors files_failed
  SetOutPath "$INSTDIR"
  CreateDirectory "$SMPROGRAMS\ZeusDraw"
  CreateShortCut "$SMPROGRAMS\ZeusDraw\ZeusLaser.lnk" "$INSTDIR\LaserGRBL\LaserGRBL.exe" "" "$INSTDIR\ZeusDraw.exe" 0
  IfErrors files_failed
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  IfErrors files_failed
  CreateShortCut "$DESKTOP\ZeusDraw.lnk" "$INSTDIR\ZeusDraw.exe" "" "$INSTDIR\ZeusDraw.exe" 0
  IfErrors files_failed
  CreateDirectory "$SMPROGRAMS\ZeusDraw"
  CreateShortCut "$SMPROGRAMS\ZeusDraw\ZeusDraw.lnk" "$INSTDIR\ZeusDraw.exe" "" "$INSTDIR\ZeusDraw.exe" 0
  CreateShortCut "$SMPROGRAMS\ZeusDraw\ZeusDraw (compatibilidade).lnk" "$INSTDIR\ZeusDraw.exe" "--renderer=software --no-splash" "$INSTDIR\ZeusDraw.exe" 0
  IfErrors files_failed
  ; Per-user file association; do not touch existing .tdraw registrations.
  ReadRegStr $0 HKCU "Software\Classes\.zdraw" ""
  ClearErrors
  ${If} $0 == ""
    WriteRegStr HKCU "Software\Classes\.zdraw" "" "${ZD_PROGID}"
  ${EndIf}
  WriteRegStr HKCU "Software\Classes\.zdraw\OpenWithProgids" "${ZD_PROGID}" ""
  WriteRegStr HKCU "Software\Classes\${ZD_PROGID}" "" "Projeto ZeusDraw"
  WriteRegStr HKCU "Software\Classes\${ZD_PROGID}" "TypeOverlay" ""
  WriteRegStr HKCU "Software\Classes\${ZD_PROGID}\DefaultIcon" "" '"$INSTDIR\ZeusDraw.exe",0'
  WriteRegStr HKCU "Software\Classes\${ZD_PROGID}\shell\open\command" "" '"$INSTDIR\ZeusDraw.exe" "%1"'
  WriteRegStr HKCU "Software\Classes\${ZD_PROGID}\ShellEx\${ZD_SHELL_THUMB}" "" "${ZD_THUMB}"
  WriteRegStr HKCU "Software\Classes\CLSID\${ZD_THUMB}" "" "Miniaturas de projetos ZeusDraw"
  WriteRegStr HKCU "Software\Classes\CLSID\${ZD_THUMB}\InprocServer32" "" "$INSTDIR\ZeusDrawMiniaturas.dll"
  WriteRegStr HKCU "Software\Classes\CLSID\${ZD_THUMB}\InprocServer32" "ThreadingModel" "Apartment"
  IfErrors files_failed
  System::Call 'shell32::SHChangeNotify(i 0x08000000, i 0, p 0, p 0)'
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw" "DisplayName" "ZeusDraw"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw" "DisplayVersion" "0.59.0.8"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw" "DisplayIcon" "$INSTDIR\ZeusDraw.exe,0"
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw" "NoModify" 1
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw" "NoRepair" 1
  IfErrors files_failed
  Goto finished
apply_update:
  ; The in-app path swaps only the editor. Never write in LaserGRBL, its settings,
  ; the file association or the thumbnail handler while updating an open installation.
  StrCpy $2 "$INSTDIR\ZeusDraw.exe"
  StrCpy $3 "$EXEDIR\Stage\ZeusDraw.exe"
  StrCpy $4 "$EXEDIR\Stage\ZeusDraw.previous.exe"
  System::Call 'kernel32::ReplaceFileW(w r2, w r3, w r4, i 0, p 0, p 0) i.r5'
  IntCmp $5 0 restore_editor
  SetOutPath "$INSTDIR"
  ClearErrors
  Exec '"$INSTDIR\ZeusDraw.exe" $RestartFlags'
  IfErrors restore_editor
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw" "DisplayVersion" "0.59.0.8"
  Delete "$INSTDIR\Falha-na-atualizacao.txt"
  Delete "$EXEDIR\Stage\ZeusDraw.previous.exe"
  RMDir "$EXEDIR\Stage"
  Goto finished
restore_editor:
  IfFileExists "$EXEDIR\Stage\ZeusDraw.previous.exe" 0 files_failed
  System::Call 'kernel32::MoveFileExW(w r4, w r2, i 9) i.r5'
files_failed:
  StrCmp $ZeusUpdate 1 update_failed
  MessageBox MB_OK|MB_ICONSTOP "Não foi possível concluir a instalação. Tente novamente."
  Abort
update_failed:
  FileOpen $0 "$INSTDIR\Falha-na-atualizacao.txt" w
  IfErrors +3
  FileWrite $0 "O ZeusDraw não pôde atualizar. Tente novamente pelo menu Ajuda."
  FileClose $0
  SetErrorLevel 1
  SetOutPath "$INSTDIR"
  IfFileExists "$INSTDIR\ZeusDraw.exe" 0 +2
  Exec '"$INSTDIR\ZeusDraw.exe" $RestartFlags'
  Abort
finished:
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  ; Do not remove user settings, documents or arbitrary files.
  Delete "$DESKTOP\ZeusDraw.lnk"
  Delete "$SMPROGRAMS\ZeusDraw\ZeusDraw.lnk"
  Delete "$SMPROGRAMS\ZeusDraw\ZeusDraw (compatibilidade).lnk"
  Delete "$SMPROGRAMS\ZeusDraw\ZeusLaser.lnk"
  RMDir "$SMPROGRAMS\ZeusDraw"
  Delete "$INSTDIR\ZeusDraw.exe"
  Delete "$INSTDIR\Abrir-Compatibilidade.cmd"
  Delete "$INSTDIR\Exemplo.tdraw"
  Delete "$INSTDIR\LEIA-ME.txt"
  Delete "$INSTDIR\Licencas-e-creditos.zip"
  ReadRegStr $0 HKCU "Software\Classes\.zdraw" ""
  ${If} $0 == "${ZD_PROGID}"
    DeleteRegValue HKCU "Software\Classes\.zdraw" ""
  ${EndIf}
  DeleteRegValue HKCU "Software\Classes\.zdraw\OpenWithProgids" "${ZD_PROGID}"
  DeleteRegKey /ifempty HKCU "Software\Classes\.zdraw\OpenWithProgids"
  DeleteRegKey /ifempty HKCU "Software\Classes\.zdraw"
  DeleteRegKey HKCU "Software\Classes\${ZD_PROGID}"
  DeleteRegKey HKCU "Software\Classes\CLSID\${ZD_THUMB}"
  System::Call 'shell32::SHChangeNotify(i 0x08000000, i 0, p 0, p 0)'
  Delete "$INSTDIR\ZeusDrawMiniaturas.dll"
  Delete "$INSTDIR\LaserGRBL\Codigo-fonte-LaserGRBL-7.14.1-ZeusLaser.tar.gz"
  Delete "$INSTDIR\LaserGRBL\LICENCA-GPLv3.txt"
  Delete "$INSTDIR\LaserGRBL\LaserGRBL.exe"
  Delete "$INSTDIR\LaserGRBL\LaserGRBL.exe.config"
  Delete "$INSTDIR\LaserGRBL\Sound\beep.wav"
  Delete "$INSTDIR\LaserGRBL\Sound\connect.wav"
  Delete "$INSTDIR\LaserGRBL\Sound\disconnect.wav"
  Delete "$INSTDIR\LaserGRBL\Sound\fatal.wav"
  Delete "$INSTDIR\LaserGRBL\Sound\success.wav"
  Delete "$INSTDIR\LaserGRBL\Sound\warning.wav"
  Delete "$INSTDIR\LaserGRBL\StandardButtons.zbn"
  Delete "$INSTDIR\LaserGRBL\ZEUSLASER.txt"
  Delete "$INSTDIR\LaserGRBL\cs-CZ\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\da\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\de\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\el-GR\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\es\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\fr\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\hu-HU\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\it\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\ja-JP\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\lasergrblfile.ico"
  Delete "$INSTDIR\LaserGRBL\nl-NL\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\pl-PL\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\pt-BR\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\ro-RO\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\ru\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\sk-SK\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\tr-TR\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\uk\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\zh-CN\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\zh-TW\LaserGRBL.resources.dll"
  Delete "$INSTDIR\LaserGRBL\zippedbutton.ico"
  RMDir "$INSTDIR\LaserGRBL\sk-SK"
  RMDir "$INSTDIR\LaserGRBL\zh-CN"
  RMDir "$INSTDIR\LaserGRBL\ja-JP"
  RMDir "$INSTDIR\LaserGRBL\uk"
  RMDir "$INSTDIR\LaserGRBL\da"
  RMDir "$INSTDIR\LaserGRBL\ro-RO"
  RMDir "$INSTDIR\LaserGRBL\nl-NL"
  RMDir "$INSTDIR\LaserGRBL\es"
  RMDir "$INSTDIR\LaserGRBL\ru"
  RMDir "$INSTDIR\LaserGRBL\tr-TR"
  RMDir "$INSTDIR\LaserGRBL\el-GR"
  RMDir "$INSTDIR\LaserGRBL\it"
  RMDir "$INSTDIR\LaserGRBL\fr"
  RMDir "$INSTDIR\LaserGRBL\pl-PL"
  RMDir "$INSTDIR\LaserGRBL\Sound"
  RMDir "$INSTDIR\LaserGRBL\pt-BR"
  RMDir "$INSTDIR\LaserGRBL\cs-CZ"
  RMDir "$INSTDIR\LaserGRBL\de"
  RMDir "$INSTDIR\LaserGRBL\zh-TW"
  RMDir "$INSTDIR\LaserGRBL\hu-HU"
  RMDir "$INSTDIR\LaserGRBL"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw"
SectionEnd
