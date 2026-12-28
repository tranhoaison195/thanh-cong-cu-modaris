; Mô-đun dùng chung: được thanh-cong-cu-modaris.ahk và tao-cong-thuc-quan.ahk gộp vào (#Include).
; ============================================================
;  TẠO CÔNG THỨC QUẦN CHO MCHART
;  Anh đo 12 đoạn bằng Length Measurement (mỗi chỗ đo TRƯỚC rồi SAU, theo thứ tự trong mẫu).
;  Bấm Ctrl+Shift+F (hoặc chuột phải biểu tượng H ở khay → Tạo công thức quần),
;  gõ số NONAME của đoạn đầu tiên → công cụ tự điền Formula Editor của MChart
;  và bấm Create cho từng dòng:
;     S CAP     = NONAME_a + NONAME_b
;     VONG MONG = NONAME_c + NONAME_d
;     V DUI, V GOI, V BAP, V GAU = (trước + sau)/2
;  Mẫu sửa được: nút "Sửa mẫu…" (file tao-cong-thuc-quan.ini, mục [mau], mỗi dòng TÊN|cong hoặc TÊN|nua).
;  Chỉ gõ vào ô Formula Editor, không đụng file rập.
; ============================================================

PHIM_CT := "^+f"                   ; Ctrl+Shift+F
FILE_CT := A_ScriptDir "\tao-cong-thuc-quan.ini"
MAU_GOC := ["S CAP|cong", "VONG MONG|cong", "V DUI|nua", "V GOI|nua", "V BAP|nua", "V GAU|nua"]

CT_Mau := [], CT_Gui := 0

CT_DocMau() {
    global CT_Mau
    CT_Mau := []
    s := ""
    try s := IniRead(FILE_CT, "mau")
    if (Trim(s) = "") {
        for d in MAU_GOC
            s .= d "`n"
        try IniWrite(RTrim(s, "`n"), FILE_CT, "mau")
    }
    for d in StrSplit(s, "`n", "`r") {
        d := Trim(d)
        if (d = "" || SubStr(d, 1, 1) = ";")
            continue
        p := StrSplit(d, "|")
        CT_Mau.Push({ten: Trim(p[1]), cach: p.Length > 1 ? Trim(p[2]) : "cong"})
    }
}

CT_CongThuc(so) {
    ds := []
    for i, m in CT_Mau {
        a := "NONAME_" (so + 2 * (i - 1)), b := "NONAME_" (so + 2 * (i - 1) + 1)
        f := m.cach = "nua" ? "(" a "+" b ")/2" : a "+" b
        ds.Push({ten: m.ten, f: f, a: a, b: b})
    }
    return ds
}

; ----- Tìm cửa sổ MChart và các ô Formula Editor -----
CT_TimMChart() {
    ; ưu tiên cửa sổ có chữ MChart / MCM trong tiêu đề, rồi mới quét hết
    ds := []
    for h in WinGetList()
        if InStr(WinGetTitle("ahk_id " h), "MChart") || InStr(WinGetTitle("ahk_id " h), "MCM")
            ds.Push(h)
    for h in WinGetList()
        ds.Push(h)
    for h in ds {
        o := CT_TimO(h)
        if o
            return o
    }
    return 0
}

CT_TimO(h) {
    nut := 0, oChu := []
    try ctls := WinGetControlsHwnd("ahk_id " h)
    catch
        return 0
    for c in ctls {
        try {
            if !DllCall("IsWindowVisible", "Ptr", c)
                continue
            lop := WinGetClass("ahk_id " c)
            if (InStr(lop, "Button") && Trim(StrReplace(ControlGetText(c), "&")) = "Create")
                nut := c
            else if RegExMatch(lop, "i)^(Edit|RichEdit|ComboBox)")
                oChu.Push(c)
        }
    }
    if !nut
        return 0
    WinGetPos(&nx, &ny, &nw, &nh, "ahk_id " nut)
    gan := []
    for c in oChu {
        WinGetPos(&x, &y, &w, &hh, "ahk_id " c)
        if (x < nx && Abs((y + hh / 2) - (ny + nh / 2)) < 80 && w > 20)
            gan.Push({c: c, x: x})
    }
    if (gan.Length < 2)
        return 0
    ; sắp theo x: ô trái nhất = Measure Formula, ô phải nhất = Formula Name
    loop gan.Length - 1 {
        loop gan.Length - A_Index
            if (gan[A_Index].x > gan[A_Index + 1].x)
                t := gan[A_Index], gan[A_Index] := gan[A_Index + 1], gan[A_Index + 1] := t
    }
    return {win: h, nut: nut, congThuc: gan[1].c, ten: gan[gan.Length].c}
}

CT_DoMChart(*) {
    ; ghi danh sách ô của các cửa sổ có chữ MChart/MCM ra file, để dò lỗi
    f := A_ScriptDir "\do-mchart.txt"
    s := "Dò MChart " FormatTime(, "yyyy-MM-dd HH:mm:ss") "`n"
    for h in WinGetList() {
        t := WinGetTitle("ahk_id " h)
        if !(InStr(t, "MChart") || InStr(t, "MCM"))
            continue
        s .= "`n== Cửa sổ " Format("0x{:X}", h) " «" t "» lớp=" WinGetClass("ahk_id " h) " exe=" WinGetProcessName("ahk_id " h) "`n"
        try for c in WinGetControlsHwnd("ahk_id " h) {
            try {
                WinGetPos(&x, &y, &w, &hh, "ahk_id " c)
                s .= Format("0x{:X}", c) "`t" WinGetClass("ahk_id " c) "`t" (DllCall("IsWindowVisible", "Ptr", c) ? "hiện" : "ẩn") "`t" x "," y " " w "x" hh "`t«" SubStr(ControlGetText(c), 1, 60) "»`n"
            }
        }
    }
    try FileDelete(f)
    FileAppend(s, f, "UTF-8")
    Run('notepad.exe "' f '"')
}

; ----- Hộp thoại -----
CT_Mo(*) {
    global CT_Gui
    CT_DocMau()
    if CT_Gui
        try CT_Gui.Destroy()
    g := Gui("+AlwaysOnTop", "Tạo công thức quần cho MChart")
    CT_Gui := g
    g.SetFont("s10", "Segoe UI")
    g.Add("Text", , "Số NONAME của đoạn đo đầu tiên:")
    so := g.Add("Edit", "x+8 yp-3 w80 Number", "1")
    ; mã mới thì MChart đánh số lại từ NONAME_1; chỉ khi đo thêm trong cùng mã mới nối tiếp số lần trước
    soTiep := IniRead(FILE_CT, "chung", "so_cuoi", "1")
    if (IsInteger(soTiep) && Integer(soTiep) > 1)
        g.Add("Button", "x+8 yp-1", "Nối tiếp lần trước: " soTiep).OnEvent("Click", (*) => so.Value := soTiep)
    lv := g.Add("ListView", "xm w520 r" Max(CT_Mau.Length, 6) " Grid NoSortHdr", ["Formula Name", "Measure Formula", "Đo"])
    lv.ModifyCol(1, 110), lv.ModifyCol(2, 220), lv.ModifyCol(3, 170)
    tuBam := g.Add("Checkbox", "xm Checked", "Tự bấm Create sau mỗi dòng (bỏ tích = chỉ điền, anh tự bấm)")
    bTao := g.Add("Button", "xm w170 Default", "Tạo vào MChart")
    g.Add("Button", "x+6 w110", "Sửa mẫu…").OnEvent("Click", CT_SuaMau)
    g.Add("Button", "x+6 w110", "Dò ô MChart").OnEvent("Click", CT_DoMChart)
    g.Add("Button", "x+6 w100", "Đóng").OnEvent("Click", (*) => g.Destroy())
    ghi := g.Add("Text", "xm w520 r2 cGray", "Phải đo trước (Length Measurement) theo đúng thứ tự cột «Đo».`nGõ số của dòng đo đầu tiên trong bảng MChart rồi bấm Tạo vào MChart.")
    capNhat(*) {
        lv.Delete()
        n := Integer(so.Value = "" ? 1 : so.Value)
        for x in CT_CongThuc(n)
            lv.Add(, x.ten, x.f, x.a " trước · " x.b " sau")
    }
    so.OnEvent("Change", capNhat)
    capNhat()
    bTao.OnEvent("Click", (*) => CT_Tao(Integer(so.Value = "" ? 1 : so.Value), tuBam.Value, ghi))
    g.OnEvent("Escape", (*) => g.Destroy())
    g.Show()
    so.Focus()
    ControlSend("^a", so)
}

CT_Bao(ghi, chu) {
    ; hộp thoại có thể đã đóng giữa chừng → bỏ qua, không báo lỗi
    try ghi.Text := chu
}

CT_SuaMau(*) {
    CT_DocMau()
    Run('notepad.exe "' FILE_CT '"')
    MsgBox("Sửa mục [mau] trong file vừa mở, mỗi dòng một công thức:`n  TÊN|cong  = trước + sau`n  TÊN|nua   = (trước + sau)/2`nThứ tự dòng = thứ tự đo. Lưu file rồi mở lại hộp Tạo công thức.", "Sửa mẫu", "Iconi T20")
}

CT_Tao(so, tuBam, ghi) {
    o := CT_TimMChart()
    if !o {
        MsgBox("Không tìm thấy ô Formula Editor (nút Create) của MChart.`n`nAnh mở MChart và bật Formula Editor (như lúc anh tự gõ công thức), rồi bấm lại.`nNếu vẫn lỗi, bấm «Dò ô MChart» và gửi file do-mchart.txt cho em.", "Tạo công thức quần", "Icon!")
        return
    }
    pid := WinGetPID("ahk_id " o.win)
    ds := CT_CongThuc(so)
    if !ds.Length
        return
    ; không đọc được bảng MChart nên hỏi lại: thiếu dòng đo thì công thức không có gì để tính
    if (MsgBox("Trong bảng MChart đã có đủ các dòng đo từ " ds[1].a " đến " ds[ds.Length].b " chưa?`n`nChưa có thì bấm No, dùng Length Measurement đo trước rồi làm lại.", "Tạo công thức quần", "YesNo Icon? Owner" CT_Gui.Hwnd) != "Yes") {
        CT_Bao(ghi, "Chưa tạo gì. Đo đủ " 2 * ds.Length " đoạn trước rồi bấm lại.")
        return
    }
    xong := 0
    for x in ds {
        CT_Bao(ghi, "Đang tạo " x.ten " = " x.f " …")
        try {
            ControlSetText(x.f, o.congThuc)
            ControlSetText(x.ten, o.ten)
        } catch as e {
            MsgBox("Không điền được ô: " e.Message, "Tạo công thức quần", "Icon!")
            break
        }
        if !tuBam {
            if (MsgBox("Đã điền " x.ten " = " x.f "`nAnh bấm Create trong MChart rồi bấm OK để sang dòng tiếp.", "Tạo công thức quần", "OKCancel T300") != "OK")
                break
            xong++
            continue
        }
        ControlClick(o.nut, , , , , "NA")
        Sleep(500)
        ; MChart báo lỗi (hộp thoại) → dừng, cho anh xem
        if (hl := WinExist("ahk_class #32770 ahk_pid " pid)) {
            loi := ""
            try for c in WinGetControlsHwnd("ahk_id " hl)
                if (WinGetClass("ahk_id " c) = "Static")
                    loi .= ControlGetText(c) " "
            WinActivate("ahk_id " hl)
            MsgBox("MChart báo khi tạo " x.ten ":`n" Trim(loi) "`n`nĐã dừng. Đã tạo xong " xong " dòng trước đó.", "Tạo công thức quần", "Icon!")
            CT_Bao(ghi, "Dừng ở " x.ten ".")
            return
        }
        xong++
    }
    IniWrite(so + 2 * ds.Length, FILE_CT, "chung", "so_cuoi")
    CT_Bao(ghi, "Đã bấm Create " xong "/" ds.Length " dòng. Anh xem bảng MChart đã có các dòng này chưa.")
    TrayTip("Đã bấm Create " xong " công thức. Anh xem lại trong bảng MChart.", "Tạo công thức quần")
}

; ----- Phím tắt -----
Hotkey(PHIM_CT, CT_Mo)
