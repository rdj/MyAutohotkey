; Include during startup to initialize window targets and groups.

Apex             := RdjExeTarget("r5apex.exe")
FFXIV            := RdjExeTarget("ffxiv_dx11.exe")
FFXIV_Launcher   := RdjExeTarget("ffxivlauncher.exe")
FFXIV_Launcher64 := RdjExeTarget("ffxivlauncher64.exe")
Fortnite         := RdjExeTarget("FortniteClient-Win64-Shipping.exe")
Overwatch        := RdjExeTarget("Overwatch.exe")
Pubg             := RdjExeTarget("TslGame.exe")
Rainbow6         := RdjExeTarget("RainbowSix.exe")
Valorant         := RdjExeTarget("VALORANT-Win64-Shipping.exe")

for _, game in [Pubg, Overwatch, Fortnite, Rainbow6, Apex, Valorant] {
    GroupAdd RdjGames, %game%
}

; Match Chromium builds using either executable name, plus Brave.
for _, browser in ["chrome.exe", "chromium.exe", "brave.exe"] {
    GroupAdd RdjChromiumBrowsers, % RdjExeTarget(browser)
}

; In RegEx mode ahk_exe matches the full path. Match the literal basename.
RdjExeTarget(exe) {
    return "ahk_exe i)\\\Q" . exe . "\E$"
}

class RdjProgs {
    ACT               := "act"
    APPLE_MUSIC       := "apple_music"
    CHAT_GPT          := "chatgpt"
    CODEX             := "codex"
    DISCORD           := "discord"
    DROPBOX           := "dropbox"
    EMACS             := "emacs"
    FIREFOX           := "firefox"
    ONEPASSWORD       := "1password"
    TEAMCRAFT         := "teamcraft"
    TERMINAL          := "terminal"
    TERMINAL_ADMIN    := "terminal_admin"
    XIV_LAUNCHER      := "xivlauncher"
    ALL := {}
    ; Only these entries get global launch shortcuts. Other apps can
    ; still use window matching and layouts without a launch target.
    launchers := { "#^1": this.ONEPASSWORD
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

    __New() {
        ;;
        ;; Launch hotkeys only, no repositioning
        ;;
        this.ALL[this.EMACS] := { exe: "emacs.exe", runTarget: "%ProgramFiles%\Emacs\emacs-30.2\bin\runemacs.exe", hide: true }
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
        this.ALL[this.TEAMCRAFT] := { title: "^(?!FFXIV Teamcraft - Alarms overlay)", exe: "FFXIV Teamcraft.exe", path: "%LocalAppData%\ffxiv-teamcraft\", monitor: 2, top: middleTop, h: middleHeight }

        ;; Lower area
        this.ALL[this.DISCORD] := { exe: "Discord.exe", runTarget: "%AppData%\Microsoft\Windows\Start Menu\Programs\Discord Inc\Discord.lnk", monitor: 2, top: lowerTop }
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
        global UserProfile
        spec := this.ALL[name]
        if (!IsObject(spec) || spec.exe == "")
            return

        hwnd := WinExist(this.WinTarget(spec))
        if (hwnd) {
            WinActivate ahk_id %hwnd%
            return
        }

        verb := spec.admin ? "runas" : ""
        show := spec.hide ? 0 : 1 ; SW_HIDE or SW_SHOWNORMAL
        ShellRun(this.RunTarget(spec), , UserProfile, verb, show)
    }

    RunTarget( spec ) {
        local runTarget := spec["runTarget"]
        if ( "" == runTarget ) {
            runTarget := spec["path"] . spec["exe"]
        }
        Transform runTarget, DeRef, %runTarget%
        return runTarget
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
