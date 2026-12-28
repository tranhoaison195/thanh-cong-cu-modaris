; ============================================================
;  ĐO VÀ TÍNH MCHART (nút Σ, Ctrl+Shift+F)
;  Một hộp duy nhất: nhắc tên đoạn cần đo theo mẫu (Quần, Áo hoặc mẫu tự thêm), anh đo bằng
;  Length Measurement tới đâu thì kết quả từng size hiện tới đó.
;  Lấy số bằng cách nhờ MChart chép bảng (Select All + Copy) sau mỗi lần bấm chuột trong Modaris,
;  clipboard của anh được trả lại như cũ. MChart không cho chép kiểu đó thì đo hết rồi tự bấm
;  Ctrl+A, Ctrl+C trong MChart, hộp tự nhận.
;  Công cụ không biết anh đo nhầm đường; nó chỉ nhắc thứ tự.
;  Mẫu nằm trong file do-mchart-mau.txt (UTF-8), sửa bằng nút «Sửa mẫu…»:
;     [Quần]
;     S CAP = Cạp trước + Cạp sau
;     V DUI = (Đùi trước + Đùi sau)/2
;  Chỉ gõ vào ô Formula Editor, không đụng file rập.
;  File này được #Include trong thanh-cong-cu-modaris.ahk.
; ============================================================

PHIM_CT := "^+f"                   ; Ctrl+Shift+F: mở / đóng bảng đo
FILE_CT := A_ScriptDir "\tao-cong-thuc-quan.ini"      ; file cũ, chỉ còn đọc mẫu quần anh đã sửa
FILE_MAU := A_ScriptDir "\do-mchart-mau.txt"
LENH_DO := "F8|Measurements · Dynamic|Length Measurement"
LENH_MO_MCHART := "F8|Measurements · Dynamic|Charts Manager"

MAU_QUAN := "S CAP = Cạp trước + Cạp sau`nVONG MONG = Mông trước + Mông sau`nV DUI = (Đùi trước + Đùi sau)/2`nV GOI = (Gối trước + Gối sau)/2`nV BAP = (Bắp trước + Bắp sau)/2`nV GAU = (Gấu trước + Gấu sau)/2"
MAU_AO := "V NGUC = Ngực trước trái + Ngực trước phải + Ngực sau`nV EO = Eo trước trái + Eo trước phải + Eo sau`nV LAI = Lai trước trái + Lai trước phải + Lai sau`nV BAP TAY = Bắp tay to + Bắp tay bé`nV CUA TAY = Cửa tay to + Cửa tay bé"

CT_Mau := Map(), CT_ThuTu := [], CT_Ten := "", CT_Dong := [], CT_Do := []
CT_Gui := 0, CT_O := 0, CT_ViTri := ""
CT_Bang := 0           ; bảng đo đọc được gần nhất (MT_DocBang)
CT_Goc := 0            ; Map các số NONAME có sẵn trước khi đo bằng hộp này; 0 = chưa thấy MChart
CT_Bo := Map()         ; các số NONAME bị bỏ vì đo lại
CT_Tay := false        ; bảng do anh tự chép: lấy các dòng NONAME cuối cùng
CT_Hong := 0           ; số lần liên tiếp không tự đọc được
CT_Seq := 0, CT_ClipCu := "", CT_DangDoc := false
CT_Dan := ""           ; kết quả dạng bảng để chép sang Excel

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

