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
;;; LCtrl = vkFF (usually used for laptop Fn keys)
;;; RCtrl = RCtrl
;;;
;;; This lets me distinguish between CapsLock, LCtrl, and RCtrl
;;; physical keys. The universal section maps vkFF to LCtrl, then in
;;; any section that I care about them being different I undo that
;;; mapping.
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; BEGIN AUTO-EXECUTION
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#Requires AutoHotkey v1.1.36 Unicode

;; Run this script elevated so it can control elevated windows
;#Include Elevate.ahk
;Elevate()

;; I've gone to considerable effort to remove the requirement to run
;; FFXIV mod stuff as administrator, so I'm going to stop running AHK
;; elevated. That does mean that it won't be able to switch to terminal
;; windows that are elevated, but that seems like a fine tradeoff.

#Include ShellRun.ahk
;;#Include Spotify.ahk

#KeyHistory 0
;;#KeyHistory 100
;;#InstallKeybdHook

#MenuMaskKey vkFFsc001 ; Default is Ctrl, which Emacs doesn't like

SetTitleMatchMode RegEx

#NoEnv ; Don't create AHK vars for all env vars
EnvGet AppData, APPDATA
EnvGet AllUsersProfile, AllUsersProfile
;ComSpec := A_ComSpec
EnvGet LocalAppData, LocalAppData
EnvGet ProgramData, ProgramData
EnvGet ProgramFiles32, ProgramFiles(x86)
EnvGet SystemRoot, SystemRoot
EnvGet UserProfile, UserProfile

Apex             := RdjExeTarget("r5apex.exe")
BlackOps4        := RdjExeTarget("BlackOps4.exe")
FFXIV            := RdjExeTarget("ffxiv_dx11.exe")
FFXIV_Launcher   := RdjExeTarget("ffxivlauncher.exe")
FFXIV_Launcher64 := RdjExeTarget("ffxivlauncher64.exe")
Fortnite         := RdjExeTarget("FortniteClient-Win64-Shipping.exe")
Overwatch        := RdjExeTarget("Overwatch.exe")
Pubg             := RdjExeTarget("TslGame.exe")
Rainbow6         := RdjExeTarget("RainbowSix.exe")
Valorant         := RdjExeTarget("VALORANT-Win64-Shipping.exe")
Witcher3         := RdjExeTarget("witcher3.exe")

for _, game in [Pubg, Overwatch, Fortnite, Rainbow6, BlackOps4, Apex, Valorant] {
    GroupAdd RdjGames, %game%
}

ffKeyboardMode := new FFKeyboardMode()
progs := new RdjProgs()
progs.BindLaunchers()
Menu Tray, Add, Check launch shortcuts, CheckLaunchers

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;
;;; END AUTO-EXECUTION
;;;
;;; No code -- including var init -- runs below this line.
;;;
;;; The rest of the file can only use #Directives and hotkey defs.
;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
Return

#Include FFPassword.ahk

CheckLaunchers:
    problems := progs.LauncherProblems()
    MsgBox 0, Launch shortcuts, % problems != "" ? problems : "All launch targets were found."
    Return

;; When AHK intercepts a Win+? hotkey, it sends the value from
;; #MenuMaskKey (default Ctrl) to prevent the start menu from opening.
;; We can do the same thing in just the LWin/RWin handlers to prevent
;; the start menu from coming up when a particular program is active.
;; Would be better to share the MenuMaskKey instead of duplicating it,
;; but there doesn't seem to be a way to access to the value, and the
;; #MenuMaskKey directive can't reference variables or functions.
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

RdjIndexOf( ByRef a, needle ) {
    for i, val in a {
        if ( val == needle ) {
            return i
        }
    }
}

; In RegEx mode ahk_exe matches the full path. Match the literal basename.
RdjExeTarget(exe) {
    return "ahk_exe i)\\\Q" . exe . "\E$"
}

