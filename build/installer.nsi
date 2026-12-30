; KJ converter setup: installs, updates, downloads the latest release, uninstalls.
Unicode true
!ifndef VERSION
  !define VERSION "0.0.0"
!endif
!ifndef PAYLOAD
  !define PAYLOAD "..\dist\win-unpacked"
!endif
!ifndef OUT
  !define OUT "..\dist\KJ-converter-setup.exe"
!endif
!define REPO "https://github.com/lacikj1026/kj-converter"
!define UN "Software\Microsoft\Windows\CurrentVersion\Uninstall\KJConverter"
!ifndef ASSET
  !define ASSET "KJ-converter-setup.exe"
!endif
SetCompressor /SOLID lzma
SetCompressorDictSize 64
!include nsDialogs.nsh
!include LogicLib.nsh
!include WinMessages.nsh
!include WordFunc.nsh
!include FileFunc.nsh
Name "KJ converter"
Caption "KJ converter setup"
UninstallCaption "Uninstall KJ converter"
OutFile "${OUT}"
Icon "icon.ico"
UninstallIcon "icon.ico"
RequestExecutionLevel user
ManifestDPIAware true
InstallDir "$LOCALAPPDATA\Programs\KJConverter"
ShowInstDetails nevershow
ShowUninstDetails nevershow
AutoCloseWindow true
InstProgressFlags smooth
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "KJ converter"
VIAddVersionKey "FileDescription" "KJ converter setup"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "lacikj1026"

Var Action     ; install | remove
Var Old        ; installed version, empty when not installed
Var Latest     ; newest version on GitHub
Var Work       ; temporary folder for background work
Var Job        ; check | download
Var Ticks
Var FBig
Var FBold
Var FText
Var Page
Var LLatest
Var LStatus
Var BMain
Var BMainBox
Var LHead
Var Online     ; 1 when GitHub has a newer version than the installed one and this setup
Var BDown
Var BRemove

Page custom PanelShow
Page custom ConfirmShow
Page instfiles "" InstShow
Page custom DoneShow
UninstPage custom un.ConfirmShow
UninstPage instfiles "" un.InstShow
UninstPage custom un.DoneShow

!macro Text X Y W H FONT COLOR TEXT
  ${NSD_CreateLabel} ${X} ${Y} ${W} ${H} "${TEXT}"
  Pop $0
  SendMessage $0 ${WM_SETFONT} ${FONT} 1
  SetCtlColors $0 ${COLOR} 0A0A0A
!macroend
!define Text "!insertmacro Text"

!macro Line Y
  ${NSD_CreateLabel} 24u ${Y} 352u 1 ""
  Pop $0
  SetCtlColors $0 "" 3A3A3A
!macroend
!define Line "!insertmacro Line"

; A flat button: a focusable link on top of a filled box. The handle is left in $1.
!macro Button X W TEXT FG BG HANDLER
  ${NSD_CreateLink} ${X} 172u ${W} 22u "${TEXT}"
  Pop $1
  SendMessage $1 ${WM_SETFONT} $FBold 1
  SetCtlColors $1 ${FG} ${BG}
  ${NSD_OnClick} $1 ${HANDLER}
  ${NSD_CreateLabel} ${X} 172u ${W} 22u ""
  Pop $2
  SetCtlColors $2 "" ${BG}
  ${NSD_OnClick} $2 ${HANDLER}
  !ifdef __UNINSTALL__
    Call un.Center
  !else
    Call Center
  !endif
!macroend
!define Primary '!insertmacro Button'
!define White '0A0A0A FFFFFF'
!define Dark 'F5F5F5 2A2A2A'

!macro Shared UNP
; centres link $1 in its box $2
Function ${UNP}Center
  System::Call '*(i,i,i,i)p.r9'
  System::Call 'user32::GetWindowRect(p$2,p$9)'
  System::Call 'user32::MapWindowPoints(p0,p$Page,p$9,i2)'
  System::Call '*$9(i.r4,i.r5,i.r6,i.r7)'
  IntOp $6 $6 - $4
  IntOp $7 $7 - $5
  System::Call 'user32::GetDC(p$1)p.r8'
  System::Call 'gdi32::SelectObject(p$8,p$FBold)p.R9'
  System::Call 'user32::GetWindowTextW(p$1,w.R3,i200)'
  StrLen $R8 $R3
  System::Call 'gdi32::GetTextExtentPoint32W(p$8,wR3,iR8,p$9)'
  System::Call 'gdi32::SelectObject(p$8,pR9)'
  System::Call 'user32::ReleaseDC(p$1,p$8)'
  System::Call '*$9(i.R6,i.R7)'
  System::Free $9
  IntOp $R6 $R6 + 4
  IntOp $R4 $6 - $R6
  IntOp $R4 $R4 / 2
  IntOp $R4 $R4 + $4
  IntOp $R5 $7 - $R7
  IntOp $R5 $R5 / 2
  IntOp $R5 $R5 + $5
  System::Call 'user32::SetWindowPos(p$1,p0,iR4,iR5,iR6,iR7,i0x14)'
