; Schutz vor einer zweiten Installation an einem anderen Ort (z. B. Netzlaufwerk und C:).
; Die Verzeichnisseite laesst sich bei einem manuell gestarteten Installer nicht ausblenden
; (electron-builder ueberspringt sie nur bei --updated). Deshalb:
;  1. Beim Start wird der Pfad einer vorhandenen Installation vorbelegt. Gesucht wird in HKCU und HKLM,
;     denn eine Installation "fuer alle Benutzer" steht nur in HKLM.
;  2. Waehlt der Benutzer trotzdem einen anderen Pfad, fragt eine Seite ohne Oberflaeche nach.
!macro customInit
  ReadRegStr $R8 SHELL_CONTEXT "${INSTALL_REGISTRY_KEY}" InstallLocation
  StrCmp $R8 "" 0 svwsInitGefunden
  ReadRegStr $R8 HKCU "${INSTALL_REGISTRY_KEY}" InstallLocation
  StrCmp $R8 "" 0 svwsInitGefunden
  ReadRegStr $R8 HKLM "${INSTALL_REGISTRY_KEY}" InstallLocation
  svwsInitGefunden:
  StrCmp $R8 "" svwsInitEnde
  StrCpy $INSTDIR "$R8"
  svwsInitEnde:
!macroend

!macro customPageAfterChangeDir
  Function svwsPruefeInstallationsPfad
    ReadRegStr $R0 SHELL_CONTEXT "${INSTALL_REGISTRY_KEY}" InstallLocation
    StrCmp $R0 "" 0 svwsPfadPruefen
    ReadRegStr $R0 HKCU "${INSTALL_REGISTRY_KEY}" InstallLocation
    StrCmp $R0 "" 0 svwsPfadPruefen
    ReadRegStr $R0 HKLM "${INSTALL_REGISTRY_KEY}" InstallLocation
    StrCmp $R0 "" svwsPfadOk
    svwsPfadPruefen:
    StrCmp $INSTDIR $R0 svwsPfadOk
    StrCmp "$INSTDIR\${APP_FILENAME}" $R0 svwsPfadOk
    MessageBox MB_YESNO|MB_ICONEXCLAMATION "SVWS Tools ist bereits installiert in:$\r$\n$R0$\r$\n$\r$\nDort aktualisieren?$\r$\n$\r$\nJa = vorhandene Installation aktualisieren (empfohlen)$\r$\nNein = zusaetzlich nach $INSTDIR installieren (zweite Installation)" IDNO svwsPfadOk
    StrCpy $INSTDIR "$R0"
    svwsPfadOk:
    Abort
  FunctionEnd

  Page custom svwsPruefeInstallationsPfad
!macroend