class RdjProgs {
    ACT               := "act"
    APPLE_MUSIC       := "apple_music"
    BLIZZARD          := "blizzard"
    BLIZZARD_FRIENDS  := "blizzard_friends"
    CHAT_GPT          := "chatgpt"
    CHATTY            := "chatty"
    CHROME            := "chrome"
    CODEX             := "codex"
    CMD               := "cmd"
    CMD_ADMIN         := "cmd_admin"
    DISCORD           := "discord"
    DROPBOX           := "dropbox"
    EMACS             := "emacs"
    FIREFOX           := "firefox"
    OBS               := "obs"
    ONEPASSWORD       := "1password"
    SPOTIFY           := "spotify"
    STEAM             := "steam"
    TEAMCRAFT         := "teamcraft"
    TEAMCRAFT_OVERLAY := "teamcraft_overlay"
    TERMINAL          := "terminal"
    TERMINAL_ADMIN    := "terminal_admin"
    XIV_LAUNCHER      := "xivlauncher"
    ALL := {}
    ; Only these entries get global launch shortcuts. Other apps can
    ; still use window matching and layouts without a launch target.
    launchers := { "#^1": this.ONEPASSWORD
                 , "#^a": this.ACT
                 , "#^c": this.TERMINAL
                 , "#+c": this.TERMINAL_ADMIN
                 , "#^d": this.DROPBOX
                 , "#^e": this.EMACS
                 , "#^g": this.CHAT_GPT
                 , "#+f": this.TEAMCRAFT
                 , "#^l": this.XIV_LAUNCHER
                 , "#+p": this.APPLE_MUSIC
                 , "#^q": this.ACT
                 , "#^s": this.DISCORD
                 , "#^u": this.FIREFOX
                 , "#^x": this.CODEX }

    ;; To run a Windows Store app you need a special runTarget value
    ;; which looks like:
    ;;
    ;;   runTarget: "shell:AppsFolder\PackageFamilyName!AppId"
    ;;
    ;; You can find the AppID using Get-StartApps (Windows PowerShell):
    ;;
    ;;   Get-StartApps | Where-Object Name -like '*ChatGPT*'

