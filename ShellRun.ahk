/*
  Adapted from ShellRun by Lexikos
    requires: AutoHotkey v1.1
    license: http://creativecommons.org/publicdomain/zero/1.0/

  Credit for explaining this method goes to BrandonLive:
  http://brandonlive.com/2008/04/27/getting-the-shell-to-run-an-application-for-you-part-2-how/

  https://learn.microsoft.com/windows/win32/shell/shell-shellexecute
*/
ShellRun(params*) {
    ; Launch through the desktop's Explorer instance, even if AHK is elevated.
    windows := ComObjCreate("Shell.Application").Windows
    VarSetCapacity(hwnd, 4, 0) ; FindWindowSW takes a LONG* for the window ID.
    ; SWC_DESKTOP (8), VT_BYREF | VT_I4 (0x4003), SWFO_NEEDDISPATCH (1).
    desktop := windows.FindWindowSW(0, "", 8, ComObj(0x4003, &hwnd), 1)
    desktop.Document.Application.ShellExecute(params*)
}