FunctionEnd

Function ${UNP}Skin
  ; Geist Mono, renamed so that it cannot clash with an installed copy
  InitPluginsDir
  File "/oname=$PLUGINSDIR\r.ttf" "setup-regular.ttf"
  File "/oname=$PLUGINSDIR\s.ttf" "setup-semibold.ttf"
  System::Call 'gdi32::AddFontResourceExW(w"$PLUGINSDIR\r.ttf",i0x10,p0)'
  System::Call 'gdi32::AddFontResourceExW(w"$PLUGINSDIR\s.ttf",i0x10,p0)'
  CreateFont $FBig "KJ Mono Semi" 19 400
  CreateFont $FBold "KJ Mono Semi" 9 400
  CreateFont $FText "KJ Mono" 9 400
  SetCtlColors $HWNDPARENT F5F5F5 0A0A0A
  System::Call 'dwmapi::DwmSetWindowAttribute(p$HWNDPARENT,i20,*i1,i4)'
  System::Call 'dwmapi::DwmSetWindowAttribute(p$HWNDPARENT,i35,*i0x0A0A0A,i4)' ; Windows 11: title bar in the page colour
  System::Call 'dwmapi::DwmSetWindowAttribute(p$HWNDPARENT,i34,*i0x3A3A3A,i4)'
  ; bigger window, only our own page visible
  System::Call '*(i0,i0,i400,i214)p.r9'
  System::Call 'user32::MapDialogRect(p$HWNDPARENT,p$9)'
  System::Call '*$9(i,i,i.r1,i.r2)'
  System::Call '*$9(i0,i0,ir1,ir2)'
  System::Call 'user32::GetWindowLong(p$HWNDPARENT,i-16)i.r3'
  System::Call 'user32::AdjustWindowRect(p$9,ir3,i0)'
  System::Call '*$9(i.r4,i.r5,i.r6,i.r7)'
  System::Free $9
  IntOp $6 $6 - $4
  IntOp $7 $7 - $5
  System::Call 'user32::GetSystemMetrics(i0)i.r4'
  System::Call 'user32::GetSystemMetrics(i1)i.r5'
  IntOp $4 $4 - $6
  IntOp $4 $4 / 2
  IntOp $5 $5 - $7
  IntOp $5 $5 / 2
  System::Call 'user32::SetWindowPos(p$HWNDPARENT,p0,ir4,ir5,ir6,ir7,i0x14)'
  GetDlgItem $0 $HWNDPARENT 1018
  System::Call 'user32::SetWindowPos(p$0,p0,i0,i0,ir1,ir2,i0x14)'
  StrCpy $4 0
  ${Do}
    FindWindow $4 "" "" $HWNDPARENT $4
    ${If} $4 == 0
      ${Break}
    ${EndIf}
    ${If} $4 != $0
      ShowWindow $4 ${SW_HIDE}
      ; keep them out of sight when a page turns them on again
      System::Call 'user32::SetWindowPos(p$4,p0,i-4000,i0,i0,i0,i0x15)'
    ${EndIf}
  ${Loop}
FunctionEnd

Function ${UNP}NewPage
  nsDialogs::Create 1018
  Pop $Page
  SetCtlColors $Page F5F5F5 0A0A0A
  Call ${UNP}HideButtons
FunctionEnd

Function ${UNP}HideButtons
  GetDlgItem $0 $HWNDPARENT 3
  ShowWindow $0 ${SW_HIDE}
  EnableWindow $0 0
FunctionEnd

Function ${UNP}GoNext
  SendMessage $HWNDPARENT 0x408 1 0
FunctionEnd

Function ${UNP}CloseSetup
  SendMessage $HWNDPARENT ${WM_CLOSE} 0 0
FunctionEnd

; $0 = 1 while the app is open
Function ${UNP}IsOpen
  FindWindow $0 "Chrome_WidgetWin_1" "KJ converter"
  ${If} $0 != 0
    StrCpy $0 1
  ${EndIf}
