; ============================================================
;  MÁY TÍNH INCH (nút Σ, Ctrl+Shift+F)
;  Mở may-tinh-inch.html thành một cửa sổ nhỏ riêng bằng Microsoft Edge (có sẵn trong Windows 10/11),
;  luôn nổi trên Modaris. Bấm Σ lần nữa để đóng. Số đang tính được nhớ cho lần mở sau.
;  Máy tính không đụng vào Modaris hay MChart.
;  File này được #Include trong thanh-cong-cu-modaris.ahk.
; ============================================================

PHIM_MT := "^+f"                   ; Ctrl+Shift+F: mở / đóng máy tính
FILE_MT := A_ScriptDir "\may-tinh-inch.html"
MT_CUA_SO := "Máy tính inch – Modaris ahk_class Chrome_WidgetWin_1"
MT_HO_SO := EnvGet("LOCALAPPDATA") "\ThanhCongCuModaris-MayTinh"    ; chỗ Edge nhớ số, tách khỏi Edge anh đang dùng

MT_Mo(*) {
    static lucMo := 0
    if (h := WinExist(MT_CUA_SO)) {
        if (WinActive("ahk_id " h) && WinGetMinMax("ahk_id " h) != -1)
            WinClose("ahk_id " h)
        else
            MT_Len(h)
        return
    }
    if (A_TickCount - lucMo < 5000)    ; đang mở, bấm dồn thì thôi
        return
    if !FileExist(FILE_MT) {
        BaoTip("Thiếu file may-tinh-inch.html. Chuột phải biểu tượng chữ H, chọn Cập nhật bản mới.")
        return
    }
    trang := "file:///" StrReplace(StrReplace(StrReplace(StrReplace(FILE_MT, "\", "/"), "%", "%25"), "#", "%23"), " ", "%20")
    lucMo := A_TickCount
    try {
        if (exe := MT_TimTrinhDuyet())
            Run('"' exe '" --app="' trang '?app" --user-data-dir="' MT_HO_SO '" --window-size=476,430 --no-first-run --no-default-browser-check --disable-sync')
        else
            Run(FILE_MT)               ; không có Edge / Chrome: mở bằng trình duyệt mặc định
    } catch as e {
        lucMo := 0
        BaoTip("Không mở được máy tính: " e.Message)
        return
    }
    if !exe
        return
    lan := 0
    SetTimer(cho, 100)
    cho() {
        if (h := WinExist(MT_CUA_SO)) {
            SetTimer(cho, 0), lucMo := 0
            MT_Len(h)
        } else if (++lan > 200)
            SetTimer(cho, 0)
    }
}

MT_Len(h) {
    try {
        if (WinGetMinMax("ahk_id " h) = -1)
            WinRestore("ahk_id " h)
        WinSetAlwaysOnTop(true, "ahk_id " h)
        WinActivate("ahk_id " h)
    }
}

MT_TimTrinhDuyet() {
    for ten in ["msedge.exe", "chrome.exe"]
        for goc in ["HKLM", "HKCU"] {
            f := ""
            try f := Trim(RegRead(goc "\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\" ten), '"')
            if (f != "" && FileExist(f))
                return f
        }
    for f in [EnvGet("ProgramFiles(x86)") "\Microsoft\Edge\Application\msedge.exe", A_ProgramFiles "\Microsoft\Edge\Application\msedge.exe"]
        if FileExist(f)
            return f
    return ""
}

GroupAdd("NhomMayTinh", "ahk_exe " MODARIS_EXE)
GroupAdd("NhomMayTinh", MT_CUA_SO)
HotIfWinActive("ahk_group NhomMayTinh")
Hotkey(PHIM_MT, MT_Mo)
HotIfWinActive()
