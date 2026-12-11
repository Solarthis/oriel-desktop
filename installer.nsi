Unicode true
SetCompressor /SOLID lzma

!define APPNAME "Oriel"
!define APPVER  "0.2.10"
!define PUBLISHER "Oriel"
!define REGKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Oriel"

Name "${APPNAME} ${APPVER}"
OutFile "Oriel-${APPVER}-Setup.exe"
InstallDir "$LOCALAPPDATA\Programs\Oriel"
InstallDirRegKey HKCU "Software\Oriel" "InstallDir"
RequestExecutionLevel user
Icon "oriel.ico"
UninstallIcon "oriel.ico"
BrandingText "Oriel ${APPVER}"

VIProductVersion "0.2.10.0"
VIAddVersionKey "ProductName"     "${APPNAME}"
VIAddVersionKey "FileDescription" "${APPNAME} Setup"
VIAddVersionKey "FileVersion"     "${APPVER}"
VIAddVersionKey "ProductVersion"  "${APPVER}"
VIAddVersionKey "CompanyName"     "${PUBLISHER}"
VIAddVersionKey "LegalCopyright"  "${PUBLISHER}"

!include "MUI2.nsh"
!define MUI_ABORTWARNING
!define MUI_ICON "oriel.ico"
!define MUI_UNICON "oriel.ico"
!define MUI_FINISHPAGE_RUN "$INSTDIR\oriel.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Start Oriel"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "English"

Section "Oriel" SecMain
  SetShellVarContext current

  ; close a running copy so the files can be replaced
  nsExec::ExecToStack 'taskkill /F /IM oriel.exe'
  Pop $0
  Sleep 600

  SetOutPath "$INSTDIR"
  File "oriel.exe"
  File "oriel-keys.exe"

  WriteUninstaller "$INSTDIR\uninstall.exe"

  CreateDirectory "$SMPROGRAMS"
  CreateShortcut "$SMPROGRAMS\Oriel.lnk" "$INSTDIR\oriel.exe" "" "$INSTDIR\oriel.exe" 0

  WriteRegStr HKCU "Software\Oriel" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${REGKEY}" "DisplayName"     "Oriel"
  WriteRegStr HKCU "${REGKEY}" "DisplayVersion"  "${APPVER}"
  WriteRegStr HKCU "${REGKEY}" "DisplayIcon"     "$INSTDIR\oriel.exe"
  WriteRegStr HKCU "${REGKEY}" "Publisher"       "${PUBLISHER}"
  WriteRegStr HKCU "${REGKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${REGKEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKCU "${REGKEY}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegDWORD HKCU "${REGKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${REGKEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  nsExec::ExecToStack 'taskkill /F /IM oriel.exe'
  Pop $0
  Sleep 600

  Delete "$SMPROGRAMS\Oriel.lnk"
  Delete "$INSTDIR\oriel.exe"
  Delete "$INSTDIR\oriel-keys.exe"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"

  DeleteRegKey HKCU "${REGKEY}"
  DeleteRegKey HKCU "Software\Oriel"
SectionEnd