FunctionEnd

Function ${UNP}InstShow
  Call ${UNP}HideButtons
  FindWindow $0 "#32770" "" $HWNDPARENT
  SetCtlColors $0 F5F5F5 0A0A0A
  StrCpy $1 0
  ${Do}
    FindWindow $1 "" "" $0 $1
    ${If} $1 == 0
      ${Break}
    ${EndIf}
    System::Call 'user32::GetDlgCtrlID(p$1)i.r2'
    ${If} $2 != 1006
    ${AndIf} $2 != 1004
      ShowWindow $1 ${SW_HIDE}
    ${EndIf}
  ${Loop}
  System::Call '*(i,i,i,i)p.r9'
  System::Call 'user32::GetClientRect(p$HWNDPARENT,p$9)'
  System::Call '*$9(i,i,i.r2,i.r3)'
  System::Call 'user32::SetWindowPos(p$0,p0,i0,i0,ir2,ir3,i0x14)'
  System::Call '*$9(i24,i24,i352,i30)'
  System::Call 'user32::MapDialogRect(p$HWNDPARENT,p$9)'
  System::Call '*$9(i.r4,i.r5,i.r6,i.r7)'
  GetDlgItem $1 $0 1006
  System::Call 'user32::SetWindowPos(p$1,p0,ir4,ir5,ir6,ir7,i0x14)'
  SendMessage $1 ${WM_SETFONT} $FBig 1
  SetCtlColors $1 FFFFFF 0A0A0A
  ${If} $Action == "remove"
    SendMessage $1 ${WM_SETTEXT} 0 "STR:Removing KJ converter"
  ${Else}
    SendMessage $1 ${WM_SETTEXT} 0 "STR:Installing ${VERSION}"
  ${EndIf}
  System::Call '*$9(i24,i70,i352,i4)'
  System::Call 'user32::MapDialogRect(p$HWNDPARENT,p$9)'
  System::Call '*$9(i.r4,i.r5,i.r6,i.r7)'
  System::Free $9
  GetDlgItem $1 $0 1004
  System::Call 'uxtheme::SetWindowTheme(p$1,w"",w"")'
  System::Call 'user32::GetWindowLong(p$1,i-20)i.r8'
  IntOp $8 $8 & 0xFFFDFDFF
  System::Call 'user32::SetWindowLong(p$1,i-20,ir8)'
  System::Call 'user32::GetWindowLong(p$1,i-16)i.r8'
  IntOp $8 $8 & 0xFF7FFFFF
  IntOp $8 $8 | 1
  System::Call 'user32::SetWindowLong(p$1,i-16,ir8)'
  System::Call 'user32::SetWindowPos(p$1,p0,ir4,ir5,ir6,ir7,i0x34)'
  SendMessage $1 0x409 0 0xFFFFFF
  SendMessage $1 0x2001 0 0x3A3A3A
FunctionEnd

Function ${UNP}ConfirmShow
  ${If} $Action != "remove"
    Abort
  ${EndIf}
  Call ${UNP}NewPage
  ${Text} 24u 22u 352u 24u $FBig FFFFFF "Uninstall KJ converter?"
  ${Text} 24u 56u 352u 40u $FText B8B8B8 "The program and its shortcuts will be removed from this computer. Your converted files stay where they are."
  ${Text} 24u 142u 352u 22u $FText FFFFFF ""
  StrCpy $LStatus $0
  ${Primary} 24u 110u "Uninstall" ${White} ${UNP}DoRemove
  ${Primary} 142u 110u "Cancel" ${Dark} ${UNP}CancelRemove
  nsDialogs::Show
FunctionEnd

Function ${UNP}DoRemove
  Pop $0
  Call ${UNP}IsOpen
  ${If} $0 == 1
    ${NSD_SetText} $LStatus "KJ converter is open. Close it, then try again."
    Return
  ${EndIf}
  Call ${UNP}GoNext
FunctionEnd

