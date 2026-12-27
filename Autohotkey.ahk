;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; Autohotkey.ahk
;;; Targets AutoHotkey v1.1.36+ Unicode
;;; Ryan D Johnson
;;;
;;; #Win ^Ctrl !Alt +Shift
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; CapsLock, Control, vkFF
;;;
;;; Windows registry changes keycodes thus:
;;;
;;; CapsLock = LCtrl
;;; LCtrl = vkFF
;;; RCtrl = RCtrl
;;;
;;; The universal vkFF::LCtrl mapping restores the physical left
;;; Control key while keeping its key code distinct from CapsLock.
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; BEGIN AUTO-EXECUTION
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#Requires AutoHotkey v1.1.36 Unicode

#Include ShellRun.ahk

#KeyHistory 0

#MenuMaskKey vkFFsc001 ; Default is Ctrl, which Emacs doesn't like

SetTitleMatchMode RegEx

#NoEnv ; Read environment variables explicitly.
EnvGet AppData, APPDATA
EnvGet LocalAppData, LocalAppData
EnvGet ProgramFiles32, ProgramFiles(x86)
EnvGet UserProfile, UserProfile

#Include Programs.ahk

ffKeyboardMode := new FFKeyboardMode()
progs := new RdjProgs()
progs.BindLaunchers()
Menu Tray, Add, Check launch shortcuts, CheckLaunchers

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; END AUTO-EXECUTION
;;;
;;; The return below ends startup. Hotkeys and menu items run on demand.
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
Return

#Include FFPassword.ahk

CheckLaunchers:
    problems := progs.LauncherProblems()
    MsgBox 0, Launch shortcuts, % problems != "" ? problems : "All launch targets were found."
    Return

;; Keep this key in sync with #MenuMaskKey to suppress the Start menu
;; when a game intercepts the Windows key.
RdjDisableStartMenu() {
    Send {Blind}{vkFFsc001}
}

RdjModeWindow( title := "" ) {
  if ( title != "" ) {
    Progress B ZH0 Y0, %title%
  }
  else {
    Progress off
  }
}

class FFKeyboardMode {
    IsNumpad := false

    Toggle() {
        this.IsNumpad := !this.IsNumpad
        RdjModeWindow(this.IsNumpad ? "NUMPAD MODE" : "")
    }
}

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; Universal hotkeys
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
#If
  vkFF::LCtrl

  #F8:: Send {Media_Play_Pause}
  #F10:: Send {Volume_Mute}
  #F11:: Send {Volume_Down}
  #F12:: Send {Volume_Up}

  #^0:: ShellRun( "powershell", "-ExecutionPolicy Bypass -File ./Scripts/Toggle-HDR.ps1", UserProfile, , 0 )
  #^r:: progs.RepositionAll()

  #+e:: Edit
  #+r:: Reload
  ;; Voicemeeter: restart audio engine
  #+v:: ShellRun( ProgramFiles32 . "\VB\Voicemeeter\voicemeeterpro_x64.exe", "-r", UserProfile, , 0 )
#If

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; Program-specific hotkeys
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#If progs.IsActive( progs.FIREFOX ) || WinActive("ahk_group RdjChromiumBrowsers")
  ;; Disable back/forward mouse buttons in browsers
  XButton1:: Return
  XButton2:: Return

  ;; Mac-style keybinds for cycling through browser tabs
  !+[:: Send +^{Tab}
  !+]:: Send ^{Tab}
#If

;; Common Games
#If WinActive("ahk_group RdjGames")

  ~LWin:: RdjDisableStartMenu()
  ~RWin:: RdjDisableStartMenu()
  !Tab:: return ; disable alt-tab

  *Down:: Send {Media_Play_Pause}
  *Up:: Send {Media_Next}

  #^k::
    ; Focus may have changed since #If ran. Only target the checked game.
    gameHwnd := WinActive("ahk_group RdjGames")
    if (gameHwnd) {
        WinGet gamePid, PID, ahk_id %gameHwnd% ahk_group RdjGames
        if (gamePid)
            Process Close, %gamePid%
    }
    Return
#If

#If WinActive( FFXIV_Launcher ) || WinActive( FFXIV_Launcher64 )
  `::
    launcher := WinActive(FFXIV_Launcher)
    FFLogin(launcher ? launcher : WinActive(FFXIV_Launcher64), true)
    Return
#If

#If progs.IsActive( progs.XIV_LAUNCHER )
  `:: FFLogin(progs.IsActive(progs.XIV_LAUNCHER))
#If

#If WinActive( FFXIV )
  ~LWin:: RdjDisableStartMenu()
  ~RWin:: RdjDisableStartMenu()

  #F1:: Send {numpadAdd}
  #q:: Send {numpad7}
  #w:: Send {numpad8}
  #i:: Send {numpad8}
  #e:: Send {numpad9}

  #a:: Send {numpad4}
  #j:: Send {numpad4}
  #s:: Send {numpad2}
  #k:: Send {numpad2}
  #d:: Send {numpad6}
  #l:: Send {numpad6}
  #f:: Send {numpad0}

  #z:: Send {numpad1}
  #x:: Send {numpadDot}
  #c:: Send {numpad3}
  #v:: Send {numpadMult}

  #^q:: Send ^{numpad7}
  #^w:: Send ^{numpad8}
  #^e:: Send ^{numpad9}

  #^a:: Send ^{numpad4}
  #^s:: Send ^{numpad2}
  #^d:: Send ^{numpad6}
  #^f:: Send {numpad0}

  #^z:: Send ^{numpad1}
  #^x:: Send {numpadDot}
  #^c:: Send ^{numpad3}
  #^v:: Send {numpadMult}

  #Down:: Send {Media_Play_Pause}
  #Up:: Send {Media_Next}

  #Space:: ffKeyboardMode.Toggle()

  #1:: SendRaw 
  #2:: SendRaw 
  #3:: SendRaw 
  #4:: SendRaw 
  #5:: SendRaw 
  #6:: SendRaw 
  #n:: SendRaw ñ
  #=:: SendRaw ⇔
#If

#If WinActive( FFXIV ) && ffKeyboardMode.IsNumpad
  q:: Send {numpad7}
  w:: Send {numpad8}
  e:: Send {numpad9}

  a:: Send {numpad4}
  s:: Send {numpad2}
  d:: Send {numpad6}
  f:: Send {numpad0}

  i:: Send {numpad8}
  j:: Send {numpad4}
  k:: Send {numpad2}
  l:: Send {numpad6}

  z:: Send {numpad1}
  x:: Send {numpadDot}
  c:: Send {numpad3}
  v:: Send {numpadMult}
#If

#include DisableOfficeKey.ahk
