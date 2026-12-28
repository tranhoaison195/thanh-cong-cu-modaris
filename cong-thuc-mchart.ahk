; ============================================================
;  ĐO VÀ TÍNH MCHART (nút Σ, Ctrl+Shift+F)
;  Làm thay các bước tay trong MChart: bấm cuộn thước, dấu +, cuộn thước, Create.
;   - «Cộng 2 / 3 / 4 đoạn vừa đo»: tự tìm các cuộn thước cuối bảng, bấm vào để MChart ghi tên
;     (Quick Insertion), ghép công thức rồi bấm Create. Kết quả từng size hiện trong MChart.
;   - «Tính cả mẫu»: đo đủ các chỗ của mẫu theo thứ tự rồi tạo hết các dòng một lần.
;  Dòng chưa đặt tên thì cột Name trống, tên thật là NONAME (dòng đầu), NONAME_2, NONAME_3…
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
LENH_MO_MCHART := "F8|Measurements · Dynamic|Charts Manager"

MAU_QUAN := "S CAP = Cạp trước + Cạp sau`nVONG MONG = Mông trước + Mông sau`nV DUI = (Đùi trước + Đùi sau)/2`nV GOI = (Gối trước + Gối sau)/2`nV BAP = (Bắp trước + Bắp sau)/2`nV GAU = (Gấu trước + Gấu sau)/2"
MAU_AO := "V NGUC = Ngực trước trái + Ngực trước phải + Ngực sau`nV EO = Eo trước trái + Eo trước phải + Eo sau`nV LAI = Lai trước trái + Lai trước phải + Lai sau`nV BAP TAY = Bắp tay to + Bắp tay bé`nV CUA TAY = Cửa tay to + Cửa tay bé"