Function ${UNP}DoneShow
  Call ${UNP}NewPage
  GetDlgItem $0 $HWNDPARENT 2 ; the window's X needs it
  EnableWindow $0 1
  System::Call 'user32::GetSystemMenu(p$HWNDPARENT,i0)p.r1'
  System::Call 'user32::EnableMenuItem(p$1,i0xF060,i0)'
  ${If} $Action == "remove"
    ${Text} 24u 22u 352u 24u $FBig FFFFFF "KJ converter was removed"
    ${Text} 24u 56u 352u 30u $FText B8B8B8 "Your converted files were not touched."
    ${Primary} 24u 110u "Close" ${White} ${UNP}CloseClick
  ${Else}
    ${Text} 24u 22u 352u 24u $FBig FFFFFF "KJ converter ${VERSION} is ready"
    ${Text} 24u 56u 352u 30u $FText B8B8B8 "You can open it from the desktop or the Start menu."
    ${Primary} 24u 150u "Open KJ converter" ${White} ${UNP}OpenApp
    ${Primary} 182u 110u "Close" ${Dark} ${UNP}CloseClick
  ${EndIf}
  nsDialogs::Show
FunctionEnd

Function ${UNP}CloseClick
  Pop $0
  Call ${UNP}GoNext
FunctionEnd

Function ${UNP}OpenApp
  Pop $0
  Exec '"$INSTDIR\KJConverter.exe"'
  Call ${UNP}GoNext
FunctionEnd
!macroend
!insertmacro Shared ""
!insertmacro Shared "un."

; ---------- setup ----------
Function .onInit
  StrCpy $Action "install"
  ReadRegStr $Old HKCU "${UN}" "DisplayVersion"
  ReadRegStr $0 HKCU "${UN}" "InstallLocation"
  ${If} $0 != ""
    StrCpy $INSTDIR $0
  ${EndIf}
  ${IfNot} ${FileExists} "$INSTDIR\KJConverter.exe"
    StrCpy $Old ""
  ${EndIf}
FunctionEnd
Function .onGUIInit
  Call Skin
FunctionEnd
Function un.onInit
  StrCpy $Action "remove"
FunctionEnd
Function un.onGUIInit
  Call un.Skin
FunctionEnd

; ---------- first panel ----------
!macro Row Y NAME VALUE
  ${Text} 24u ${Y} 96u 12u $FText 9A9A9A "${NAME}"
  ${Text} 120u ${Y} 256u 12u $FText F5F5F5 "${VALUE}"
!macroend

Function PanelShow
  ; started by the app or an older setup that has just downloaded this one
  ${GetParameters} $0
  ClearErrors
  ${GetOptions} $0 "/update" $1
  ${IfNot} ${Errors}
    ; the app that started this is still closing
    StrCpy $R1 0
    ${Do}
      Call IsOpen
      ${If} $0 != 1
        Sleep 500
        Abort
      ${EndIf}
      Sleep 250
      IntOp $R1 $R1 + 1
    ${LoopUntil} $R1 > 60
  ${EndIf}
  StrCpy $Action "install"
  StrCpy $Online 0
  Call NewPage
  ${If} $Old == ""
    ${Text} 24u 22u 352u 24u $FBig FFFFFF "KJ converter"
    !insertmacro Row 62u "Installed" "Not installed"
  ${Else}
    ${VersionCompare} "$Old" "${VERSION}" $R0 ; 0 same, 1 installed is newer, 2 installed is older
    ${If} $R0 == 2
      ${Text} 24u 22u 352u 24u $FBig FFFFFF "Update available"
    ${Else}
      ${Text} 24u 22u 352u 24u $FBig FFFFFF "KJ converter is installed"
    ${EndIf}
    StrCpy $LHead $0
    !insertmacro Row 62u "Installed" "$Old"
  ${EndIf}
  ${Line} 54u
  !insertmacro Row 78u "This setup" "${VERSION}"
  !insertmacro Row 94u "On GitHub" "Checking..."
  StrCpy $LLatest $0
  !insertmacro Row 110u "Folder" "$INSTDIR"
  ${Line} 128u
  ${Text} 24u 138u 352u 28u $FText FFFFFF ""
  StrCpy $LStatus $0
  ${If} $Old == ""
    ${Primary} 24u 110u "Install" ${White} MainClick
  ${ElseIf} $R0 == 2
    ${Primary} 24u 110u "Update" ${White} MainClick
  ${ElseIf} $R0 == 0
    ${Primary} 24u 110u "Reinstall" ${White} MainClick
  ${Else}
    ${Primary} 24u 110u "Install ${VERSION}" ${White} MainClick
  ${EndIf}
  StrCpy $BMain $1
  StrCpy $BMainBox $2
  ${Primary} 145u 110u "Download latest" ${Dark} DownClick
  StrCpy $BDown $1
  StrCpy $BRemove 0
  ${If} $Old != ""
    ${Primary} 266u 110u "Uninstall" ${Dark} RemoveClick
    StrCpy $BRemove $1
  ${EndIf}
  Call StartCheck
  nsDialogs::Show
  ${NSD_KillTimer} Tick
