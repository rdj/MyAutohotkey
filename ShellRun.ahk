; https://learn.microsoft.com/windows/win32/shell/shell-shellexecute
ShellRun(params*) {
    ; Launch through the desktop's Explorer instance, even if AHK is elevated.
    windows := ComObject("Shell.Application").Windows
    hwnd := Buffer(4, 0) ; FindWindowSW takes a LONG* for the window ID.
    ; SWC_DESKTOP (8), VT_BYREF | VT_I4 (0x4003), SWFO_NEEDDISPATCH (1).
    desktop := windows.FindWindowSW(0, "", 8, ComValue(0x4003, hwnd.Ptr), 1)
    desktop.Document.Application.ShellExecute(params*)
}