    ;; This is a mess, but AHK's version of line continutation is
    ;; pretty funky and ill-suited to formatting this reasonably
    __New() {
        ;; Browser shortcuts only, no launcher or layout.
        this.ALL[this.CHROME] := { title: "^(?!FFXIV Crafting Optimizer)", exe: "chrome.exe" }

        ;;
        ;; Launch hotkeys only, no repositioning
        ;;
        this.ALL[this.EMACS] := { exe: "emacs.exe", runTarget: "%ProgramFiles%\Emacs\emacs-30.2\bin\runemacs.exe", hide: true }
        this.ALL[this.CMD] := { title: "^(?!Administrator)", exe:"cmd.exe", path: "%SystemRoot%\system32\" }
        this.ALL[this.CMD_ADMIN] := { title: "Administrator", exe:"cmd.exe", path: "%SystemRoot%\system32\", admin: true }
        this.ALL[this.DROPBOX] := { title: "Dropbox", exe: "Explorer.EXE", runTarget: "E:\Dropbox" }
        this.ALL[this.ONEPASSWORD] := { exe: "1Password.exe", runTarget: "shell:AppsFolder\Agilebits.1Password_amwd9z03whsfe!Agilebits.OnePassword" }
        this.ALL[this.TERMINAL] := { title: "^(?!Administrator)", exe:"WindowsTerminal.exe", runTarget: "shell:AppsFolder\Microsoft.WindowsTerminal_8wekyb3d8bbwe!App" }
        this.ALL[this.TERMINAL_ADMIN] := { title: "^Administrator", exe:"WindowsTerminal.exe", runTarget: "shell:AppsFolder\Microsoft.WindowsTerminal_8wekyb3d8bbwe!App", admin: true }
        this.ALL[this.XIV_LAUNCHER] := { exe: "XIVLauncher.exe", path: "%LocalAppData%\XIVLauncher\" }

        ;; Visible bounds in physical pixels relative to the monitor work area.
        ;; left defaults to zero. Omit w or h to fill to the right or bottom edge.
        ;; Monitor 2 is the 1440x2560 portrait display.
        middleTop := 1072
        lowerTop := 1803
        middleHeight := lowerTop - middleTop

        ;; Top area
        this.ALL[this.FIREFOX] := { title: "ahk_class MozillaWindowClass", exe: "firefox.exe", path: "%ProgramFiles%\Mozilla Firefox\", monitor: 2, top: 0, h: middleTop }

        ;; Middle area
        this.ALL[this.ACT] := { title: "^Advanced Combat Tracker", exe: "Advanced Combat Tracker.exe", path: "%ProgramFiles32%\Advanced Combat Tracker\", monitor: 2, top: middleTop, h: middleHeight }
        this.ALL[this.APPLE_MUSIC] := { title: "Apple Music", exe: "AppleMusic.exe", runTarget: "shell:AppsFolder\AppleInc.AppleMusicWin_nzyj5cx40ttqa!App", monitor: 2, top: middleTop, h: middleHeight }
        this.ALL[this.CHAT_GPT] := { exe: "ChatGPT Classic.exe", runTarget: "shell:AppsFolder\OpenAI.ChatGPT-Desktop_2p2nqsd0c76g0!ChatGPT", monitor: 2, top: middleTop, h: middleHeight }
        this.ALL[this.CODEX] := { exe: "ChatGPT.exe", runTarget: "shell:AppsFolder\OpenAI.Codex_2p2nqsd0c76g0!App", monitor: 2, top: middleTop, h: middleHeight }
        this.ALL[this.SPOTIFY] := { title: "^.", exe: "Spotify.exe", monitor: 2, top: middleTop, h: middleHeight }
        this.ALL[this.TEAMCRAFT] := { title: "^(?!FFXIV Teamcraft - Alarms overlay)", exe: "FFXIV Teamcraft.exe", path: "%LocalAppData%\ffxiv-teamcraft\", monitor: 2, top: middleTop, h: middleHeight }
        this.ALL[this.OBS] := { exe: "obs64.exe", monitor: 2, top: 985, h: 500 }

        ;; Lower area
        this.ALL[this.DISCORD] := { exe: "Discord.exe", runTarget: "%AppData%\Microsoft\Windows\Start Menu\Programs\Discord Inc\Discord.lnk", monitor: 2, top: lowerTop }

        ;; Disabled layouts
        ; this.ALL[this.BLIZZARD] := { title: "Blizzard Battle[.]net", exe: "Battle.net.exe", runTarget: "%ProgramFiles32%\Battle.net\Battle.net Launcher.exe", monitor: 2, top: middleTop, h: middleHeight }
        ; this.ALL[this.BLIZZARD_FRIENDS] := { title: "Friends", exe: "Battle.net.exe", monitor: 2, left: 1440 - 320, top: middleTop, w: 320, h: middleHeight }
        ; this.ALL[this.CHATTY] := { exe: "Chatty.exe", title: "Chatty", path: "%ProgramFiles32%\Chatty\", monitor: 2, top: lowerTop }
        ; this.ALL[this.STEAM] := { title: "Friends", exe: "steamwebhelper.exe", runTarget: "%ProgramFiles32%\Steam\Steam.exe", monitor: 2, top: middleTop, w: 320, h: middleHeight }
        ; this.ALL[this.TEAMCRAFT_OVERLAY] := { title: "^FFXIV Teamcraft - Alarms overlay$", exe: "FFXIV Teamcraft.exe", monitor: 1, left: 1874, top: 0, w: 300, h: 240 }
    }

    IsActive( name ) {
        local spec := this.ALL[name]
        if (!IsObject(spec) || spec.exe == "")
            return 0
        return WinActive(this.WinTarget(spec))
    }

    RepositionAll() {
        for name, spec in this.ALL {
            if ( spec.monitor ) {
                this.FitToWorkArea( spec )
            }
        }
    }

    FitToWorkArea( spec ) {
        local hwnd := WinExist( this.WinTarget( spec ) )
        if ( !hwnd ) {
            return
        }
        WinGet state, MinMax, ahk_id %hwnd%
        if ( state != 0 ) {
            return
        }

        ; DWM reports physical pixels. Use the same units for SysGet,
        ; WinGetPos and SetWindowPos, then restore AHK's DPI context.
        local perMonitorAware := -3
        local previous := DllCall("User32\SetThreadDpiAwarenessContext", "Ptr", perMonitorAware, "Ptr")
        if ( !previous ) {
            return
        }
        try {
            SysGet area, MonitorWorkArea, % spec.monitor
            if ( areaLeft == "" ) {
                return
            }
            if ( spec.left > 0 ) {
                areaLeft += spec.left
            }
            areaTop += spec.top
            if ( areaLeft >= areaRight || areaTop >= areaBottom ) {
                return
            }
            if ( spec.w > 0 ) {
                areaRight := Min(areaRight, areaLeft + spec.w)
            }
            if ( spec.h > 0 ) {
                areaBottom := Min(areaBottom, areaTop + spec.h)
            }

            ; Moving between monitors can change the resize borders.
            ; Measure again after the first move to correct for that.
            VarSetCapacity(frame, 16, 0)
            Loop 2 {
                WinGetPos x, y, w, h, ahk_id %hwnd%
                ; DWMWA_EXTENDED_FRAME_BOUNDS excludes invisible borders.
                if ( DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", hwnd, "UInt", 9, "Ptr", &frame, "UInt", 16) != 0 ) {
                    return
                }
                left := NumGet(frame, 0, "Int")
                top := NumGet(frame, 4, "Int")
                right := NumGet(frame, 8, "Int")
                bottom := NumGet(frame, 12, "Int")
                if ( left == areaLeft && top == areaTop && right == areaRight && bottom == areaBottom ) {
                    return
                }
                x += areaLeft - left
                y += areaTop - top
                w += (areaRight - areaLeft) - (right - left)
                h += (areaBottom - areaTop) - (bottom - top)

                ; When a border crosses a DPI boundary, Windows can rescale
                ; a combined move and resize. Do them separately, keeping
                ; the current Z order and focus (SWP_NOZORDER | SWP_NOACTIVATE).
                flags := 0x0004 | 0x0010
                DllCall("User32\SetWindowPos", "Ptr", hwnd, "Ptr", 0, "Int", x, "Int", y
                    , "Int", 0, "Int", 0, "UInt", flags | 0x0001) ; SWP_NOSIZE
                DllCall("User32\SetWindowPos", "Ptr", hwnd, "Ptr", 0, "Int", 0, "Int", 0
                    , "Int", w, "Int", h, "UInt", flags | 0x0002) ; SWP_NOMOVE
                if ( A_Index == 1 ) {
                    Sleep 50
                }
            }
        } finally {
            DllCall("User32\SetThreadDpiAwarenessContext", "Ptr", previous, "Ptr")
        }
    }

    BindLaunchers() {
        for key, name in this.launchers {
            callback := ObjBindMethod(this, "RunOrActivate", name)
            Hotkey %key%, % callback
        }
    }

    LauncherProblems() {
        local problems := "", apps, target, key, name, spec
        local prefix := "shell:AppsFolder\"
        for key, name in this.launchers {
            spec := this.ALL[name]
            if (!IsObject(spec) || spec.exe == "") {
                problems .= key . " (" . name . ") has no program definition.`n"
                continue
            }
            target := this.RunTarget(spec)
            if (InStr(target, prefix) == 1) {
                try {
                    if (!apps)
                        apps := ComObjCreate("Shell.Application").NameSpace("shell:AppsFolder")
                    if (apps.ParseName(SubStr(target, StrLen(prefix) + 1)))
                        continue
                } catch e {
                    problems .= key . " could not check " . target . "`n"
                    continue
                }
            } else if (FileExist(target)) {
                continue
            }
            problems .= key . " (" . name . ") missing " . target . "`n"
        }
        return problems
    }

    RunOrActivate( name, hotkey := "" ) {
        local spec := this.ALL[name]
        if ( "" == spec ) {
            return
        }
        if ( local hwnd := WinExist( this.WinTarget( spec ) ) ) {
            WinActivate ahk_id %hwnd%
        }
        else {
            ; nShowCmd values are documented here:
            ; https://docs.microsoft.com/en-us/windows/win32/api/shellapi/nf-shellapi-shellexecutea
            local nShowCmd := 1 ; SW_SHOWNORMAL
            if ( spec.hide ) {
                nShowCmd := 0 ; SW_HIDE
            }
            local operation
            if ( spec.admin ) {
                operation := "runas"
            }
            ; Since this script runs elevated, any command executed
            ; with Run would also run elevated. By using ShellRun,
            ; commands run with limited permissions unless we use the
            ; runas operation.
            ShellRun( this.RunTarget( spec ), , UserProfile, operation, nShowCmd )
        }
    }

    RunTarget( spec ) {
        local runTarget := spec["runTarget"]
        if ( "" == runTarget ) {
            runTarget := spec["path"] . spec["exe"]
        }
        Transform runTarget, DeRef, %runTarget%
        return runTarget
    }

    SendTo( name, keys ) {
        local spec := this.ALL[name]
        if ( "" == spec ) {
            return
        }
        if ( local hwnd := WinExist( this.WinTarget( spec ) ) ) {
            ControlSend ,,%keys%,ahk_id %hwnd%
        }
    }

    WinTarget( spec ) {
        local target := ""
        if ( "" != spec["title"] ) {
            target := spec["title"] . " "
        }
        target := target . RdjExeTarget(spec.exe)
        return target
    }

    ; Default behavior when accessing a non-existent property on an
    ; object is just to return blank, which defeats the whole purpose
    ; of using pseudo-constants for the program keys
    __Get( aName ) {
        MsgBox Non-existant property: %aName%
    }
}

class FFKeyboardMode {
    static MODE_DEFAULT := ""
    static MODE_NUMPAD := "NUMPAD"
    static MODE_FISHING := "FISHING"
;    static ALL_MODES := [ FFKeyboardMode.MODE_DEFAULT, FFKeyboardMode.MODE_NUMPAD, FFKeyboardMode.MODE_FISHING ]
    static ALL_MODES := [ FFKeyboardMode.MODE_DEFAULT, FFKeyboardMode.MODE_NUMPAD ]

    _currentMode := FFKeyboardMode.MODE_DEFAULT
    CurrentMode[] {
        get {
            return this._currentMode
        }
    }

    IsDefault[] {
        get {
            return this._currentMode == FFKeyboardMode.MODE_DEFAULT
        }
    }

    IsFishing[] {
        get {
            return this._currentMode == FFKeyboardMode.MODE_FISHING
        }
    }

    IsNumpad[] {
        get {
            return this._currentMode == FFKeyboardMode.MODE_NUMPAD
        }
    }

    Cycle() {
        local currentModeIndex := RdjIndexOf( FFKeyboardMode.ALL_MODES, this._currentMode )
        local nextIndex := Mod( currentModeIndex, FFKeyboardMode.ALL_MODES.Length() ) + 1
        this._currentMode := FFKeyboardMode.ALL_MODES[nextIndex]
        if ( this.IsDefault ) {
            RdjModeWindow()
        }
        else {
            RdjModeWindow( this.CurrentMode . " MODE" )
        }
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
  ;;#PgUp:: spotifyKey("^{Up}")
  ;;#PgDn:: spotifyKey("^{Down}")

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

#If progs.IsActive( progs.CHROME ) || progs.IsActive( progs.FIREFOX )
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

#If WinActive( BlackOps4 )
  ;; Physical LCtrl becomes CapsLock. CapsLock is still LCtrl.
  vkFF::CapsLock
#If

#If WinActive( Witcher3 )
  vk07:: ; Xbox guide button
    Send {F5 Down}
    Sleep 10
    Send {F5 Up}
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

  ;; At one point I guess I had Ctrl+Shift+Alt shortcuts in FFXIV and
  ;; had Left Control and the "Apps Key" sending that modifier. But I
  ;; haven't had a keyboard with an Apps Key in ages, and I don't have
  ;; any CSA bindings, so I'm commenting that all out.

  ;; Physical LCtrl becomes Ctrl+Shift+Alt. CapsLock is still LCtrl.
  ; vkFF::
  ; *vkFF::
  ;   SetKeyDelay -1
  ;   Send {Blind}{Ctrl DownTemp}{Shift DownTemp}{Alt DownTemp}
  ;   Return
  ; *vkFF up::
  ;   SetKeyDelay -1
  ;   Send {Blind}{Ctrl Up}{Shift Up}{Alt Up}
  ;   Return

  ; *AppsKey::
  ;   SetKeyDelay -1
  ;   Send {Blind}{Ctrl DownTemp}{Shift DownTemp}{Alt DownTemp}
  ;   Return
  ; *AppsKey up::
  ;   SetKeyDelay -1
  ;   Send {Blind}{Ctrl Up}{Shift Up}{Alt Up}
  ;   Return

  ;; Sometimes I hit Tab to try to switch targets in game while I have
  ;; my AppsKey modifier down, so we don't want that switching programs
  ;; ^!+Tab:: Send {Tab}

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
  ;; #Right:: Send !{F2} ; Mutes in-game audio

  #Space:: ffKeyboardMode.Cycle()

  #1:: SendRaw 
  #2:: SendRaw 
  #3:: SendRaw 
  #4:: SendRaw 
  #5:: SendRaw 
  #6:: SendRaw 
  #n:: SendRaw ñ
  #=:: SendRaw ⇔
#If

#If WinActive( FFXIV ) && ffKeyboardMode.IsFishing
  Space:: Send 1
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
