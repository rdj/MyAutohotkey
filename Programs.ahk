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
    GroupAdd("RdjGames", game)
}

; Match Chromium builds using either executable name, plus Brave.
for _, browser in ["chrome.exe", "chromium.exe", "brave.exe"] {
    GroupAdd("RdjChromiumBrowsers", RdjExeTarget(browser))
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
    ALL := Map()

    ; Only these entries get global launch shortcuts. Other apps can
    ; still use window matching and layouts without a launch target.
    launchers := Map(
        "#^1", this.ONEPASSWORD,
        "#^c", this.TERMINAL,
        "#+c", this.TERMINAL_ADMIN,
        "#^d", this.DROPBOX,
        "#^e", this.EMACS,
        "#^g", this.CHAT_GPT,
        "#+f", this.TEAMCRAFT,
        "#^l", this.XIV_LAUNCHER,
        "#+p", this.APPLE_MUSIC,
        "#^q", this.ACT,
        "#^s", this.DISCORD,
        "#^u", this.FIREFOX,
        "#^x", this.CODEX
    )

    ;; To run a Windows Store app you need a special runTarget value
    ;; which looks like:
    ;;
    ;;   runTarget: "shell:AppsFolder\PackageFamilyName!AppId"
    ;;
    ;; You can find the AppID using Get-StartApps (Windows PowerShell):
    ;;
    ;;   Get-StartApps | Where-Object Name -like '*ChatGPT*'

    __New() {
        localAppData := EnvGet("LOCALAPPDATA")

        ;;
        ;; Launch hotkeys only, no repositioning
        ;;
        this.ALL[this.EMACS] := { exe: "emacs.exe", runTarget: A_ProgramFiles "\Emacs\emacs-30.2\bin\runemacs.exe", hide: true }
        this.ALL[this.DROPBOX] := { title: "Dropbox", exe: "Explorer.EXE", runTarget: "E:\Dropbox" }
        this.ALL[this.ONEPASSWORD] := { exe: "1Password.exe", runTarget: "shell:AppsFolder\Agilebits.1Password_amwd9z03whsfe!Agilebits.OnePassword" }
        this.ALL[this.TERMINAL] := { title: "^(?!Administrator)", exe: "WindowsTerminal.exe", runTarget: "shell:AppsFolder\Microsoft.WindowsTerminal_8wekyb3d8bbwe!App" }
        this.ALL[this.TERMINAL_ADMIN] := { title: "^Administrator", exe: "WindowsTerminal.exe", runTarget: "shell:AppsFolder\Microsoft.WindowsTerminal_8wekyb3d8bbwe!App", admin: true }
        this.ALL[this.XIV_LAUNCHER] := { exe: "XIVLauncher.exe", path: localAppData "\XIVLauncher\" }

        ;; Visible bounds in physical pixels relative to the monitor work area.
        ;; left defaults to zero. Omit w or h to fill to the right or bottom edge.
        ;; A top offset opts the app into the portrait layout.
        middleTop := 1072
        lowerTop := 1803
        middleHeight := lowerTop - middleTop

        ;; Top area
        this.ALL[this.FIREFOX] := { title: "ahk_class MozillaWindowClass", exe: "firefox.exe", path: A_ProgramFiles "\Mozilla Firefox\", top: 0, h: middleTop }

        ;; Middle area
        this.ALL[this.ACT] := { title: "^Advanced Combat Tracker", exe: "Advanced Combat Tracker.exe", path: ProgramFiles32 "\Advanced Combat Tracker\", top: middleTop, h: middleHeight }
        this.ALL[this.APPLE_MUSIC] := { title: "Apple Music", exe: "AppleMusic.exe", runTarget: "shell:AppsFolder\AppleInc.AppleMusicWin_nzyj5cx40ttqa!App", top: middleTop, h: middleHeight }
        this.ALL[this.CHAT_GPT] := { exe: "ChatGPT Classic.exe", runTarget: "shell:AppsFolder\OpenAI.ChatGPT-Desktop_2p2nqsd0c76g0!ChatGPT", top: middleTop, h: middleHeight }
        this.ALL[this.CODEX] := { exe: "ChatGPT.exe", runTarget: "shell:AppsFolder\OpenAI.Codex_2p2nqsd0c76g0!App", top: middleTop, h: middleHeight }
        this.ALL[this.TEAMCRAFT] := { title: "^(?!FFXIV Teamcraft - Alarms overlay)", exe: "FFXIV Teamcraft.exe", path: localAppData "\ffxiv-teamcraft\", top: middleTop, h: middleHeight }

        ;; Lower area
        this.ALL[this.DISCORD] := { exe: "Discord.exe", runTarget: A_AppData "\Microsoft\Windows\Start Menu\Programs\Discord Inc\Discord.lnk", top: lowerTop }
    }

    GetSpec(name) {
        spec := this.ALL.Get(name, false)
        return spec && spec.HasOwnProp("exe") && spec.exe != "" ? spec : false
    }

    IsActive(name) {
        spec := this.GetSpec(name)
        return spec ? WinActive(this.WinTarget(spec)) : 0
    }

    PortraitWorkArea() {
        ; Monitor numbers can change on reconnect. Use full display bounds for
        ; orientation and the taskbar-adjusted work area for placement.
        portraits := []
        preferred := []
        Loop MonitorGetCount() {
            MonitorGet(A_Index, &left, &top, &right, &bottom)
            width := right - left
            height := bottom - top
            if height <= width
                continue
            portraits.Push(A_Index)
            if width == 1440 && height == 2560
                preferred.Push(A_Index)
        }

        ; Only use the usual resolution to break a tie between portrait displays.
        if portraits.Length == 1
            monitor := portraits[1]
        else if preferred.Length == 1
            monitor := preferred[1]
        else
            return false

        MonitorGetWorkArea(monitor, &left, &top, &right, &bottom)
        return {left: left, top: top, right: right, bottom: bottom}
    }

    RepositionAll() {
        ; Detect and position in the same physical pixels used by DWM.
        perMonitorAware := -3
        previous := DllCall("User32\SetThreadDpiAwarenessContext", "Ptr", perMonitorAware, "Ptr")
        if !previous
            return

        try {
            try area := this.PortraitWorkArea()
            catch {
                ; A display may have disconnected during enumeration.
                TrayTip("Could not read the displays. Try Win+Ctrl+R again.", "Window layout")
                return
            }
            if !area {
                TrayTip("Could not identify a single portrait display. Windows left in place.", "Window layout")
                return
            }

            for name, spec in this.ALL {
                if !spec.HasOwnProp("top")
                    continue
                try this.FitToWorkArea(spec, area)
                catch TargetError
                    continue ; Window closed while it was being positioned.
            }
        } finally {
            DllCall("User32\SetThreadDpiAwarenessContext", "Ptr", previous, "Ptr")
        }
    }

    FitToWorkArea(spec, area) {
        hwnd := WinExist(this.WinTarget(spec))
        if !hwnd || WinGetMinMax(hwnd) != 0
            return

        areaLeft := area.left
        if spec.HasOwnProp("left") && spec.left > 0
            areaLeft += spec.left
        areaTop := area.top + spec.top
        areaRight := area.right
        areaBottom := area.bottom
        if areaLeft >= areaRight || areaTop >= areaBottom
            return
        if spec.HasOwnProp("w") && spec.w > 0
            areaRight := Min(areaRight, areaLeft + spec.w)
        if spec.HasOwnProp("h") && spec.h > 0
            areaBottom := Min(areaBottom, areaTop + spec.h)

        ; Moving between monitors can change the resize borders.
        ; Measure again after the first move to correct for that.
        frame := Buffer(16, 0)
        Loop 2 {
            WinGetPos(&x, &y, &w, &h, hwnd)
            ; DWMWA_EXTENDED_FRAME_BOUNDS excludes invisible borders.
            if ( DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", hwnd, "UInt", 9, "Ptr", frame, "UInt", 16) != 0 ) {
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
                Sleep(50)
            }
        }
    }

    BindLaunchers() {
        for key, name in this.launchers
            Hotkey(key, ObjBindMethod(this, "RunOrActivate", name))
    }

    LauncherProblems() {
        problems := ""
        apps := false
        prefix := "shell:AppsFolder\"
        for key, name in this.launchers {
            spec := this.GetSpec(name)
            if !spec {
                problems .= key " (" name ") has no program definition.`n"
                continue
            }
            target := this.RunTarget(spec)
            if InStr(target, prefix) == 1 {
                try {
                    if !apps
                        apps := ComObject("Shell.Application").NameSpace("shell:AppsFolder")
                    if apps.ParseName(SubStr(target, StrLen(prefix) + 1))
                        continue
                } catch {
                    problems .= key " could not check " target "`n"
                    continue
                }
            } else if FileExist(target) {
                continue
            }
            problems .= key " (" name ") missing " target "`n"
        }
        return problems
    }

    RunOrActivate(name, *) {
        spec := this.GetSpec(name)
        if !spec
            return

        hwnd := WinExist(this.WinTarget(spec))
        if hwnd {
            WinActivate(hwnd)
            return
        }

        verb := spec.HasOwnProp("admin") && spec.admin ? "runas" : ""
        show := spec.HasOwnProp("hide") && spec.hide ? 0 : 1 ; SW_HIDE or SW_SHOWNORMAL
        ShellRun(this.RunTarget(spec), , UserProfile, verb, show)
    }

    RunTarget(spec) {
        if spec.HasOwnProp("runTarget")
            return spec.runTarget
        return spec.HasOwnProp("path") ? spec.path spec.exe : ""
    }

    WinTarget(spec) {
        title := spec.HasOwnProp("title") ? spec.title " " : ""
        return title RdjExeTarget(spec.exe)
    }
}