FunctionEnd

Function MainClick
  Pop $0
  ${If} $Job == "download"
    Return
  ${EndIf}
  Call IsOpen
  ${If} $0 == 1
    ${NSD_SetText} $LStatus "KJ converter is open. Close it, then try again."
    Return
  ${EndIf}
  ${If} $Online == 1
    Push $BMain
    Call DownClick
    Return
  ${EndIf}
  StrCpy $Action "install"
  Call GoNext
FunctionEnd

Function RemoveClick
  Pop $0
  ${If} $Job == "download"
    Return
  ${EndIf}
  StrCpy $Action "remove"
  Call GoNext
FunctionEnd
Function CancelRemove
  Pop $0
  SendMessage $HWNDPARENT 0x408 -1 0
FunctionEnd
Function un.CancelRemove
  Pop $0
  Call un.CloseSetup
FunctionEnd

; Background work runs in a hidden curl (part of Windows 10 and 11); Tick looks for its result.
Function StartCheck
  InitPluginsDir
  StrCpy $Work $PLUGINSDIR
  StrCpy $Job "check"
  StrCpy $Ticks 0
  Delete "$Work\v.txt"
  ${If} $Latest != ""
    StrCpy $Job ""
    ${NSD_SetText} $LLatest $Latest
    Return
  ${EndIf}
  ExecShell "open" "$SYSDIR\cmd.exe" '/c ""$SYSDIR\curl.exe" -s --max-time 10 -o NUL -w %{redirect_url} "${REPO}/releases/latest" > "$Work\v.tmp" & move /y "$Work\v.tmp" "$Work\v.txt""' SW_HIDE
  ${NSD_CreateTimer} Tick 300
FunctionEnd

Function DownClick
  Pop $0
  ${If} $Job == "download"
    Return
  ${EndIf}
  ${NSD_KillTimer} Tick
  StrCpy $Job "download"
  StrCpy $Ticks 0
  CreateDirectory "$TEMP\KJ converter update"
  Delete "$TEMP\KJ converter update\*.exe"
  Delete "$TEMP\KJ converter update\*.part"
  Delete "$Work\err.txt"
  ${NSD_SetText} $LStatus "Connecting to GitHub..."
  ExecShell "open" "$SYSDIR\cmd.exe" '/c ""$SYSDIR\curl.exe" -sfL -o "$TEMP\KJ converter update\setup.part" "${REPO}/releases/latest/download/${ASSET}" && move /y "$TEMP\KJ converter update\setup.part" "$TEMP\KJ converter update\${ASSET}" || echo x> "$Work\err.txt""' SW_HIDE
  ${NSD_CreateTimer} Tick 300
FunctionEnd

; GitHub is ahead of this setup: the main button now gets that version
Function OfferLatest
  ${If} $Old == ""
    StrCpy $Online 1
    ${NSD_SetText} $LStatus "Install downloads the latest version, $Latest."
    Return
  ${EndIf}
  ${VersionCompare} "$Latest" "$Old" $5
  ${If} $5 == 1
    StrCpy $Online 1
    ${NSD_SetText} $LHead "Update available"
    ${NSD_SetText} $LStatus "Update downloads and installs version $Latest."
    ShowWindow $BMain ${SW_HIDE}
    ${NSD_SetText} $BMain "Update"
    StrCpy $1 $BMain
    StrCpy $2 $BMainBox
    Call Center
    ShowWindow $BMain ${SW_SHOW}
  ${EndIf}
FunctionEnd