; ----- Hộp đo -----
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
    ; +E0x08000000 = WS_EX_NOACTIVATE: bấm vào hộp không làm Modaris mất lệnh đang đo
    g := Gui("+AlwaysOnTop +ToolWindow -MinimizeBox +E0x08000000", "Đo và tính MChart")
    CT_Gui := g, o := {}, CT_O := o
    g.MarginX := 12, g.MarginY := 10
    g.SetFont("s10", "Segoe UI")
    g.Add("Text", "w62 h26 +0x200", "Đang đo")
    o.mau := g.Add("DropDownList", "x+4 yp w150", CT_ThuTu)
    o.mau.Text := CT_Ten
    o.mau.OnEvent("Change", (*) => CT_ChonMau(o.mau.Text))
    o.buoc := g.Add("Text", "xm y+10 w680 c505A66", "")
    g.SetFont("s18 bold")
    o.tiep := g.Add("Text", "xm y+0 w680 h36 c00536B", "")
    g.SetFont("s10 norm")
    o.kq := g.Add("ListView", "xm w680 h210 -Multi NoSortHdr Grid", ["Thông số", "Chỗ đo"])
    g.SetFont("bold")
    o.chinh := g.Add("Button", "xm w170 h34", "Chép sang Excel")
    g.SetFont("norm")
    o.chinh.OnEvent("Click", CT_NutChinh)
    o.lui := g.Add("Button", "x+8 w170 h34", "Đo lại đoạn vừa rồi")
    o.lui.OnEvent("Click", CT_DoLai)
    g.Add("Button", "x+8 w90 h34", "Khác ▾").OnEvent("Click", CT_MenuKhac)
    o.ghi := g.Add("Text", "xm w680 r2 c505A66", "")
    g.OnEvent("Close", (*) => CT_Dong_Bang())
    if (CT_ViTri = "") {
        vt := ""
        if (h := TimModaris())
            try WinGetPos(&x, &y, &w, , "ahk_id " h), vt := "x" Max(x, x + w - 750) " y" y + 190
    } else
        vt := CT_ViTri
    CT_ChonMau(CT_Ten)
    g.Show("NoActivate " vt)
    OnClipboardChange(CT_ClipDoi)
    SetTimer(CT_Canh, 250)
}

CT_Dong_Bang() {
    global CT_Gui, CT_ViTri
    if !CT_Gui
        return
    SetTimer(CT_Canh, 0)
    OnClipboardChange(CT_ClipDoi, 0)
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
    CT_LamLai()
    if (loi != "")
        CT_Bao(loi)
}

; bắt đầu bộ đo mới: các dòng đang có trong MChart coi như của lần trước
CT_LamLai(*) {
    global CT_Bang, CT_Goc, CT_Bo, CT_Tay, CT_Hong
    CT_Bang := 0, CT_Goc := 0, CT_Bo := Map(), CT_Tay := false, CT_Hong := 0
    CT_Bao("Đã đo sẵn trong MChart rồi thì vào MChart bấm Ctrl+A, Ctrl+C, hộp này tự nhận.")
    CT_LayGoc()
    CT_Ve()
}

CT_LayGoc() {
    global CT_Goc, CT_Bang
    if !CT_CuaSoMChart()
        return false
    CT_Goc := Map()
    if (b := CT_DocTuDong()) {
        for x in CT_DongNoname(b)
            CT_Goc[x.so] := 1
        CT_Bang := b
    }
    return true
}

; canh chuột: anh vừa bấm trong cửa sổ Modaris thì đọc lại bảng MChart
CT_Canh() {
    global CT_Hong, CT_Bang
    static hen := 0, dem := 0, coMC := -1
    if (!CT_Gui || CT_DangDoc)
        return
    bam := DllCall("GetAsyncKeyState", "Int", 1, "Short")
    if (bam && (h := WinActive(MODARIS_WIN)) && LaCuaSoChinh(h))
        hen := A_TickCount + 500
    if (Mod(++dem, 6) = 0) {
        co := CT_CuaSoMChart() ? 1 : 0
        if (co && !CT_Goc && !CT_Tay)
            CT_LayGoc(), CT_Ve()
        else if (co != coMC)
            CT_Ve()
        coMC := co
    }
    if (!hen || A_TickCount < hen || CT_Tay || !CT_Goc || !CT_CuaSoMChart())
        return
    hen := 0
    if (b := CT_DocTuDong()) {
        cu := CT_DongDo().Length
        CT_Hong := 0, CT_Bang := b
        if (CT_DongDo().Length > cu)
            CT_Bao("")
    } else
        CT_Hong++
    CT_Ve()
}

