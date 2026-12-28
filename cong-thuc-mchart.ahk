; ============================================================
;  ĐO VÀ TÍNH MCHART (nút Σ, Ctrl+Shift+F)
;  Bảng nhỏ nhắc từng chỗ cần đo theo mẫu (Quần, Áo hoặc mẫu tự thêm). Đo bằng Length Measurement
;  theo đúng thứ tự đó, xong chọn một trong hai:
;   - «Tính ngay tại đây»: lấy bảng đo của MChart (chép bảng) rồi tính từng size trong hộp riêng.
;   - «Tạo công thức vào MChart»: thay tên chỗ đo bằng NONAME_n, điền Formula Editor, bấm Create.
;  Công cụ không biết anh đo nhầm đường; nó chỉ nhắc thứ tự.
;  Mẫu nằm trong file do-mchart-mau.txt (UTF-8), sửa bằng nút «Sửa mẫu…»:
;     [Quần]
;     S CAP = Cạp trước + Cạp sau
;     V DUI = (Đùi trước + Đùi sau)/2
;  Chỉ gõ vào ô Formula Editor, không đụng file rập.
;  File này được #Include trong thanh-cong-cu-modaris.ahk.
; ============================================================

PHIM_CT := "^+f"                   ; Ctrl+Shift+F: mở / đóng bảng đo
PHIM_CT_TIEP := "^``"              ; Ctrl+` (phím dưới Esc): đã đo xong đoạn này, sang đoạn kế
FILE_CT := A_ScriptDir "\tao-cong-thuc-quan.ini"      ; file cũ, chỉ còn đọc mẫu quần anh đã sửa
FILE_MAU := A_ScriptDir "\do-mchart-mau.txt"
LENH_DO := "F8|Measurements · Dynamic|Length Measurement"
LENH_MO_MCHART := "F8|Measurements · Dynamic|Charts Manager"

MAU_QUAN := "S CAP = Cạp trước + Cạp sau`nVONG MONG = Mông trước + Mông sau`nV DUI = (Đùi trước + Đùi sau)/2`nV GOI = (Gối trước + Gối sau)/2`nV BAP = (Bắp trước + Bắp sau)/2`nV GAU = (Gấu trước + Gấu sau)/2"
MAU_AO := "V NGUC = Ngực trước trái + Ngực trước phải + Ngực sau`nV EO = Eo trước trái + Eo trước phải + Eo sau`nV LAI = Lai trước trái + Lai trước phải + Lai sau`nV BAP TAY = Bắp tay to + Bắp tay bé`nV CUA TAY = Cửa tay to + Cửa tay bé"

CT_Mau := Map(), CT_ThuTu := [], CT_Ten := "", CT_Dong := [], CT_Do := [], CT_So := 0
CT_Gui := 0, CT_O := 0, CT_ViTri := ""

; ----- Mẫu -----
CT_DocMau() {
    global CT_Mau, CT_ThuTu
    if !FileExist(FILE_MAU)
        CT_GhiMau(["Quần", "Áo"], Map("Quần", CT_MauQuanCu(), "Áo", MAU_AO))
    CT_Mau := Map(), CT_ThuTu := [], ten := ""
    try s := FileRead(FILE_MAU, "UTF-8")
    catch
        s := "[Quần]`n" MAU_QUAN
    for d in StrSplit(s, "`n", "`r" Chr(0xFEFF)) {
        d := Trim(d)
        if (d = "" || SubStr(d, 1, 1) = ";")
            continue
        if RegExMatch(d, "^\[(.+)\]$", &m) {
            ten := Trim(m[1])
            if !CT_Mau.Has(ten)
                CT_Mau[ten] := "", CT_ThuTu.Push(ten)
        } else if (ten != "")
            CT_Mau[ten] .= (CT_Mau[ten] = "" ? "" : "`n") d
    }
    if !CT_ThuTu.Length
        CT_Mau["Quần"] := MAU_QUAN, CT_ThuTu.Push("Quần")
}

CT_GhiMau(thuTu, mau) {
    s := ""
    for ten in thuTu
        s .= "[" ten "]`r`n" StrReplace(StrReplace(mau[ten], "`r"), "`n", "`r`n") "`r`n`r`n"
    f := FileOpen(FILE_MAU, "w", "UTF-8")
    f.Write(s), f.Close()
}

