; ============================================================
;  Tự cập nhật "Theo dõi sơ đồ" từ GitHub
;  Kho: github.com/tranhoaison195/thanh-cong-cu-modaris, thư mục theo-doi-so-do/
;  - Khi mở tool: tự kiểm tra sau 8 giây, có bản mới thì tải về và nạp lại.
;  - Chuột phải biểu tượng khay → "Cập nhật bản mới" để kiểm tra ngay.
;  phien-ban.txt: dòng 1 = số phiên bản, các dòng sau = tên file cần tải.
;  Không đụng tới theo-doi-so-do.ini và lich-su-so-do.tsv.
;  File này được #Include trong theo-doi-so-do.ahk.
; ============================================================

CNS_NGUON := "https://raw.githubusercontent.com/tranhoaison195/thanh-cong-cu-modaris/main/theo-doi-so-do/"

CNS_Bao(s) {
    TrayTip(s, "Theo dõi sơ đồ")
}

CNS_PhienBanMay() {
    f := A_ScriptDir "\phien-ban.txt"
    if !FileExist(f)
        return 0
    try return Integer(Trim(StrSplit(FileRead(f, "UTF-8"), "`n", "`r")[1], " `t" Chr(0xFEFF)))
    return 0
}

CNS_KiemTra(imLang := false, *) {
    static dang := false
    if dang
        return
    if A_IsCompiled {
        if !imLang
            CNS_Bao("Bản .exe không tự cập nhật được. Cài bản .ahk để có tự cập nhật.")
        return
    }
    dang := true
    tam := A_Temp "\TheoDoiSoDo-capnhat"
    try DirCreate(tam)
    try {
        Download(CNS_NGUON "phien-ban.txt?t=" A_TickCount, tam "\phien-ban.txt")
        ds := StrSplit(Trim(FileRead(tam "\phien-ban.txt", "UTF-8"), " `t`r`n" Chr(0xFEFF)), "`n", "`r")
        moi := Integer(Trim(ds[1]))
    } catch {
        dang := false
        if !imLang
            CNS_Bao("Không kiểm tra được bản mới (máy không vào được GitHub?).")
        return
    }
    cu := CNS_PhienBanMay()
    if (moi <= cu) {
        dang := false
        if !imLang
            CNS_Bao("Đang là bản mới nhất (" cu ").")
        return
    }
    ; tải hết vào thư mục tạm trước, đủ và đúng mới chép đè
    tep := []
    loop ds.Length - 1 {
        ten := Trim(ds[A_Index + 1])
        if (ten = "" || InStr(ten, "..") || InStr(ten, ":") || InStr(ten, "\") || RegExMatch(ten, "i)\.(ini|tsv)$"))
            continue
        try {
            Download(CNS_NGUON ten "?t=" A_TickCount, tam "\" ten)
            dau := FileRead(tam "\" ten, "RAW m16")
            if (FileGetSize(tam "\" ten) < 20 || StrGet(dau, 4, "CP0") = "404:")
                throw Error("hỏng")
            tep.Push(ten)
        } catch {
            dang := false
            CNS_Bao("Tải bản mới bị lỗi ở file " ten ". Giữ nguyên bản đang dùng.")
            return
        }
    }
    for ten in tep
        FileCopy(tam "\" ten, A_ScriptDir "\" ten, true)
    FileCopy(tam "\phien-ban.txt", A_ScriptDir "\phien-ban.txt", true)
    try IniWrite(moi, INI, "chung", "vua_cap_nhat")
    Reload()
}

CNS_SauKhiMo() {
    v := IniRead(INI, "chung", "vua_cap_nhat", "")
    if (v != "") {
        try IniDelete(INI, "chung", "vua_cap_nhat")
        CNS_Bao("✓ Đã cập nhật thành công lên bản " v ".")
        try FileAppend(FormatTime(, "yyyy-MM-dd HH:mm") "`tĐã cập nhật lên bản " v "`n", A_ScriptDir "\cap-nhat.log", "UTF-8")
    }
    if (IniRead(INI, "chung", "tu_cap_nhat", "1") = "1")
        SetTimer(() => CNS_KiemTra(true), -3000)
    ; đang chạy cũng tự kiểm tra mỗi 30 phút, có bản mới là tự cập nhật
    if (IniRead(INI, "chung", "tu_cap_nhat", "1") = "1")
        SetTimer(() => CNS_KiemTra(true), 30 * 60 * 1000)
}

; Nếu tool gặp lỗi: không hiện bảng lỗi chặn màn hình, chỉ ghi vào loi.log
; rồi kiểm tra bản sửa trên GitHub ngay. Có bản mới là tự tải và chạy lại.
CNS_KhiLoi(e, *) {
    static daBao := false
    try FileAppend(FormatTime(, "yyyy-MM-dd HH:mm:ss") "`t" e.Message "`t" e.What "`t" e.Line "`t" (e.HasProp("Extra") ? e.Extra : "") "`n", A_ScriptDir "\loi.log", "UTF-8")
    if (!daBao && IniRead(INI, "chung", "tu_cap_nhat", "1") = "1") {
        daBao := true
        TrayTip("Tool gặp lỗi (đã ghi vào loi.log). Đang tìm bản sửa trên mạng…", "Theo dõi sơ đồ")
        SetTimer(() => CNS_KiemTra(true), -500)
    }
    return 1
}
OnError(CNS_KhiLoi)