; nhờ MChart chép cả bảng: gửi lệnh Select All + Copy (mã chuẩn của MFC, không sửa gì trong bảng),
; rồi trả clipboard của anh lại như cũ. Không được thì trả về 0.
CT_DocTuDong() {
    global CT_Seq, CT_ClipCu, CT_DangDoc
    if !(h := CT_CuaSoMChart())
        return 0
    CT_DangDoc := true, b := 0
    try {
        seq := DllCall("GetClipboardSequenceNumber", "UInt")
        if (seq != CT_Seq)
            CT_ClipCu := ClipboardAll()
        SendMessageTimeout_(h, 0x111, 0xE12A)     ; ID_EDIT_SELECT_ALL
        SendMessageTimeout_(h, 0x111, 0xE122)     ; ID_EDIT_COPY
        Sleep(30)
        if (DllCall("GetClipboardSequenceNumber", "UInt") != seq) {
            try b := MT_DocBang(A_Clipboard)
            A_Clipboard := CT_ClipCu
            if (b && !b.dong.Length && !b.coTen)
                b := 0
        }
        CT_Seq := DllCall("GetClipboardSequenceNumber", "UInt")
    }
    CT_DangDoc := false
    return b
}

SendMessageTimeout_(h, msg, w) => DllCall("SendMessageTimeoutW", "Ptr", h, "UInt", msg, "Ptr", w, "Ptr", 0, "UInt", 2, "UInt", 500, "Ptr*", 0)

; anh tự bấm Ctrl+C trong MChart → nhận luôn. Chữ khác thì bỏ qua.
CT_ClipDoi(loai) {
    global CT_Bang, CT_Tay, CT_Seq
    if (loai != 1 || !CT_Gui || CT_DangDoc || DllCall("GetClipboardSequenceNumber", "UInt") = CT_Seq)
        return
    try chu := A_Clipboard
    catch
        return
    if !RegExMatch(chu, "i)NONAME[_ ]?\d")
        return
    b := MT_DocBang(chu)
    if !b.dong.Length
        return
    CT_Bang := b, CT_Tay := true
    CT_Ve()
    n := Min(CT_DongNoname(b).Length, CT_Do.Length)
    CT_Bao(n < CT_Do.Length ? "Bảng vừa chép mới có " n " dòng đo, mẫu này cần " CT_Do.Length "."
        : "Đã lấy " n " dòng đo cuối cùng trong bảng, theo đúng thứ tự chỗ đo.")
}

; các dòng NONAME_n của bảng, xếp theo số
CT_DongNoname(b) {
    ds := []
    for x in b.dong
        if RegExMatch(x.ten, "i)^NONAME[_ ]?(\d+)$", &m) {
            so := Integer(m[1]), i := ds.Length + 1
            while (i > 1 && ds[i - 1].so > so)
                i--
            ds.InsertAt(i, {so: so, gt: x.gt})
        }
    return ds
}

; các dòng đo ứng với CT_Do, theo thứ tự (có thể chưa đủ)
CT_DongDo() {
    kq := []
    if !CT_Bang
        return kq
    for x in CT_DongNoname(CT_Bang)
        if (!CT_Bo.Has(x.so) && (CT_Tay || !(CT_Goc && CT_Goc.Has(x.so))))
            kq.Push(x)
    while (kq.Length > CT_Do.Length)
        CT_Tay ? kq.RemoveAt(1) : kq.Pop()
    return kq
}

CT_DoLai(*) {
    ds := CT_DongDo()
    if !ds.Length
        return
    CT_Bo[ds[ds.Length].so] := 1
    CT_Bao("Anh đo lại «" CT_Do[ds.Length] "». Dòng cũ vẫn còn trong MChart, hộp này không tính nó nữa.")
    CT_Ve()
}

CT_NutChinh(*) {
    if (CT_O.chinh.Text = "Mở MChart") {
        if (m := TimModaris())
            GuiPhim(TheoMa[LENH_MO_MCHART], m)
        return
    }
    if (CT_Dan = "")
        return
    A_Clipboard := CT_Dan
    CT_Bao("Đã chép. Mở Excel bấm Ctrl+V.")
}