; mẫu quần anh đã sửa ở bản trước (mỗi dòng TÊN|cong hoặc TÊN|nua) thì chuyển sang kiểu mới
CT_MauQuanCu() {
    cu := ""
    try cu := IniRead(FILE_CT, "mau")
    if (Trim(cu) = "" || StrReplace(Trim(cu, " `r`n"), "`r") = "S CAP|cong`nVONG MONG|cong`nV DUI|nua`nV GOI|nua`nV BAP|nua`nV GAU|nua")
        return MAU_QUAN
    s := ""
    for d in StrSplit(cu, "`n", "`r") {
        d := Trim(d)
        if (d = "" || SubStr(d, 1, 1) = ";")
            continue
        q := StrSplit(d, "|"), ten := Trim(q[1])
        cong := ten " trước + " ten " sau"
        s .= (s = "" ? "" : "`n") ten " = " (q.Length > 1 && Trim(q[2]) = "nua" ? "(" cong ")/2" : cong)
    }
    return s = "" ? MAU_QUAN : s
}

; tách một mẫu thành các dòng tính và danh sách chỗ đo (không trùng, theo thứ tự xuất hiện).
; Trả về chữ báo lỗi, hoặc "" nếu đúng.
CT_TachMau(chu, &dong, &cho) {
    dong := [], cho := [], co := Map(), coTen := Map()
    co.CaseSense := "Off", coTen.CaseSense := "Off"
    for d in StrSplit(chu, "`n", "`r") {
        d := Trim(d)
        if (d = "" || SubStr(d, 1, 1) = ";")
            continue
        p := InStr(d, "=")
        ten := p ? Trim(SubStr(d, 1, p - 1)) : "", ve := p ? Trim(SubStr(d, p + 1)) : ""
        if (ten = "" || ve = "")
            return "Dòng «" d "» phải có dạng: TÊN = chỗ đo + chỗ đo"
        if coTen.Has(ten)
            return "Tên «" ten "» bị lặp hai lần."
        coTen[ten] := 1
        phan := [], i := 1, mo := 0, canSo := true, coCho := false      ; canSo: chỗ này phải là một chỗ đo / số / dấu (
        while (i <= StrLen(ve)) {
            c := SubStr(ve, i, 1)
            if (c = " " || c = "`t") {
                i++
                continue
            }
            if InStr("+-*/()", c) {
                if (c = "(" ? !canSo : canSo)
                    return "Dòng «" ten "»: thừa hoặc thiếu dấu ở gần «" c "»."
                mo += c = "(" ? 1 : c = ")" ? -1 : 0
                if (mo < 0)
                    return "Dòng «" ten "»: thừa dấu «)»."
                canSo := c != ")"
                phan.Push({loai: "dau", chu: c}), i++
                continue
            }
            RegExMatch(ve, "[^+\-*/()]+", &m, i)
            t := RegExReplace(Trim(m[0]), "\s+", " "), i += StrLen(m[0])
            if !canSo
                return "Dòng «" ten "»: thiếu dấu ở gần «" t "»."
            canSo := false
            if RegExMatch(t, "^\d+([.,]\d+)?$") {
                phan.Push({loai: "so", chu: StrReplace(t, ",", ".")})
                continue
            }
            if !co.Has(t)
                cho.Push(t), co[t] := cho.Length
            phan.Push({loai: "cho", chu: t, stt: co[t]}), coCho := true
        }
        if (canSo || mo)
            return "Dòng «" ten "»: công thức chưa xong hoặc thiếu dấu «)»."
        if !coCho
            return "Dòng «" ten "»: chưa có chỗ đo nào."
        dong.Push({ten: ten, phan: phan})
    }
    return dong.Length ? "" : "Mẫu chưa có dòng nào."
}

; công thức của một dòng khi đoạn đo đầu tiên là NONAME_so
CT_CongThuc(x, so) {
    f := ""
    for q in x.phan
        f .= q.loai = "cho" ? "NONAME_" (so + q.stt - 1) : q.chu
    return f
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
            if (Trim(StrReplace(ControlGetText(c), "&")) = "Create")
                nut := c
            else if RegExMatch(lop, "i)(Edit|ComboBox)")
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

; cửa sổ MChart (không tính bảng nhắc của chính thanh công cụ, Notepad, trình duyệt…)
CT_CuaSoMChart() {
    DetectHiddenWindows(false)
    for h in WinGetList(MODARIS_WIN) {
        try {
            t := WinGetTitle("ahk_id " h)
            if (!LaCuaSoChinh(h) && (InStr(t, "MChart") || InStr(t, "MCM")))
                return h
        }
    }
    return 0
}

; chuẩn bị MChart: chưa mở thì bấm Charts Manager (F8) mở giúp, đang thu nhỏ thì gọi lên, rồi tìm ô Formula Editor.
; Không được thì báo đúng chỗ còn thiếu và trả về 0.
CT_SanSangMChart() {
    h := CT_CuaSoMChart(), o := 0
    if (!h && !(o := CT_TimMChart()) && (m := TimModaris()) && TheoMa.Has(LENH_MO_MCHART)) {
        CT_Bao("MChart chưa mở, em đang mở Charts Manager…")
        GuiPhim(TheoMa[LENH_MO_MCHART], m)
        loop 40 {
            Sleep(200)
            if (h := CT_CuaSoMChart())
                break
        }
        if h
            Sleep(800)            ; chờ MChart vẽ xong các ô
    }
    if h {
        if (WinGetMinMax("ahk_id " h) = -1)
            WinRestore("ahk_id " h)
        try WinActivate("ahk_id " h)
        Sleep(200)
    }
    if (o || (o := CT_TimMChart()))
        return o
    CT_Bao("Chưa tạo gì.")
    A_Clipboard := CT_ThongTinDo()
    if !h
        chu := "Chưa thấy cửa sổ MChart.`n`nAnh mở bảng đo trong Modaris (F8, Charts Manager), bật Formula Editor rồi bấm lại."
    else
        chu := "MChart đang mở nhưng chưa thấy khung Formula Editor (có nút Create).`n`nAnh bật Formula Editor trong MChart như lúc tự gõ công thức, rồi bấm lại."
    MsgBox(chu "`n`nNếu anh đã mở đủ mà vẫn báo thế này: thông tin dò lỗi đã được chép sẵn, anh vào khung chat bấm Ctrl+V gửi em.", "Đo và tính MChart", "Icon! 0x40000")
    return 0
}

; danh sách cửa sổ của Modaris và các ô trong MChart, để dò lỗi
CT_ThongTinDo() {
    s := "Dò MChart " FormatTime(, "yyyy-MM-dd HH:mm:ss") " · bản " BAN_DANG_DUNG "`r`n"
    DetectHiddenWindows(true)
    for h in WinGetList(MODARIS_WIN) {
        try {
            t := WinGetTitle("ahk_id " h)
            hien := DllCall("IsWindowVisible", "Ptr", h)
            if (t = "" && !hien)
                continue
            s .= "`r`n== «" t "» lớp=" WinGetClass("ahk_id " h) " " (hien ? "hiện" : "ẩn") " cỡ=" WinGetMinMax("ahk_id " h) "`r`n"
            if LaCuaSoChinh(h)       ; cửa sổ chính có ~500 khung, không cần
                continue
            dem := 0
            for c in WinGetControlsHwnd("ahk_id " h) {
                if (++dem > 150)
                    break
                try {
                    WinGetPos(&x, &y, &w, &hh, "ahk_id " c)
                    s .= WinGetClass("ahk_id " c) "`t" (DllCall("IsWindowVisible", "Ptr", c) ? "hiện" : "ẩn") "`t" x "," y " " w "x" hh "`t«" SubStr(ControlGetText(c), 1, 60) "»`r`n"
                }
            }
        }
    }
    return s
}

CT_DoMChart(*) {
    A_Clipboard := CT_ThongTinDo()
    CT_Bao("Đã chép thông tin dò lỗi. Anh vào khung chat bấm Ctrl+V gửi em.")
}

; đọc chữ trên cửa sổ MChart, trả về số NONAME lớn nhất đang thấy (0 = không đọc được)
CT_DocSoCuoi(h) {
    lon := 0
    try {
        WinActivate("ahk_id " h), WinWaitActive("ahk_id " h, , 1)
        Sleep(200)
        WinGetPos(&x, &y, &w, &hh, "ahk_id " h)
        r := BC_DocVung(x, y, w, hh)
        if r {
            p := 1
            while (p := RegExMatch(r.Text, "i)NONAME[\s_.\-]*(\d{1,3})\b", &m, p))
                lon := Max(lon, Integer(m[1])), p += StrLen(m[0])
        }
    }
    return lon
}

; ----- Bảng nhắc đo -----
CT_Mo(*) {
    global CT_Gui, CT_O, CT_Ten
    if CT_Gui {
        CT_Dong_Bang()
        return
    }
    CT_DocMau()
    CT_Ten := IniRead(FILE_CAI, "do_mchart", "mau", CT_ThuTu[1])
    if !CT_Mau.Has(CT_Ten)
        CT_Ten := CT_ThuTu[1]
    ; +E0x08000000 = WS_EX_NOACTIVATE: bấm vào bảng không làm Modaris mất lệnh đang đo
    g := Gui("+AlwaysOnTop +ToolWindow -MinimizeBox +E0x08000000", "Đo và tính MChart")
    CT_Gui := g, o := {}, CT_O := o
    g.MarginX := 12, g.MarginY := 10
    g.SetFont("s10", "Segoe UI")
    g.Add("Text", "w40 h26 +0x200", "Mẫu")
    o.mau := g.Add("DropDownList", "x+4 yp w150", CT_ThuTu)
    o.mau.Text := CT_Ten
    o.mau.OnEvent("Change", (*) => CT_ChonMau(o.mau.Text))
    g.Add("Button", "x+8 yp-1 w98", "Sửa mẫu…").OnEvent("Click", CT_SuaMau)
    o.buoc := g.Add("Text", "xm y+12 w300 cGray", "")
    g.SetFont("s16 bold")
    o.tiep := g.Add("Text", "xm y+2 w300 h32", "")
    g.SetFont("s10 norm")
    g.Add("Button", "xm w96", "Bật lệnh đo").OnEvent("Click", CT_BatLenhDo)
    g.Add("Button", "x+6 w62", "◀ Lùi").OnEvent("Click", (*) => CT_Sang(-1))
    g.Add("Button", "x+6 w130", "Xong đoạn này ▶").OnEvent("Click", (*) => CT_Sang(1))
    o.ds := g.Add("ListView", "xm w300 h330 -Multi NoSortHdr Grid", ["", "Chỗ đo", "Dùng cho"])
    o.ds.ModifyCol(1, 34), o.ds.ModifyCol(2, 140), o.ds.ModifyCol(3, 104)
    o.ds.OnEvent("DoubleClick", (ctl, r) => (r ? CT_Sang(0, r - 1) : 0))
    g.SetFont("bold")
    o.tinh := g.Add("Button", "xm w300 h36", "Tính ngay tại đây")
    g.SetFont("norm")
    o.tinh.OnEvent("Click", MT_Mo)
    o.tao := g.Add("Button", "xm w300", "Tạo công thức vào MChart")
    o.tao.OnEvent("Click", CT_Tao)
    o.ghi := g.Add("Text", "xm w300 r3 cGray", "")
    g.Add("Button", "xm w146", "Làm lại từ đầu").OnEvent("Click", (*) => CT_Sang(0, 0))
    g.Add("Button", "x+8 w146", "Chép dò lỗi").OnEvent("Click", CT_DoMChart)
    g.OnEvent("Close", (*) => CT_Dong_Bang())
    if (CT_ViTri = "") {
        vt := ""
        if (h := TimModaris())
            try WinGetPos(&x, &y, &w, , "ahk_id " h), vt := "x" Max(x, x + w - 370) " y" y + 190
    } else
        vt := CT_ViTri
    CT_ChonMau(CT_Ten)
    g.Show("NoActivate " vt)
}

CT_Dong_Bang() {
    global CT_Gui, CT_ViTri
    if !CT_Gui
        return
    try {
        CT_Gui.GetPos(&x, &y)
        CT_ViTri := "x" x " y" y
        CT_Gui.Destroy()
    }
    CT_Gui := 0
}

CT_ChonMau(ten) {
    global CT_Ten, CT_Dong, CT_Do
    CT_Ten := ten
    try IniWrite(ten, FILE_CAI, "do_mchart", "mau")
    loi := CT_TachMau(CT_Mau[ten], &d, &c)
    CT_Dong := loi = "" ? d : [], CT_Do := loi = "" ? c : []
    CT_Sang(0, 0)
    CT_Bao(loi = "" ? "Đo bằng Length Measurement đúng thứ tự này. " CT_PhimDoc() " = xong đoạn, sang đoạn kế." : loi)
}

CT_PhimDoc() => "Ctrl+`` (phím dưới Esc)"

; sang đoạn kế / lùi lại / nhảy tới đoạn thứ n
CT_Sang(them, toi := "") {
    global CT_So
    CT_So := Max(0, Min(CT_Do.Length, toi = "" ? CT_So + them : toi))
    if !CT_Gui
        return
    o := CT_O, n := CT_Do.Length
    o.buoc.Text := !n ? "Mẫu này chưa dùng được" : CT_So = n ? "Đã đo đủ " n " đoạn" : "Đo tiếp, đoạn " CT_So + 1 " trên " n
    o.tiep.Text := !n ? "Bấm Sửa mẫu…" : CT_So = n ? "Bấm Tạo công thức" : CT_Do[CT_So + 1]
    o.tao.Enabled := o.tinh.Enabled := n > 0
    o.ds.Opt("-Redraw"), o.ds.Delete()
    for i, t in CT_Do {
        dung := ""
        for x in CT_Dong
            for q in x.phan
                if (q.loai = "cho" && q.stt = i) {
                    dung .= (dung = "" ? "" : ", ") x.ten
                    break
                }
        o.ds.Add(i = CT_So + 1 ? "Select Focus Vis" : "", i <= CT_So ? "✓" : i, t, dung)
    }
    o.ds.Opt("+Redraw")
}

; ============================================================
;  MÁY TÍNH: tính từng size ngay trong hộp, không cần Formula Editor
; ============================================================
MT_Gui := 0, MT_O := 0, MT_Dan := ""        ; MT_Dan: kết quả dạng bảng để chép sang Excel

MT_Mo(*) {
    global MT_Gui, MT_O
    if !CT_Do.Length
        return
    if MT_Gui
        try MT_Gui.Destroy()
    chu := MT_LayTuMChart()
    g := Gui("+AlwaysOnTop", "Tính thông số · mẫu " CT_Ten)
    MT_Gui := g, o := {}, MT_O := o
    g.SetFont("s10", "Segoe UI")
    o.nhac := g.Add("Text", "w640 r2", "")
    o.bang := g.Add("Edit", "xm w640 r9 +HScroll -Wrap WantTab T48", chu)
    g.Add("Text", "xm y+10", "«" CT_Do[1] "» (đoạn đo đầu tiên) là NONAME số:")
    o.so := g.Add("Edit", "x+6 yp-3 w60 Number", "")
    o.bao := g.Add("Text", "xm w640 r2 cRed", "")
    o.kq := g.Add("ListView", "xm w640 r10 Grid NoSortHdr", ["Tên dòng"])
    g.Add("Button", "xm w150", "Lấy lại từ MChart").OnEvent("Click", (*) => MT_NhanBang(MT_LayTuMChart()))
    g.Add("Button", "x+8 w200", "Chép kết quả (dán vào Excel)").OnEvent("Click", MT_Chep)
    g.Add("Button", "x+8 w90", "Đóng").OnEvent("Click", (*) => MT_DongLai())
    o.bang.OnEvent("Change", (*) => MT_Tinh(true))
    o.so.OnEvent("Change", (*) => MT_Tinh())
    g.OnEvent("Close", (*) => MT_DongLai()), g.OnEvent("Escape", (*) => MT_DongLai())
    OnClipboardChange(MT_ClipDoi)            ; anh chép bảng trong MChart là hộp tự nhận
    MT_Tinh(true)
    g.Show()
}

MT_DongLai() {
    global MT_Gui
    OnClipboardChange(MT_ClipDoi, 0)
    try MT_Gui.Destroy()
    MT_Gui := 0
}

MT_ClipDoi(loai) {
    if (loai = 1 && MT_Gui)
        try MT_NhanBang(A_Clipboard)
}

; chỉ nhận chữ trông giống bảng đo, còn lại bỏ qua
MT_NhanBang(chu) {
    if (!MT_Gui || !MT_DocBang(chu).dong.Length)
        return
    MT_O.bang.Value := StrReplace(StrReplace(chu, "`r"), "`n", "`r`n")
    MT_Tinh(true)
}

; thử chép cả bảng của MChart: gửi lệnh Select All + Copy (mã chuẩn của MFC, không sửa gì trong bảng).
; Không được thì trả về "" và clipboard trở lại như cũ.
MT_LayTuMChart() {
    if !(h := CT_CuaSoMChart())
        return ""
    cu := ClipboardAll(), chu := ""
    A_Clipboard := ""
    try {
        SendMessageTimeout_(h, 0x111, 0xE12A)     ; ID_EDIT_SELECT_ALL
        SendMessageTimeout_(h, 0x111, 0xE122)     ; ID_EDIT_COPY
        if ClipWait(0.6)
            chu := A_Clipboard
    }
    if MT_DocBang(chu).dong.Length
        return chu
    A_Clipboard := cu
    return ""
}

SendMessageTimeout_(h, msg, w) => DllCall("SendMessageTimeoutW", "Ptr", h, "UInt", msg, "Ptr", w, "Ptr", 0, "UInt", 2, "UInt", 1500, "Ptr*", 0)

; "12 3/16", "3/16", "12-3/16", "12.5", "12,5", "-1 1/2" → số; không phải số → ""
MT_So(t, &phanSo) {
    t := Trim(RegExReplace(t, "[\x{A0}\x{22}\x{2033}\s]+", " "))
    if RegExMatch(t, "^-?\d+([.,]\d+)?$")
        return Number(StrReplace(t, ",", "."))
    if (RegExMatch(t, "^(-?)(?:(\d+)[ \-])?(\d+)/(\d+)$", &m) && Integer(m[4])) {
        phanSo := true
        v := (m[2] = "" ? 0 : Integer(m[2])) + Integer(m[3]) / Integer(m[4])
        return m[1] = "-" ? -v : v
    }
    return ""
}

; đọc bảng chép từ MChart / Excel. Trả về {size: [...], dong: [{ten, gt: [...]}], phanSo}
MT_DocBang(chu) {
    kq := {size: [], dong: [], phanSo: false}
    cot := 0, ps := false
    for d in StrSplit(chu, "`n", "`r") {
        o := StrSplit(d, "`t")
        if (o.Length < 2)
            continue
        if !cot {
            for i, t in o
                if (Trim(t) = "Name") {
                    cot := i
                    loop o.Length - i
                        if (Trim(o[i + A_Index]) != "")
                            kq.size.Push(Trim(o[i + A_Index]))
                    break
                }
            if cot
                continue
        }
        ; bảng không có dòng tiêu đề: cột tên là ô NONAME_n
        c := cot
        if !c {
            for i, t in o
                if RegExMatch(Trim(t), "i)^NONAME[_ ]?\d+$") {
                    c := i
                    break
                }
        }
        if (!c || c > o.Length || Trim(o[c]) = "")
            continue
        gt := [], coSo := false
        loop o.Length - c {
            v := MT_So(o[c + A_Index], &ps)
            gt.Push(v), coSo := coSo || v != ""
        }
        if coSo
            kq.dong.Push({ten: Trim(o[c]), gt: gt})
    }
    if !kq.size.Length {
        n := 0
        for x in kq.dong
            n := Max(n, x.gt.Length)
        loop n
            kq.size.Push("Size " A_Index)
    }
    kq.phanSo := ps
    return kq
}

; tính một dòng của mẫu; giaTri[stt] = số đo của chỗ đo thứ stt. Thiếu số đo hoặc chia cho 0 → ""
MT_TinhDong(phan, giaTri) {
    i := 1
    dau := (c) => i <= phan.Length && phan[i].loai = "dau" && phan[i].chu = c
    tong() {
        v := tich()
        while (dau("+") || dau("-")) {
            c := phan[i].chu, i++, w := tich()
            v := (v = "" || w = "") ? "" : c = "+" ? v + w : v - w
        }
        return v
    }
    tich() {
        v := le()
        while (dau("*") || dau("/")) {
            c := phan[i].chu, i++, w := le()
            v := (v = "" || w = "" || (c = "/" && w = 0)) ? "" : c = "*" ? v * w : v / w
        }
        return v
    }
    le() {
        q := phan[i], i++
        if (q.loai = "dau") {        ; dấu (
            v := tong(), i++
            return v
        }
        return q.loai = "so" ? Number(q.chu) : giaTri[q.stt]
    }
    return tong()
}

; in kết quả: bảng inch phân số thì làm tròn tới 1/32, còn lại 2 số lẻ
MT_In(v, phanSo) {
    if (v = "")
        return "?"
    if !phanSo
        return RegExReplace(RegExReplace(Format("{:.2f}", v), "0+$"), "\.$")
    n := Round(Abs(v) * 32), am := v < 0 && n ? "-" : ""
    nguyen := n // 32, tu := Mod(n, 32), mau := 32
    while (tu && Mod(tu, 2) = 0)
        tu //= 2, mau //= 2
    return am (!tu ? nguyen : (nguyen ? nguyen " " : "") tu "/" mau)
}

; bangMoi = true: bảng vừa đổi → đoán lại số NONAME của đoạn đầu
MT_Tinh(bangMoi := false) {
    global MT_Dan
    static dangDat := false
    if (!MT_Gui || dangDat)
        return
    o := MT_O, n := CT_Do.Length, b := MT_DocBang(o.bang.Value)
    MT_Dan := ""
    theoSo := Map(), theoTen := Map(), lon := 0
    for x in b.dong {
        if RegExMatch(x.ten, "i)^NONAME[_ ]?(\d+)$", &m)
            theoSo[Integer(m[1])] := x, lon := Max(lon, Integer(m[1]))
        else
            theoTen[BoDau(x.ten)] := x
    }
    if (bangMoi && lon) {
        dangDat := true, o.so.Value := lon >= n ? lon - n + 1 : 1, dangDat := false
    }
    o.nhac.Text := b.dong.Length ? "Đọc được " b.dong.Length " dòng, " b.size.Length " size. Sửa số ngay trong ô dưới cũng được, kết quả tự tính lại."
        : "Chưa có bảng đo. Trong MChart anh bôi đen cả bảng (cả hàng tên size) rồi bấm Ctrl+C, hộp này tự nhận.`nHoặc gõ tay, các ô cách nhau bằng phím Tab: NONAME_1  12 3/8  12 7/8"
    so := o.so.Value = "" ? 1 : Integer(o.so.Value)
    dung := [], thieu := ""
    for i, t in CT_Do {
        x := theoTen.Has(BoDau(t)) ? theoTen[BoDau(t)] : theoSo.Has(so + i - 1) ? theoSo[so + i - 1] : 0
        dung.Push(x)
        if !x
            thieu .= (thieu = "" ? "" : ", ") t " (NONAME_" so + i - 1 ")"
    }
    o.bao.Text := b.dong.Length && thieu != "" ? "Bảng thiếu: " thieu : ""
    lv := o.kq
    lv.Opt("-Redraw"), lv.Delete()
    while (lv.GetCount("Col") > 1)
        lv.DeleteCol(2)
    lv.ModifyCol(1, 130)
    dan := "Tên dòng"
    for t in b.size
        lv.InsertCol(A_Index + 1, 72, t), dan .= "`t" t
    if b.dong.Length
        for d in CT_Dong {
            hang := [d.ten]
            loop b.size.Length {
                k := A_Index, gt := []
                for x in dung
                    gt.Push(x && k <= x.gt.Length ? x.gt[k] : "")
                hang.Push(MT_In(MT_TinhDong(d.phan, gt), b.phanSo))
            }
            lv.Add(, hang*)
            dan .= "`r`n"
            for t in hang
                dan .= (A_Index = 1 ? "" : "`t") t
        }
    lv.Opt("+Redraw")
    if b.dong.Length
        MT_Dan := dan
}

MT_Chep(*) {
    if (MT_Dan = "") {
        MT_O.bao.Text := "Chưa có kết quả để chép."
        return
    }
    OnClipboardChange(MT_ClipDoi, 0)         ; đừng tự nhận lại kết quả của chính mình
    A_Clipboard := MT_Dan
    SetTimer(() => (MT_Gui ? OnClipboardChange(MT_ClipDoi) : 0), -500)
    BaoTip("Đã chép kết quả. Mở Excel bấm Ctrl+V.")
}

CT_BatLenhDo(*) {
    if TheoMa.Has(LENH_DO)
        GuiPhim(TheoMa[LENH_DO], TimModaris())
}

CT_Bao(chu) {
    ; bảng có thể đã đóng giữa chừng → bỏ qua, không báo lỗi
    try CT_O.ghi.Text := chu
}

; ----- Sửa mẫu -----
CT_SuaMau(*) {
    ten0 := CT_Ten
    g := Gui("+AlwaysOnTop +Owner" CT_Gui.Hwnd, "Sửa mẫu đo")
    g.SetFont("s10", "Segoe UI")
    g.Add("Text", , "Tên mẫu (đổi tên khác rồi Lưu = thêm mẫu mới):")
    eTen := g.Add("Edit", "w460", ten0)
    g.Add("Text", , "Mỗi dòng: TÊN DÒNG = chỗ đo + chỗ đo. Dùng được + - * / ( ).`nVí dụ: V DUI = (Đùi trước + Đùi sau)/2")
    e := g.Add("Edit", "w460 r12 WantReturn", StrReplace(CT_Mau[ten0], "`n", "`r`n"))
    loi := g.Add("Text", "w460 r2 cRed", "")
    luu(*) {
        ten := Trim(RegExReplace(eTen.Value, "[\[\]]"))
        l := ten = "" ? "Chưa có tên mẫu." : CT_TachMau(e.Value, &d, &c)
        if (l != "") {
            loi.Text := l
            return
        }
        if !CT_Mau.Has(ten)
            CT_ThuTu.Push(ten)
        CT_Mau[ten] := StrReplace(Trim(e.Value, " `r`n"), "`r")
        CT_GhiMau(CT_ThuTu, CT_Mau)
        g.Destroy()
        veBang(ten)
    }
    xoa(*) {
        if (CT_ThuTu.Length < 2) {
            loi.Text := "Phải giữ lại ít nhất một mẫu."
            return
        }
        if (MsgBox("Xóa mẫu «" ten0 "»?", "Sửa mẫu đo", "YesNo Icon? Owner" g.Hwnd) != "Yes")
            return
        CT_Mau.Delete(ten0)
        for i, t in CT_ThuTu
            if (t = ten0) {
                CT_ThuTu.RemoveAt(i)
                break
            }
        CT_GhiMau(CT_ThuTu, CT_Mau)
        g.Destroy()
        veBang(CT_ThuTu[1])
    }
    veBang(ten) {
        if !CT_Gui
            return
        CT_O.mau.Delete(), CT_O.mau.Add(CT_ThuTu), CT_O.mau.Text := ten
        CT_ChonMau(ten)
    }
    g.Add("Button", "w110 Default", "Lưu").OnEvent("Click", luu)
    g.Add("Button", "x+8 w110", "Xóa mẫu này").OnEvent("Click", xoa)
    g.Add("Button", "x+8 w110", "Hủy").OnEvent("Click", (*) => g.Destroy())
    g.OnEvent("Escape", (*) => g.Destroy())
    g.Show()
}

; ----- Tạo công thức -----
CT_Tao(*) {
    n := CT_Do.Length
    if !n
        return
    CT_Gui.Opt("+OwnDialogs")         ; hộp hỏi nằm trên bảng nhắc, không bị che
    o := CT_SanSangMChart()
    if !o
        return
    ; đoán số của đoạn đầu: n đoạn vừa đo là n dòng NONAME cuối cùng trong bảng
    CT_Bao("Đang đọc bảng MChart…")
    try CT_Gui.Hide()                 ; bảng nhắc có thể đang che MChart
    lon := CT_DocSoCuoi(o.win)
    try CT_Gui.Show("NoActivate")
    CT_Bao("")
    doan := lon >= n ? lon - n + 1 : 1
    nhac := lon >= n ? "Em đọc thấy bảng MChart có tới NONAME_" lon "."
        : lon ? "Em chỉ đọc thấy tới NONAME_" lon ", mẫu này cần " n " đoạn. Đo chưa đủ thì bấm Cancel."
        : "Em không đọc được số trong bảng MChart. Chưa đo thì bấm Cancel."
    hoi := InputBox(nhac "`n`n«" CT_Do[1] "» (đoạn đo đầu tiên) là NONAME số mấy?`nBảng phải có đủ " n " dòng tính từ số này.", "Đo và tính MChart", "w400 h210", doan)
    if (hoi.Result != "OK") {
        CT_Bao("Chưa tạo gì.")
        return
    }
    if !(IsInteger(Trim(hoi.Value)) && Integer(Trim(hoi.Value)) > 0) {
        CT_Bao("Số NONAME phải là số từ 1 trở lên. Chưa tạo gì.")
        return
    }
    so := Integer(Trim(hoi.Value))
    pid := WinGetPID("ahk_id " o.win), xong := 0, tong := CT_Dong.Length
    for x in CT_Dong {
        f := CT_CongThuc(x, so)
        CT_Bao("Đang tạo " x.ten " = " f " …")
        try {
            ControlSetText(f, o.congThuc)
            ControlSetText(x.ten, o.ten)
            ControlClick(o.nut, , , , , "NA")
        } catch as e {
            CT_Bao("Dừng ở " x.ten ". Đã bấm Create " xong "/" tong " dòng.")
            MsgBox("Không điền được ô: " e.Message, "Đo và tính MChart", "Icon! 0x40000")
            return
        }
        Sleep(500)
        ; MChart báo lỗi (hộp thoại) → dừng, cho anh xem
        if (hl := WinExist("ahk_class #32770 ahk_pid " pid)) {
            loi := ""
            try for c in WinGetControlsHwnd("ahk_id " hl)
                if (WinGetClass("ahk_id " c) = "Static")
                    loi .= ControlGetText(c) " "
            WinActivate("ahk_id " hl)
            CT_Bao("Dừng ở " x.ten ". Đã bấm Create " xong "/" tong " dòng.")
            MsgBox("MChart báo khi tạo " x.ten ":`n" Trim(loi) "`n`nĐã dừng. Đã tạo xong " xong " dòng trước đó.", "Đo và tính MChart", "Icon! 0x40000")
            return
        }
        xong++
    }
    CT_Sang(0, n)
    CT_Bao("Đã bấm Create " xong "/" tong " dòng (NONAME_" so " đến NONAME_" so + n - 1 "). Anh xem lại trong bảng MChart.")
}

; ----- Phím tắt -----
Hotkey(PHIM_CT, CT_Mo)
HotIf((*) => CT_Gui && WinActive(MODARIS_WIN))
Hotkey(PHIM_CT_TIEP, (*) => CT_Sang(1))
HotIf()
