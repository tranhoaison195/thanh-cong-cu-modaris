; ============================================================
;  ĐO VÀ TÍNH MCHART (nút Σ, Ctrl+Shift+F)
;  Bảng nhỏ nhắc từng chỗ cần đo theo mẫu (Quần, Áo hoặc mẫu tự thêm). Đo bằng Length Measurement
;  theo đúng thứ tự đó, xong bấm «Tạo công thức»: công cụ thay tên chỗ đo bằng NONAME_n,
;  điền Formula Editor của MChart và bấm Create cho từng dòng.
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
    o.tao := g.Add("Button", "xm w300 h36", "Tạo công thức vào MChart")
    o.tao.OnEvent("Click", CT_Tao)
    o.ghi := g.Add("Text", "xm w300 r3 cGray", "")
    g.Add("Button", "xm w146", "Làm lại từ đầu").OnEvent("Click", (*) => CT_Sang(0, 0))
    g.Add("Button", "x+8 w146", "Dò ô MChart").OnEvent("Click", CT_DoMChart)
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
    o.tao.Enabled := n > 0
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
    o := CT_TimMChart()
    if !o {
        MsgBox("Không tìm thấy ô Formula Editor (nút Create) của MChart.`n`nAnh mở MChart và bật Formula Editor (như lúc anh tự gõ công thức), rồi bấm lại.`nNếu vẫn lỗi, bấm «Dò ô MChart» và gửi file do-mchart.txt cho em.", "Đo và tính MChart", "Icon! 0x40000")
        return
    }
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
