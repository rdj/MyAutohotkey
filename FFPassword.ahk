;; FFPassword.ahk
;
; Both launchers use the local TOTP helper configured in FFCode().
; The official launcher also reads the password from Windows Credential
; Manager. XIVLauncher receives only the one-time code.
;
; Here are three reasonable ways to store your password in the Windows
; Credential Manager so that it can be used by this function:
;
;   ## Using the command line
;   cmdkey /generic:ffxiv /user:ffxiv /pass
;   (enter your password at the prompt)
;
;   ## Using the legacy Win2k UI
;   1. Run "rundll32.exe keymgr.dll, KRShowKeyMgr"
;   2. Choose "Add..."
;   3. Enter "ffxiv" for "Log on to" and "User name"
;   4. Enter your password in the password field
;   5. Choose "A Web site or program credential"
;
;   ## Using the Windows 10 Credential Manager UI
;   1. Search for "Credential Manager" from start menu
;   2. Choose "Windows Credentials"
;   3. Choose "Add a generic credential"
;   4. Enter "ffxiv" for "Internet or network address" and "User name"
;   5. Enter your password in the password field
;
; Include this file in the main script with
;
;   #Include FFPassword.ahk
;
; FFLogin takes the active launcher HWND and fills the one-time code.
; Pass true as its second argument to fill the password first.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;
; DllCall is used to invoke the CredRead API, defined in WinCred.h:
;
; BOOL CredReadW(
;   _In_  LPCWSTR     TargetName,
;   _In_  DWORD       Type,
;   _In_  DWORD       Flags,
;   _Out_ PCREDENTIAL *Credential
; );
;
; VOID CredFree(
;   _In_ PVOID Buffer
; );
;
; typedef struct _CREDENTIALW {
;  0       DWORD                 Flags;
;  4       DWORD                 Type;
;  8       LPWSTR                TargetName;
;  8 + 1*p LPWSTR                Comment;
;  8 + 2*p FILETIME              LastWritten; { 8+2p DWORD dwLowDateTime; 12+2p DWORD dwHighDateTime; }
; 16 + 2*p DWORD                 CredentialBlobSize;
;(20 + 2*p DWORD padding on 64-bit)
; 16 + 3*p LPBYTE                CredentialBlob;
; 16 + 4*p DWORD                 Persist;
; 20 + 4*p DWORD                 AttributeCount;
; 24 + 4*p PCREDENTIAL_ATTRIBUTE Attributes;
; 24 + 5*p LPWSTR                TargetAlias;
; 24 + 6*p LPWSTR                UserName;
; } CREDENTIAL, *PCREDENTIAL;
;
; #define CRED_TYPE_GENERIC               1

