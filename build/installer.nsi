Unicode true
SetCompressor /SOLID lzma
SetCompressorDictSize 64
!include MUI2.nsh
Name "KJ converter"
OutFile "..\dist\KJ-converter-telepito.exe"
RequestExecutionLevel user
InstallDir "$LOCALAPPDATA\Programs\KJConverter"
!define UN "Software\Microsoft\Windows\CurrentVersion\Uninstall\KJConverter"
!define MUI_ICON "icon.ico"
!define MUI_UNICON "icon.ico"
!define MUI_FINISHPAGE_RUN "$INSTDIR\KJConverter.exe"
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Hungarian"
Section
  SetOutPath "$INSTDIR"
  File /r "..\dist\win-unpacked\*"
  WriteUninstaller "$INSTDIR\Eltavolitas.exe"
  CreateShortCut "$DESKTOP\KJ converter.lnk" "$INSTDIR\KJConverter.exe"
  CreateShortCut "$SMPROGRAMS\KJ converter.lnk" "$INSTDIR\KJConverter.exe"
  WriteRegStr HKCU "${UN}" "DisplayName" "KJ converter"
  WriteRegStr HKCU "${UN}" "DisplayVersion" "1.0.0"
  WriteRegStr HKCU "${UN}" "DisplayIcon" "$INSTDIR\KJConverter.exe"
  WriteRegStr HKCU "${UN}" "UninstallString" '"$INSTDIR\Eltavolitas.exe"'
  WriteRegDWORD HKCU "${UN}" "NoModify" 1
  WriteRegDWORD HKCU "${UN}" "NoRepair" 1
SectionEnd
Section "Uninstall"
  Delete "$DESKTOP\KJ converter.lnk"
  Delete "$SMPROGRAMS\KJ converter.lnk"
  DeleteRegKey HKCU "${UN}"
  RMDir /r "$INSTDIR\resources"
  RMDir /r "$INSTDIR\locales"
  Delete "$INSTDIR\*.dll"
  Delete "$INSTDIR\*.pak"
  Delete "$INSTDIR\*.bin"
  Delete "$INSTDIR\*.dat"
  Delete "$INSTDIR\*.json"
  Delete "$INSTDIR\LICENSE*"
  Delete "$INSTDIR\KJConverter.exe"
  Delete "$INSTDIR\Eltavolitas.exe"
  RMDir "$INSTDIR"
SectionEnd
