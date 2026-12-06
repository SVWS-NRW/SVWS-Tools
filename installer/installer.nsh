; Bei vorhandener Installation: Verzeichnisseite (und Lizenz-/Modusseite) ueberspringen.
; Das Zielverzeichnis bleibt der bisherige Pfad (InstallLocation), damit ein erneutes
; Ausfuehren des Installers das Update am selben Ort durchfuehrt und keine zweite
; Installation an einem anderen Pfad entsteht.
!macro customInit
  ReadRegStr $R9 SHELL_CONTEXT "${INSTALL_REGISTRY_KEY}" InstallLocation
  ${if} $R9 != ""
    ${ifNot} ${isUpdated}
      StrCpy $CMDLINE "$CMDLINE --updated"
    ${endIf}
    StrCpy $INSTDIR "$R9"
  ${endIf}
!macroend