FFPassword() {
    pCred := 0
    ret := DllCall( "ADVAPI32\CredReadW", "WStr", "ffxiv", "UInt", 1, "UInt", 0, "Ptr*", pCred, "Int" )
    if ( 0 != ErrorLevel ) {
        MsgBox % "DllCall error invoking CredReadW: " . ErrorLevel
        return
    }
    if ( 1 != ret ) {
        MsgBox % "Error from CredRead: " . A_LastError
        return
    }

    try {
        size := NumGet(pCred + 0, 16 + 2*A_PtrSize, "UInt")
        blob := NumGet(pCred + 0, 16 + 3*A_PtrSize, "Ptr")
        if (!blob || !size || Mod(size, 2))
            return
        return StrGet(blob, size // 2, "UTF-16")
    } finally {
        DllCall("ADVAPI32\CredFree", "Ptr", pCred)
    }
}

FFCode() {
    EnvGet profile, USERPROFILE
    return FFRunCodeHelper(profile . "\projects\totp\totp\bin\Debug\totp.exe")
}

; A console window can steal focus from the launcher's code field.
; Run the helper with CREATE_NO_WINDOW and capture only its stdout.
FFRunCodeHelper(helper) {
    p := A_PtrSize
    VarSetCapacity(sa, 3*p, 0) ; SECURITY_ATTRIBUTES
    NumPut(3*p, sa, 0, "UInt")
    NumPut(1, sa, 2*p, "Int") ; inheritable handles
    if (!DllCall("CreatePipe", "Ptr*", reader, "Ptr*", writer, "Ptr", &sa, "UInt", 0))
        return

    try {
        if (!DllCall("SetHandleInformation", "Ptr", reader, "UInt", 1, "UInt", 0))
            return
        nullDevice := DllCall("CreateFileW", "WStr", "NUL", "UInt", 0xC0000000
            , "UInt", 3, "Ptr", &sa, "UInt", 3, "UInt", 0, "Ptr", 0, "Ptr")
        if (nullDevice == -1)
            return

        ; STARTUPINFO ends with hStdInput, hStdOutput and hStdError.
        size := (p == 8) ? 104 : 68
        VarSetCapacity(si, size, 0)
        NumPut(size, si, 0, "UInt")
        NumPut(0x100, si, 28+4*p, "UInt") ; STARTF_USESTDHANDLES
        NumPut(nullDevice, si, size-3*p, "Ptr")
        NumPut(writer, si, size-2*p, "Ptr")
        NumPut(nullDevice, si, size-p, "Ptr")
        VarSetCapacity(pi, 2*p+8, 0) ; PROCESS_INFORMATION
        if (!DllCall("CreateProcessW", "WStr", helper, "Ptr", 0, "Ptr", 0, "Ptr", 0
            , "Int", true, "UInt", 0x08000000, "Ptr", 0, "Ptr", 0, "Ptr", &si, "Ptr", &pi))
            return
        process := NumGet(pi, 0, "Ptr")
        DllCall("CloseHandle", "Ptr", NumGet(pi, p, "Ptr"))
        DllCall("CloseHandle", "Ptr", writer)
        writer := 0

        started := DllCall("GetTickCount64", "Int64")
        while (DllCall("WaitForSingleObject", "Ptr", process, "UInt", 0) == 0x102) {
            if (DllCall("GetTickCount64", "Int64") - started >= 3000) {
                DllCall("TerminateProcess", "Ptr", process, "UInt", 1)
                return
            }
            Sleep 25
        }
        if (!DllCall("GetExitCodeProcess", "Ptr", process, "UInt*", status) || status != 0)
            return

        ; The complete result must fit in one small, nonblocking read.
        VarSetCapacity(output, 32, 0)
        if (!DllCall("PeekNamedPipe", "Ptr", reader, "Ptr", &output, "UInt", 32
            , "UInt*", bytes, "UInt*", available, "Ptr", 0) || bytes != available || !bytes)
            return
        raw := StrGet(&output, bytes, "UTF-8")
        code := Trim(raw, "`r`n`t ")
        if (StrLen(raw) == bytes && RegExMatch(code, "^[0-9]{6}$"))
            return code
    } finally {
        if (process)
            DllCall("CloseHandle", "Ptr", process)
        if (nullDevice && nullDevice != -1)
            DllCall("CloseHandle", "Ptr", nullDevice)
        if (writer)
            DllCall("CloseHandle", "Ptr", writer)
        DllCall("CloseHandle", "Ptr", reader)
    }
}

FFLogin(hwnd, withPassword := false) {
    if (!hwnd || !WinActive("ahk_id " hwnd))
        return
    code := FFCode()
    if (code == "") {
        TrayTip FFXIV, Could not get a six-digit code. Check the TOTP helper.
        return
    }
    if (withPassword) {
        if (!WinActive("ahk_id " hwnd))
            return
        password := FFPassword()
        if (password == "" || !WinActive("ahk_id " hwnd))
            return
        SendInput {Raw}%password%
        if (!WinActive("ahk_id " hwnd))
            return
        SendInput {Tab}
        if (WinActive("ahk_id " hwnd))
            SendInput {Raw}%code%
        return
    }

    ; Keep XIVLauncher's original event-based input and yield between digits.
    SetKeyDelay 0
    Loop Parse, code
    {
        if (!WinActive("ahk_id " hwnd))
            return
        SendRaw %A_LoopField%
    }
}
