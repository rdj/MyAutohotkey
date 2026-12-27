;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; Autohotkey.ahk
;;; Targets 64-bit AutoHotkey v2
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

#Requires AutoHotkey v2.0 64-bit
#Include ShellRun.ahk
#Include FFPassword.ahk

KeyHistory(0)
A_MenuMaskKey := "vkFFsc001" ; Default is Ctrl, which Emacs doesn't like
SetTitleMatchMode("RegEx")
SendMode("Event") ; Preserve v1 key timing, especially in games.

ProgramFiles32 := EnvGet("ProgramFiles(x86)")
UserProfile := EnvGet("USERPROFILE")

#Include Programs.ahk

ffMode := FFKeyboardMode()
progs := RdjProgs()
progs.BindLaunchers()
A_TrayMenu.Add("Check launch shortcuts", CheckLaunchers)

CheckLaunchers(*) {
    problems := progs.LauncherProblems()
    MsgBox(problems != "" ? problems : "All launch targets were found.", "Launch shortcuts")
}

RdjDisableStartMenu() {
    Send("{Blind}{" A_MenuMaskKey "}")
}

class FFKeyboardMode {
    IsNumpad := false

    __New() {
        this.indicator := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
        this.indicator.AddText("Center w200", "NUMPAD MODE")
    }

    Toggle() {
        this.IsNumpad := !this.IsNumpad
        if this.IsNumpad
            this.indicator.Show("NoActivate xCenter y0")
        else
            this.indicator.Hide()
    }
}

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; Universal hotkeys
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
#HotIf
  vkFF::LCtrl

  #F8:: Send("{Media_Play_Pause}")
  #F10:: Send("{Volume_Mute}")
  #F11:: Send("{Volume_Down}")
  #F12:: Send("{Volume_Up}")

  #^0:: ShellRun( "powershell", "-ExecutionPolicy Bypass -File ./Scripts/Toggle-HDR.ps1", UserProfile, , 0 )
  #^r:: progs.RepositionAll()

  #+e:: Edit()
  #+r:: Reload()
  ;; Voicemeeter: restart audio engine
  #+v:: ShellRun( ProgramFiles32 . "\VB\Voicemeeter\voicemeeterpro_x64.exe", "-r", UserProfile, , 0 )
#HotIf

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; Program-specific hotkeys
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#HotIf progs.IsActive( progs.FIREFOX ) || WinActive("ahk_group RdjChromiumBrowsers")
  ;; Disable back/forward mouse buttons in browsers
  XButton1:: return
  XButton2:: return

  ;; Mac-style keybinds for cycling through browser tabs
  !+[:: Send("+^{Tab}")
  !+]:: Send("^{Tab}")
#HotIf

;; Common Games
#HotIf WinActive("ahk_group RdjGames")

  ~LWin:: RdjDisableStartMenu()
  ~RWin:: RdjDisableStartMenu()
  !Tab:: return ; disable alt-tab

  *Down:: Send("{Media_Play_Pause}")
  *Up:: Send("{Media_Next}")

  #^k:: {
    ; Focus may have changed since #HotIf ran. Only target the checked game.
    gameHwnd := WinActive("ahk_group RdjGames")
    if gameHwnd {
        try {
            gamePid := WinGetPID("ahk_id " gameHwnd " ahk_group RdjGames")
            if gamePid
                ProcessClose(gamePid)
        } catch TargetError {
            ; The game closed before the shortcut could finish.
        }
    }
  }
#HotIf

#HotIf WinActive( FFXIV_Launcher ) || WinActive( FFXIV_Launcher64 )
  `:: {
    launcher := WinActive(FFXIV_Launcher)
    FFLogin(launcher ? launcher : WinActive(FFXIV_Launcher64), true)
  }
#HotIf

#HotIf progs.IsActive( progs.XIV_LAUNCHER )
  `:: FFLogin(progs.IsActive(progs.XIV_LAUNCHER))
#HotIf

#HotIf WinActive( FFXIV )
  ~LWin:: RdjDisableStartMenu()
  ~RWin:: RdjDisableStartMenu()

  #F1:: Send("{numpadAdd}")
  #q:: Send("{numpad7}")
  #w:: Send("{numpad8}")
  #i:: Send("{numpad8}")
  #e:: Send("{numpad9}")

  #a:: Send("{numpad4}")
  #j:: Send("{numpad4}")
  #s:: Send("{numpad2}")
  #k:: Send("{numpad2}")
  #d:: Send("{numpad6}")
  #l:: Send("{numpad6}")
  #f:: Send("{numpad0}")

  #z:: Send("{numpad1}")
  #x:: Send("{numpadDot}")
  #c:: Send("{numpad3}")
  #v:: Send("{numpadMult}")

  #^q:: Send("^{numpad7}")
  #^w:: Send("^{numpad8}")
  #^e:: Send("^{numpad9}")

  #^a:: Send("^{numpad4}")
  #^s:: Send("^{numpad2}")
  #^d:: Send("^{numpad6}")
  #^f:: Send("{numpad0}")

  #^z:: Send("^{numpad1}")
  #^x:: Send("{numpadDot}")
  #^c:: Send("^{numpad3}")
  #^v:: Send("{numpadMult}")

  #Down:: Send("{Media_Play_Pause}")
  #Up:: Send("{Media_Next}")

  #Space:: ffMode.Toggle()

  #1:: SendText("")
  #2:: SendText("")
  #3:: SendText("")
  #4:: SendText("")
  #5:: SendText("")
  #6:: SendText("")
  #n:: SendText("ñ")
  #=:: SendText("⇔")
#HotIf

#HotIf WinActive( FFXIV ) && ffMode.IsNumpad
  q:: Send("{numpad7}")
  w:: Send("{numpad8}")
  e:: Send("{numpad9}")

  a:: Send("{numpad4}")
  s:: Send("{numpad2}")
  d:: Send("{numpad6}")
  f:: Send("{numpad0}")

  i:: Send("{numpad8}")
  j:: Send("{numpad4}")
  k:: Send("{numpad2}")
  l:: Send("{numpad6}")

  z:: Send("{numpad1}")
  x:: Send("{numpadDot}")
  c:: Send("{numpad3}")
  v:: Send("{numpadMult}")
#HotIf

#Include DisableOfficeKey.ahk