Function Tick
  IntOp $Ticks $Ticks + 1
  ${If} $Job == "check"
    ${If} ${FileExists} "$Work\v.txt"
      ClearErrors
      FileOpen $1 "$Work\v.txt" r
      FileRead $1 $2
      FileClose $1
      ; .../releases/tag/v1.2.3
      StrCpy $3 ""
      ${WordFind} "$2" "/tag/v" "+1}" $3
      ${If} $3 != $2
      ${AndIf} $3 != ""
        StrCpy $Latest $3
        ${VersionCompare} "$Latest" "${VERSION}" $5
        ${If} $5 == 1
          ${NSD_SetText} $LLatest "$Latest (newer than this setup)"
          Call OfferLatest
        ${Else}
          ${NSD_SetText} $LLatest $Latest
        ${EndIf}
      ${Else}
        ${NSD_SetText} $LLatest "Could not check"
      ${EndIf}
      StrCpy $Job ""
      ${NSD_KillTimer} Tick
    ${ElseIf} $Ticks > 45
      ${NSD_SetText} $LLatest "Could not check"
      StrCpy $Job ""
      ${NSD_KillTimer} Tick
    ${EndIf}
  ${ElseIf} $Job == "download"
    ${If} ${FileExists} "$Work\err.txt"
      ${NSD_KillTimer} Tick
      StrCpy $Job ""
      StrCpy $5 2
      ${If} $Old != ""
        ${VersionCompare} "$Old" "${VERSION}" $5
      ${EndIf}
      ${If} $Online == 1
      ${AndIf} $5 == 2
        StrCpy $Online 0 ; the main button falls back to the files in this setup
        ${NSD_SetText} $LStatus "The download failed. The main button now uses version ${VERSION} from this setup."
      ${Else}
        ${NSD_SetText} $LStatus "The download failed. Check your internet connection, or try again in a few minutes."
      ${EndIf}
    ${ElseIf} ${FileExists} "$TEMP\KJ converter update\${ASSET}"
      ${NSD_KillTimer} Tick
      StrCpy $Job ""
      ${NSD_SetText} $LStatus "Starting the new setup..."
      ExecShell "open" "$TEMP\KJ converter update\${ASSET}" "/update"
      Call CloseSetup
    ${Else}
      FindFirst $1 $2 "$TEMP\KJ converter update\setup.part"
      ${If} $2 != ""
        System::Call 'kernel32::CreateFileW(w"$TEMP\KJ converter update\setup.part",i0,i7,p0,i3,i0,p0)p.r3'
        System::Call 'kernel32::GetFileSizeEx(pr3,*l.r4)'
        System::Call 'kernel32::CloseHandle(pr3)'
        System::Int64Op $4 / 1000000
        Pop $4
        ${NSD_SetText} $LStatus "Downloading the latest version: $4 MB"
      ${EndIf}
      FindClose $1
    ${EndIf}
  ${EndIf}
FunctionEnd

; ---------- files ----------
!macro RemoveFiles
  RMDir /r "$INSTDIR\resources"
  RMDir /r "$INSTDIR\locales"
  Delete "$INSTDIR\*.dll"
  Delete "$INSTDIR\*.pak"
  Delete "$INSTDIR\*.bin"
  Delete "$INSTDIR\*.dat"
  Delete "$INSTDIR\*.json"
  Delete "$INSTDIR\LICENSE*"
  Delete "$INSTDIR\KJConverter.exe"
  Delete "$INSTDIR\Eltavolitas.exe" ; uninstaller of 1.0.0
  Delete "$INSTDIR\Uninstall.exe"
!macroend
!macro RemoveAll
  !insertmacro RemoveFiles
  Delete "$DESKTOP\KJ converter.lnk"
  Delete "$SMPROGRAMS\KJ converter.lnk"
  DeleteRegKey HKCU "${UN}"
  RMDir "$INSTDIR"
!macroend

Section
  SetDetailsPrint none
  ${If} $Action == "remove"
    SetOutPath "$TEMP"
    !insertmacro RemoveAll
  ${Else}
    !insertmacro RemoveFiles
    SetOutPath "$INSTDIR"
    File /r "${PAYLOAD}\*"
    WriteUninstaller "$INSTDIR\Uninstall.exe"
    CreateShortCut "$DESKTOP\KJ converter.lnk" "$INSTDIR\KJConverter.exe"
    CreateShortCut "$SMPROGRAMS\KJ converter.lnk" "$INSTDIR\KJConverter.exe"
    WriteRegStr HKCU "${UN}" "DisplayName" "KJ converter"
    WriteRegStr HKCU "${UN}" "DisplayVersion" "${VERSION}"
    WriteRegStr HKCU "${UN}" "Publisher" "lacikj1026"
    WriteRegStr HKCU "${UN}" "InstallLocation" "$INSTDIR"
    WriteRegStr HKCU "${UN}" "DisplayIcon" "$INSTDIR\KJConverter.exe"
    WriteRegStr HKCU "${UN}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
    WriteRegStr HKCU "${UN}" "URLInfoAbout" "${REPO}"
    WriteRegDWORD HKCU "${UN}" "NoModify" 1
    WriteRegDWORD HKCU "${UN}" "NoRepair" 1
  ${EndIf}
SectionEnd
Section "Uninstall"
  SetAutoClose true
  SetDetailsPrint none
  !insertmacro RemoveAll
SectionEnd