CT_MenuKhac(*) {
    m := Menu()
    m.Add("Làm lại từ đầu", CT_LamLai)
    m.Add("Bật lệnh đo", CT_BatLenhDo)
    m.Add("Sửa mẫu…", CT_SuaMau)
    m.Add("Tạo công thức vào MChart", CT_Tao)
    m.Add()
    m.Add("Chép dò lỗi", CT_DoMChart)
    m.Show()
}

; vẽ lại hộp theo bảng đo hiện có
CT_Ve() {
    global CT_Dan
    if !CT_Gui
        return
    o := CT_O, n := CT_Do.Length, ds := CT_DongDo(), co := ds.Length, xong := n && co = n
    coMC := CT_CuaSoMChart()
    khongDoc := !CT_Tay && !co && CT_Hong >= 6     ; bấm nhiều lần mà không đọc được gì
    if !n
        o.buoc.Text := "Mẫu này chưa dùng được", o.tiep.Text := "Bấm Khác, Sửa mẫu…"
    else if xong
        o.buoc.Text := "Đã đo đủ " n " đoạn", o.tiep.Text := "Xong"
    else if (!coMC && !co)
        o.buoc.Text := "MChart chưa mở nên chưa đọc được số đo", o.tiep.Text := "Mở MChart trước"
    else if khongDoc
        o.buoc.Text := "Không tự đọc được MChart. Đo đủ " n " đoạn theo thứ tự ở dưới, rồi:", o.tiep.Text := "Vào MChart bấm Ctrl+A, Ctrl+C"
    else
        o.buoc.Text := "Đo đoạn này (" co + 1 " trên " n ")", o.tiep.Text := CT_Do[co + 1]
    moMC := !coMC && !co && TheoMa.Has(LENH_MO_MCHART)
    o.chinh.Text := moMC ? "Mở MChart" : "Chép sang Excel"
    size := CT_Bang ? CT_Bang.size : [], ps := CT_Bang && CT_Bang.phanSo
    lv := o.kq
    lv.Opt("-Redraw"), lv.Delete()
    while (lv.GetCount("Col") > 2)
        lv.DeleteCol(3)
    lv.ModifyCol(1, 110), lv.ModifyCol(2, 320)
    CT_Dan := "Thông số"
    for t in size
        lv.InsertCol(A_Index + 2, "60 Right", t), CT_Dan .= "`t" t
    coKq := false
    for d in CT_Dong {
        cho := "", du := true, dang := false
        for q in d.phan
            if (q.loai = "cho") {
                cho .= (cho = "" ? "" : ", ") (q.stt <= co ? "✓ " : q.stt ". ") q.chu
                du := du && q.stt <= co, dang := dang || q.stt = co + 1
            }
        hang := [d.ten, cho], CT_Dan .= "`r`n" d.ten
        loop size.Length {
            k := A_Index, gt := []
            for x in ds
                gt.Push(k <= x.gt.Length ? x.gt[k] : "")
            v := du ? MT_In(MT_TinhDong(d.phan, gt), ps) : ""
            hang.Push(v), CT_Dan .= "`t" v
        }
        coKq := coKq || (du && size.Length)
        lv.Add(dang && !xong ? "Select Focus Vis" : "", hang*)
    }
    lv.Opt("+Redraw")
    if !coKq
        CT_Dan := ""
    o.chinh.Enabled := moMC || coKq
    o.lui.Enabled := co > 0 && !CT_Tay       ; bảng tự chép thì không biết đoạn nào vừa đo
}

; ============================================================
;  TÍNH: đọc bảng chép ra và tính từng size
; ============================================================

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
    kq := {size: [], dong: [], phanSo: false, coTen: false}      ; coTen: có hàng tiêu đề «Name»
    cot := 0, ps := false
    for d in StrSplit(chu, "`n", "`r") {
        o := StrSplit(d, "`t")
        if (o.Length < 2)
            continue
        if !cot {
            for i, t in o
                if (Trim(t) = "Name") {
                    cot := i, kq.coTen := true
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
    if !CT_Gui
        return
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
    CT_Bao("Đã bấm Create " xong "/" tong " dòng (NONAME_" so " đến NONAME_" so + n - 1 "). Anh xem lại trong bảng MChart.")
}

; ----- Phím tắt -----
Hotkey(PHIM_CT, CT_Mo)