CT_Mau := Map(), CT_ThuTu := [], CT_Ten := "", CT_Dong := [], CT_Do := []
CT_Gui := 0, CT_O := 0, CT_ViTri := ""
PHIM_CT_CONG := "^``"              ; Ctrl+` (phím dưới Esc): cộng 2 đoạn vừa đo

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
        f .= q.loai = "cho" ? CT_TenDong(so + q.stt - 1) : q.chu
    return f
}

CT_TenDong(so) => so = 1 ? "NONAME" : "NONAME_" so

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

; ----- Tìm và bấm cuộn thước (dòng đo) trong bảng MChart -----
; Tìm theo màu vàng của biểu tượng ở cột Type. Trả về mảng {x, y} trên màn hình, từ trên xuống.
CT_TimThuoc(o) {
    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " o.win)
    WinGetPos(, &ny, , , "ahk_id " o.nut)
    x0 := wx, y0 := wy + 80, w := ww * 6 // 10, h := ny - 50 - y0      ; bỏ thanh công cụ ở trên, Formula Editor ở dưới
    if (w < 50 || h < 30)
        return []
    ; chụp vùng bảng vào bộ nhớ (BGRA)
    man := DllCall("GetDC", "Ptr", 0, "Ptr"), dc := DllCall("CreateCompatibleDC", "Ptr", man, "Ptr")
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)
    bmp := DllCall("CreateDIBSection", "Ptr", man, "Ptr", bi, "UInt", 0, "Ptr*", &bit := 0, "Ptr", 0, "UInt", 0, "Ptr")
    cu := DllCall("SelectObject", "Ptr", dc, "Ptr", bmp, "Ptr")
    DllCall("BitBlt", "Ptr", dc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", man, "Int", x0, "Int", y0, "UInt", 0x00CC0020)
    DllCall("GdiFlush")
    diem := [], cot := Map(), y := 0
    while (y < h) {
        x := 0, hang := bit + y * w * 4
        while (x < w) {
            c := NumGet(hang + x * 4, "UInt")
            if ((c & 0xFF) < 90 && ((c >> 16) & 0xFF) > 170 && ((c >> 8) & 0xFF) > 120) {
                diem.Push({x: x, y: y})
                k := x // 8, cot[k] := cot.Get(k, 0) + 1
            }
            x += 2
        }
        y += 2
    }
    DllCall("SelectObject", "Ptr", dc, "Ptr", cu), DllCall("DeleteObject", "Ptr", bmp)
    DllCall("DeleteDC", "Ptr", dc), DllCall("ReleaseDC", "Ptr", 0, "Ptr", man)
    ; các cuộn thước nằm thẳng một cột: lấy dải rộng 40 px nhiều điểm vàng nhất
    tot := 0, dau := 0
    for k in cot {
        t := 0
        loop 5
            t += cot.Get(k + A_Index - 1, 0)
        if (t > tot)
            tot := t, dau := k
    }
    kq := [], nhom := 0
    them() {
        if (nhom && nhom.n >= 25 && nhom.y2 - nhom.y1 >= 10)
            kq.Push({x: x0 + nhom.sx // nhom.n, y: y0 + (nhom.y1 + nhom.y2) // 2})
    }
    for d in diem {
        if (d.x // 8 < dau || d.x // 8 > dau + 4)
            continue
        if (!nhom || d.y - nhom.y2 > 10)
            them(), nhom := {n: 0, sx: 0, y1: d.y, y2: d.y}
        nhom.n++, nhom.sx += d.x, nhom.y2 := d.y
    }
    them()
    return kq
}

CT_DauVet(ds) {
    s := ""
    for d in ds
        s .= d.y ","
    return s
}

; cuộn bảng xuống cuối, trả về các cuộn thước đang thấy
CT_CuonCuoi(o) {
    WinGetPos(&wx, , &ww, , "ahk_id " o.win), WinGetPos(, &ny, , , "ahk_id " o.nut)
    ds := CT_TimThuoc(o)
    if ds.Length
        MouseMove(ds[1].x + 60, ds[1].y, 0)
    else
        MouseMove(wx + ww * 35 // 100, ny - 150, 0)
    yen := 0
    loop 40 {
        Click("WheelDown"), Click("WheelDown"), Click("WheelDown")
        Sleep(120)
        moi := CT_TimThuoc(o)
        yen := CT_DauVet(moi) = CT_DauVet(ds) ? yen + 1 : 0, ds := moi
        if (yen >= 2)
            break
    }
    return ds
}

; bấm một cuộn thước, đọc tên dòng mà MChart ghi vào ô Measure Formula ("" = không ghi gì)
CT_DocTen(o, d) {
    ControlSetText("", o.congThuc)
    Sleep(60)
    MouseMove(d.x - 2, d.y, 0), Sleep(20)
    Click(d.x, d.y)
    loop 15 {
        Sleep(60)
        if ((t := Trim(ControlGetText(o.congThuc), " +")) != "") {
            ControlSetText("", o.congThuc)
            return t
        }
    }
    return ""
}

CT_SoCua(ten) => ten = "NONAME" ? 1 : RegExMatch(ten, "i)^NONAME_(\d+)$", &m) ? Integer(m[1]) : 0

; lấy tên n đoạn vừa đo, theo thứ tự đo. Không lấy được thì báo và trả về 0.
CT_TenVuaDo(o, n) {
    CoordMode("Mouse", "Screen")
    MouseGetPos(&mx, &my)
    ds := CT_CuonCuoi(o), ten := []
    try {
        if !ds.Length
            return CT_Loi("Không thấy dòng đo nào (cuộn thước) trong bảng MChart.")
        ; bấm từ trên xuống, dòng cuối bấm sau cùng để dòng kết quả nằm ngay dưới nó
        loop Min(n, ds.Length) {
            d := ds[ds.Length - Min(n, ds.Length) + A_Index]
            if ((t := CT_DocTen(o, d)) = "")
                return CT_Loi("Bấm vào cuộn thước mà MChart không ghi tên. Anh tích ô Quick Insertion trong Formula Editor rồi bấm lại.")
            ten.Push(t)
        }
    } finally
        MouseMove(mx, my, 0)
    ; NONAME phải liền số nhau, không thì có đoạn chưa đo hoặc đã tính rồi
    loop ten.Length - 1
        if (CT_SoCua(ten[A_Index]) && CT_SoCua(ten[A_Index + 1]) && CT_SoCua(ten[A_Index + 1]) != CT_SoCua(ten[A_Index]) + 1)
            return CT_Loi("Các đoạn cuối là " CT_Noi(ten, ", ") ", không liền nhau. Chưa đo đủ " n " đoạn mới nên em chưa cộng.")
    ; các dòng khuất phía trên: suy ra từ số của dòng đầu tiên đang thấy
    while (ten.Length < n) {
        so := CT_SoCua(ten[1])
        if (so < 2)
            return CT_Loi("Bảng MChart mới có " ten.Length " đoạn, cần " n " đoạn.")
        ten.InsertAt(1, CT_TenDong(so - 1))
    }
    return ten
}

CT_Noi(ds, giua) {
    s := ""
    for t in ds
        s .= (A_Index = 1 ? "" : giua) t
    return s
}

CT_Loi(chu) {
    CT_Bao(chu)
    if !CT_Gui
        BaoTip(chu)
    return 0
}

; điền Formula Editor và bấm Create. Trả về "" nếu MChart nhận, không thì chữ báo lỗi.
CT_BamCreate(o, f, ten := "") {
    try {
        ControlSetText(f, o.congThuc)
        ControlSetText(ten, o.ten)
        Sleep(80)
        ControlClick(o.nut, , , , , "NA")
    } catch as e
        return "Không điền được ô: " e.Message
    pid := WinGetPID("ahk_id " o.win)
    loop 25 {
        Sleep(80)
        if (hl := WinExist("ahk_class #32770 ahk_pid " pid)) {      ; MChart báo lỗi → để anh xem
            loi := ""
            try for c in WinGetControlsHwnd("ahk_id " hl)
                if (WinGetClass("ahk_id " c) = "Static")
                    loi .= ControlGetText(c) " "
            WinActivate("ahk_id " hl)
            return "MChart báo: " Trim(loi)
        }
        if (Trim(ControlGetText(o.congThuc)) = "")          ; tạo xong MChart tự xóa ô
            return ""
    }
    return "MChart không nhận công thức " f
}

; chạy một việc cần thao tác trên MChart: ẩn hộp, khóa bấm chồng
CT_LamViec(viec) {
    static dang := false
    if dang
        return
    dang := true
    try {
        if !(o := CT_SanSangMChart())
            return
        try CT_Gui.Hide()             ; hộp có thể đang che bảng MChart
        try WinActivate("ahk_id " o.win), WinWaitActive("ahk_id " o.win, , 1)
        Sleep(150)
        viec(o)
    } catch as e
        CT_Loi("Có lỗi: " e.Message)
    finally {
        dang := false
        try CT_Gui.Show("NoActivate")
    }
}

; cộng n đoạn vừa đo
CT_Cong(n, *) {
    doi := false
    try doi := CT_O.doi.Value
    CT_LamViec(viec)
    viec(o) {
        if !(ten := CT_TenVuaDo(o, n))
            return
        f := CT_Noi(ten, " + ")
        if doi
            f := "(" f ")/2"
        loi := CT_BamCreate(o, f)
        CT_Loi(loi = "" ? "Đã tạo " f ". Kết quả ở dòng mới trong MChart." : loi)
    }
}

; tạo hết các dòng của mẫu từ n đoạn vừa đo
CT_Tao(*) {
    n := CT_Do.Length
    if !n
        return
    CT_LamViec(viec)
    viec(o) {
        if !(cuoi := CT_TenVuaDo(o, 1))
            return
        so := CT_SoCua(cuoi[1]) - n + 1
        if !CT_SoCua(cuoi[1])
            return CT_Loi("Dòng đo cuối đã đặt tên «" cuoi[1] "», em không biết các đoạn trước là dòng nào.")
        if (so < 1)
            return CT_Loi("Bảng mới có tới " cuoi[1] ", mẫu này cần đo đủ " n " đoạn.")
        if (MsgBox("«" CT_Do[1] "» là " CT_TenDong(so) ", «" CT_Do[n] "» là " cuoi[1] ".`n`nTạo " CT_Dong.Length " dòng công thức?", "Đo và tính MChart", "YesNo Icon? 0x40000") != "Yes")
            return CT_Loi("Chưa tạo gì.")
        xong := 0
        for x in CT_Dong {
            loi := CT_BamCreate(o, CT_CongThuc(x, so), x.ten)
            if (loi != "")
                return CT_Loi("Dừng ở " x.ten ", đã tạo " xong "/" CT_Dong.Length " dòng. " loi)
            xong++
        }
        CT_Loi("Đã tạo " xong " dòng trong MChart.")
    }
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
    g.Add("Text", "w430", "Đo xong các đoạn cần cộng, rồi bấm:")
    g.SetFont("s13 bold")
    g.Add("Button", "xm w430 h48", "Cộng 2 đoạn vừa đo").OnEvent("Click", (*) => CT_Cong(2))
    g.SetFont("s10 norm")
    g.Add("Button", "xm w130 h32", "Cộng 3 đoạn").OnEvent("Click", (*) => CT_Cong(3))
    g.Add("Button", "x+8 w130 h32", "Cộng 4 đoạn").OnEvent("Click", (*) => CT_Cong(4))
    o.doi := g.Add("Checkbox", "x+14 yp h32", "Chia đôi kết quả")
    o.ghi := g.Add("Text", "xm w430 r3 c00536B", "Phím nhanh: Ctrl+`` (phím dưới Esc) = cộng 2 đoạn vừa đo.")
    g.Add("Text", "xm w430 h2 +0x10")
    g.Add("Text", "xm w160 h26 +0x200", "Hoặc đo cả bộ theo mẫu")
    o.mau := g.Add("DropDownList", "x180 yp w140", CT_ThuTu)
    o.mau.Text := CT_Ten
    o.mau.OnEvent("Change", (*) => CT_ChonMau(o.mau.Text))
    g.Add("Button", "x+8 yp-1 w114", "Sửa mẫu…").OnEvent("Click", CT_SuaMau)
    o.kq := g.Add("ListView", "xm w430 r6 -Multi NoSortHdr Grid", ["Dòng", "Đo theo thứ tự"])
    o.kq.ModifyCol(1, 100), o.kq.ModifyCol(2, 305)
    o.tao := g.Add("Button", "xm w290 h32", "Tính cả mẫu")
    o.tao.OnEvent("Click", CT_Tao)
    g.Add("Button", "x+8 w132 h32", "Chép dò lỗi").OnEvent("Click", CT_DoMChart)
    g.OnEvent("Close", (*) => CT_Dong_Bang())
    if (CT_ViTri = "") {
        vt := ""
        if (h := TimModaris())
            try WinGetPos(&x, &y, &w, , "ahk_id " h), vt := "x" Max(x, x + w - 500) " y" y + 190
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
    lv := CT_O.kq
    lv.Opt("-Redraw"), lv.Delete()
    for x in CT_Dong {
        cho := ""
        for q in x.phan
            if (q.loai = "cho")
                cho .= (cho = "" ? "" : ", ") q.stt ". " q.chu
        lv.Add(, x.ten, cho)
    }
    lv.Opt("+Redraw")
    CT_O.tao.Text := CT_Do.Length ? "Đo đủ " CT_Do.Length " đoạn rồi, tính cả mẫu" : "Mẫu này chưa dùng được"
    CT_O.tao.Enabled := CT_Do.Length > 0
    if (loi != "")
        CT_Bao(loi)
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

; ----- Phím tắt -----
Hotkey(PHIM_CT, CT_Mo)
; Ctrl+` chạy được cả khi hộp Σ đang đóng
HotIf((*) => WinActive(MODARIS_WIN))
Hotkey(PHIM_CT_CONG, (*) => CT_Cong(2))
HotIf()
