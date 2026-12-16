; ============================================================
;  Tự cập nhật Thanh công cụ Modaris từ GitHub
;  Kho: github.com/tranhoaison195/thanh-cong-cu-modaris (công khai)
;  - Khi mở thanh: tự kiểm tra (sau 5 giây), có bản mới thì tải về và nạp lại.
;  - Chuột phải chữ H → "Cập nhật bản mới" để kiểm tra ngay.
;  File phien-ban.txt: dòng 1 = số phiên bản, các dòng sau = tên file cần tải.
;  Cài đặt riêng (.ini, API key) không bị đụng tới.
;  File này được #Include trong thanh-cong-cu-modaris.ahk.
; ============================================================

CN_NGUON := "https://raw.githubusercontent.com/tranhoaison195/thanh-cong-cu-modaris/main/"

CN_PhienBanMay() {
    f := A_ScriptDir "\phien-ban.txt"
    if !FileExist(f)
        return 0
    try return Integer(Trim(StrSplit(FileRead(f, "UTF-8"), "`n", "`r")[1], " `t" Chr(0xFEFF)))
    return 0
}

CN_KiemTra(imLang := false, *) {
    static dang := false
    if (dang || A_IsCompiled)
        return
    dang := true
    tam := A_Temp "\ThanhCongCuModaris-capnhat"
    try DirCreate(tam)
    try {
        Download(CN_NGUON "phien-ban.txt?t=" A_TickCount, tam "\phien-ban.txt")
        ds := StrSplit(Trim(FileRead(tam "\phien-ban.txt", "UTF-8"), " `t`r`n" Chr(0xFEFF)), "`n", "`r")
        moi := Integer(Trim(ds[1]))
    } catch {
        dang := false
        if !imLang
            BaoTip("Không kiểm tra được bản mới (máy không vào được GitHub?).")
        return
    }
    cu := CN_PhienBanMay()
    if (moi <= cu) {
        dang := false
        if !imLang
            BaoTip("Thanh công cụ đang là bản mới nhất (" cu ").")
        return
    }
    ; tải hết vào thư mục tạm trước, đủ và đúng mới chép đè
    tep := []
    loop ds.Length - 1 {
        ten := Trim(ds[A_Index + 1])
        if (ten = "" || InStr(ten, "..") || InStr(ten, ":") || RegExMatch(ten, "i)\.ini$"))
            continue
        try {
            Download(CN_NGUON ten "?t=" A_TickCount, tam "\" ten)
            dau := FileRead(tam "\" ten, "RAW m16")
            if (FileGetSize(tam "\" ten) < 20 || StrGet(dau, 4, "CP0") = "404:")
                throw Error("hỏng")
            tep.Push(ten)
        } catch {
            dang := false
            BaoTip("Tải bản mới bị lỗi ở file " ten ". Giữ nguyên bản đang dùng.")
            return
        }
    }
    for ten in tep
        FileCopy(tam "\" ten, A_ScriptDir "\" ten, true)
    FileCopy(tam "\phien-ban.txt", A_ScriptDir "\phien-ban.txt", true)
    try IniWrite(moi, FILE_CAI, "chung", "vua_cap_nhat")
    Reload()
}

CN_SauKhiMo() {
    v := IniRead(FILE_CAI, "chung", "vua_cap_nhat", "")
    if (v != "") {
        try IniDelete(FILE_CAI, "chung", "vua_cap_nhat")
        BaoTip("Đã cập nhật thanh công cụ lên bản " v ".")
    }
    if (IniRead(FILE_CAI, "chung", "tu_cap_nhat", "1") = "1")
        SetTimer(() => CN_KiemTra(true), -5000)
    ; đang chạy cũng tự kiểm tra mỗi 30 phút, có bản mới là tự cập nhật
    if (IniRead(FILE_CAI, "chung", "tu_cap_nhat", "1") = "1")
        SetTimer(() => CN_KiemTra(true), 30 * 60 * 1000)
}
