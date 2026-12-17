; ============================================================
;  ĐỌC SỐ TRÊN MÀN HÌNH DIAMINO (chưa cần bấm Lưu)
;  Diamino tự vẽ các ô số (không phải ô chữ Windows) và chạy quyền admin,
;  nên đọc bằng cách chụp vùng số trên màn hình rồi nhận dạng chữ (OCR của Windows).
;  Chỉ chụp màn hình, không bấm gì vào Diamino.
;  Lấy: Used (dài đã dùng), Effic. (hiệu suất), Width (khổ), ô đếm "chưa đặt / tổng" góc phải trên.
;  File này được #Include trong theo-doi-so-do.ahk.
; ============================================================
#Include OCR.ahk

MH := {hwnd: 0, kich: "", vung: 0, dem: 0, loi: 0, bangCT: {x: 0, w: 0, dong: []}}   ; vị trí các vùng số đã dò được
SongMH := 0                                         ; số đọc được gần nhất {ten, dai, hs, kho, chua, tong}

DocMHBat() => IniRead(INI, "man_hinh", "bat", "1") = "1"
NhatKyMH(s) {
    if IniRead(INI, "man_hinh", "nhat_ky", "0") = "1"
        FileAppend(FormatTime(, "HH:mm:ss ") s "`r`n", A_ScriptDir "\doc-man-hinh.log", "UTF-8")
}
SoMH(t) {
    t := StrReplace(StrReplace(Trim(t), ",", "."), " ", "")
    t := StrReplace(StrReplace(t, "O", "0"), "o", "0")
    return RegExMatch(t, "^\d+(\.\d+)?$") ? Number(t) : ""
}

; cửa sổ giác đang hiện (không thu nhỏ), ưu tiên cửa sổ đang dùng
CuaSoGiac() {
    dau := 0
    for h in WinGetList("MarkerMaking@") {
        try t := WinGetTitle("ahk_id " h)
        catch
            continue
        if !RegExMatch(t, "i) _ .+\.plx") || WinGetMinMax("ahk_id " h) = -1
            continue
        if WinActive("ahk_id " h)
            return h
        if !dau
            dau := h
    }
    return dau
}

; Diamino V6: dải ô số nằm giữa cửa sổ (giữa bảng chi tiết và sơ đồ):
;   [Length][100,000] m   Posit. [0,000] m   Used [2,852] m
;   [Width ][1,410  ] m   Page   [5,608] m   [Effic.][75,89] %
; Nhãn chữ sáng trên nền tối, ô số chữ đen trên nền xám sáng.
; Lần đầu (hoặc khi đổi cỡ cửa sổ): nhận dạng cả cửa sổ tìm nhãn, rồi dò mép từng ô số bằng màu điểm ảnh.
; Các lần sau chỉ chụp đúng từng ô số nhỏ (nhanh, đọc chính xác hơn).

ChuNhan(t) => StrLower(RegExReplace(t, "[^A-Za-z]"))
LoaiNhan(t) {
    if (t = "used")
        return "Used"
    if RegExMatch(t, "^effic?$")
        return "Effic"
    if (t = "width")
        return "Width"
    if (t = "length")
        return "Length"
    return ""
}
; tìm nhãn trong kết quả OCR, kể cả khi bị tách đôi ("Effi c.", "wi dth")
TimNhanOCR(r, nhan) {
    for dongOCR in r.Lines {
        ws := dongOCR.Words
        for i, wd in ws {
            t := ChuNhan(wd.Text)
            if ((k := LoaiNhan(t)) != "") && !nhan.Has(k)
                nhan[k] := {x: wd.x, y: wd.y, w: wd.w, h: wd.h}
            else if (i < ws.Length) {
                w2 := ws[i + 1]
                if ((k := LoaiNhan(t ChuNhan(w2.Text))) != "") && !nhan.Has(k) && (w2.x - (wd.x + wd.w) < 15)
                    nhan[k] := {x: wd.x, y: Min(wd.y, w2.y), w: w2.x + w2.w - wd.x, h: Max(wd.h, w2.h)}
            }
        }
    }
}
DoSang(x, y) {
    c := PixelGetColor(x, y)
    return ((c >> 16) & 255) * 0.3 + ((c >> 8) & 255) * 0.59 + (c & 255) * 0.11
}
; từ mép phải nhãn dò sang phải tìm ô xám sáng chứa số
DoO(nh) {
    CoordMode("Pixel", "Screen")
    cy := Round(nh.y + nh.h / 2)
    x0 := 0
    Loop 70 {
        x := nh.x + nh.w + A_Index
        if DoSang(x, cy) > 150 && DoSang(x + 1, cy) > 150 && DoSang(x + 2, cy) > 150 {
            x0 := x
            break
        }
    }
    if !x0
        return 0
    ; mép trên, dưới theo cột sát mép trái ô
    y0 := cy, y1 := cy
    while (y0 > cy - 25 && DoSang(x0 + 1, y0 - 1) > 150)
        y0--
    while (y1 < cy + 25 && DoSang(x0 + 1, y1 + 1) > 150)
        y1++
    ; mép phải: theo dòng trong ô, phía trên chữ số (chữ không chạm tới dòng này)
    x1 := x0
    while (x1 < x0 + 200 && DoSang(x1 + 1, y0 + 3) > 150)
        x1++
    if (x1 - x0 < 40 || x1 - x0 > 180 || y1 - y0 < 16 || y1 - y0 > 34)
        return 0
    return {x: x0, y: y0, w: x1 - x0 + 1, h: y1 - y0 + 1}
}

; Chụp một vùng màn hình vào bộ nhớ: trả về mảng độ sáng từng điểm (nhanh hơn PixelGetColor từng điểm)
ChupVung(x, y, w, h) {
    hdcS := DllCall("GetDC", "Ptr", 0, "Ptr")
    hdcM := DllCall("CreateCompatibleDC", "Ptr", hdcS, "Ptr")
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)
    hbm := DllCall("CreateDIBSection", "Ptr", hdcM, "Ptr", bi, "UInt", 0, "Ptr*", &pBits := 0, "Ptr", 0, "UInt", 0, "Ptr")
    cu := DllCall("SelectObject", "Ptr", hdcM, "Ptr", hbm, "Ptr")
    DllCall("BitBlt", "Ptr", hdcM, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", hdcS, "Int", x, "Int", y, "UInt", 0x00CC0020)
    sang := []
    sang.Capacity := w * h
    Loop w * h {
        c := NumGet(pBits, (A_Index - 1) * 4, "UInt")
        sang.Push(((c >> 16) & 255) * 0.3 + ((c >> 8) & 255) * 0.59 + (c & 255) * 0.11)
    }
    DllCall("SelectObject", "Ptr", hdcM, "Ptr", cu)
    DllCall("DeleteObject", "Ptr", hbm)
    DllCall("DeleteDC", "Ptr", hdcM)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdcS)
    return sang
}

; Mẫu chữ số của Diamino (phông điểm ảnh cố định, lấy từ màn hình máy công ty). 
MAU_SO := Map(
    "0", ".####./.#..##/#....#/#....#/#....#/#....#/#....#/.#..##/.####.",
    "1", "..#.../###.../..#.../..#.../..#.../..#.../..#.../..#.../######",
    "2", ".####./....#./....##/....#./...##./..##../.##.../##..../######",
    "3", "####./...##/...##/...#./###../...##/....#/...##/####.",
    "4", "....#../...##../...##../..#.#../.#..#../.#..#../#######/....#../....#..",
    "5", "#####/#..../#..../###../...#./...##/...##/...#./####.",
    "6", "..####/.#..../##..../#####./##..##/##...#/##...#/.#...#/..###.",
    "7", "######/....#./....#./...#../....../..#.../.#..../.#..../.#....",
    "8", ".####./.#..##/.#...#/.####./.####./##..##/#....#/##...#/.####.",
    "9", ".####./.#..##/#....#/#....#/##..##/.###.#/.....#/....#./.###..")
KhacNhau(a, b) {
    if (StrLen(a) != StrLen(b))
        return 999
    n := 0
    Loop Parse a
        if (A_LoopField != SubStr(b, A_Index, 1))
            n++
    return n
}
; nhận một chữ: khớp gần đúng mẫu (sai ≤ 2 điểm)
NhanChu(mau) {
    tot := "", it := 999
    for chu, m in MAU_SO {
        d := KhacNhau(mau, m)
        if (d < it)
            it := d, tot := chu
    }
    return it <= 2 ? tot : ""
}

; Đọc số trong một ô: tách từng chữ theo cột trống, so với mẫu. Trả "" nếu có chữ lạ (không đoán bừa).
DocO(b) {
    sang := ChupVung(b.x, b.y, b.w, b.h)
    w := b.w, h := b.h
    muc := (x, y) => sang[y * w + x + 1] < 110
    coMuc := []
    Loop w {
        x := A_Index - 1, co := false
        Loop h - 4 {
            if muc(x, A_Index + 1) {
                co := true
                break
            }
        }
        coMuc.Push(co)
    }
    kq := "", x := 0
    while (x < w) {
        if !coMuc[x + 1] {
            x++
            continue
        }
        x0 := x
        while (x < w && coMuc[x + 1])
            x++
        ; hàng trên, dưới của chữ
        tren := h, duoi := -1
        Loop h - 4 {
            y := A_Index + 1
            Loop x - x0
                if muc(x0 + A_Index - 1, y) {
                    tren := Min(tren, y), duoi := Max(duoi, y)
                    break
                }
        }
        cao := duoi - tren + 1, rong := x - x0
        if (cao <= 5 && rong <= 3) {          ; dấu phẩy thập phân
            kq .= "."
            continue
        }
        mau := ""
        Loop cao {
            y := tren + A_Index - 1
            Loop rong
                mau .= muc(x0 + A_Index - 1, y) ? "#" : "."
            mau .= "/"
        }
        mau := RTrim(mau, "/")
        chu := NhanChu(mau)
        if (chu = "") {
            NhatKyMH("Chữ lạ trong ô " b.x "," b.y " (" rong "x" cao "): " mau)
            return ""
        }
        kq .= chu
    }
    return RegExMatch(kq, "^\d+\.\d+$") ? Number(kq) : ""
}

; vị trí ô số lưu theo cỡ cửa sổ (tính từ góc cửa sổ) để lần sau khỏi dò lại
LuuViTriO(o, x, y, w, hh) {
    s := ""
    for k, b in o
        s .= k ":" (b.x - x) "," (b.y - y) "," b.w "," b.h ";"
    IniWrite(s, INI, "man_hinh", "o_" w "x" hh)
}
NapViTriO(h, x, y, w, hh) {
    s := IniRead(INI, "man_hinh", "o_" w "x" hh, "")
    if (s = "")
        return 0
    o := Map()
    Loop Parse s, ";" {
        if !RegExMatch(A_LoopField, "^(\w+):(-?\d+),(-?\d+),(\d+),(\d+)$", &m)
            continue
        o[m[1]] := {x: x + m[2], y: y + m[3], w: Integer(m[4]), h: Integer(m[5])}
    }
    if !(o.Has("Used") && o.Has("Effic")) || OConNguyen(o["Used"], h) != "" || OConNguyen(o["Effic"], h) != ""
        return 0
    return o
}

DoVung(h) {
    global MH
    WinGetPos(&x, &y, &w, &hh, "ahk_id " h)
    if (o := NapViTriO(h, x, y, w, hh)) {
        MH.vung := o, MH.hwnd := h, MH.kich := x "," y "," w "," hh
        NhatKyMH("Dùng vị trí ô số đã lưu")
        MH.bangCT := {x: 0, w: 0, dong: []}
        return true
    }
    nhan := Map()
    for tuyChon in [{scale: 1.5, grayscale: 1}, {scale: 2, grayscale: 1}, {scale: 2, grayscale: 1, invertcolors: 1}] {
        r := OCR.FromRect(x, y, w, hh, tuyChon)
        TimNhanOCR(r, nhan)
        if nhan.Has("Used") && nhan.Has("Effic")
            break
    }
    if !(nhan.Has("Used") && nhan.Has("Effic")) {
        NhatKyMH("Không tìm thấy chữ Used/Effic. Chữ đọc được: " SubStr(r.Text, 1, 400))
        MH.vung := 0
        return false
    }
    o := Map()
    for k, nh in nhan
        if (b := DoO(nh))
            o[k] := b
    if !(o.Has("Used") && o.Has("Effic")) {
        NhatKyMH("Thấy nhãn nhưng không dò được ô số Used/Effic")
        MH.vung := 0
        return false
    }
    MH.vung := o
    MH.hwnd := h, MH.kich := x "," y "," w "," hh
    LuuViTriO(o, x, y, w, hh)
    MH.bangCT := {x: 0, w: 0, dong: []}
    s := ""
    for k, b in o
        s .= " " k "=" b.x "," b.y " " b.w "x" b.h
    NhatKyMH("Dò được ô số:" s)
    return true
}

; ô số còn đúng chỗ và không bị cửa sổ khác (kể cả bảng của tool) che
OConNguyen(b, h) {
    CoordMode("Pixel", "Screen")
    if DoSang(b.x + 1, b.y + Round(b.h / 2)) < 150 || DoSang(b.x + b.w - 2, b.y + 1) < 150
        return "màu ô đã khác"
    ; cửa sổ nằm trên 2 góc ô phải thuộc chính chương trình Diamino
    pid := WinGetPID("ahk_id " h)
    for diem in [[b.x + 1, b.y + 1], [b.x + b.w - 2, b.y + b.h - 2]] {
        w := DllCall("WindowFromPoint", "Int64", (diem[2] << 32) | (diem[1] & 0xFFFFFFFF), "Ptr")
        DllCall("GetWindowThreadProcessId", "Ptr", w, "UInt*", &pw := 0)
        if (pw != pid)
            return "bị cửa sổ khác che"
    }
    return ""
}

DocManHinh() {
    global MH, SongMH
    static dang := false, choDen := 0, hong := 0
    if dang || !DocMHBat()
        return
    if !(h := CuaSoGiac()) {
        SongMH := 0
        return
    }
    dang := true
    try {
        WinGetPos(&x, &y, &w, &hh, "ahk_id " h)
        if (MH.hwnd != h || MH.kich != x "," y "," w "," hh || !MH.vung) {
            ; dò lại tối đa mỗi 10 giây (dò cả cửa sổ chậm hơn)
            if (A_TickCount < choDen) || !WinActive("ahk_id " h) {
                dang := false
                return
            }
            ; dò không được thì giãn dần: 10 s, 20 s, 40 s… tối đa 3 phút (dò làm tool đứng vài giây)
            if !DoVung(h) {
                hong := Min(hong + 1, 5)
                choDen := A_TickCount + Min(10000 * 2 ** (hong - 1), 180000)
                dang := false
                return
            }
            hong := 0
        }
        o := MH.vung
        if (lyDo := OConNguyen(o["Used"], h) OConNguyen(o["Effic"], h)) != "" {
            NhatKyMH("Bỏ lượt: " lyDo)
            ; bị che hoặc Diamino đổi bố cục: thử lại lượt sau, quá 3 lần thì dò lại
            if (++MH.loi >= 3) && WinActive("ahk_id " h)
                MH.vung := 0, MH.loi := 0
            dang := false
            return
        }
        dai := DocO(o["Used"]), hs := DocO(o["Effic"])
        kho := (o.Has("Width") && OConNguyen(o["Width"], h) = "") ? DocO(o["Width"]) : ""
        if (dai = "" || hs = "" || hs <= 0 || hs > 100 || dai <= 0 || dai > 200) {
            MH.loi++
            NhatKyMH("Đọc lỗi (" MH.loi "): dài=" dai " hs=" hs)
            if (MH.loi >= 6) {   ; đọc sai nhiều lần liền: vị trí đã cũ, dò lại
                WinGetPos(, , &w, &hh, "ahk_id " h)
                try IniDelete(INI, "man_hinh", "o_" w "x" hh)
                MH.vung := 0, MH.loi := 0
            }
            dang := false
            return
        }
        MH.loi := 0
        RegExMatch(WinGetTitle("ahk_id " h), "i) _ (.+?)\.plx", &mt)
        chua := DocChuaDatMH(h, o)
        moi := {ten: Trim(mt[1]), dai: dai, hs: hs, kho: kho, chua: chua, tong: ""}
        if !SongMH || moi.ten != SongMH.ten || moi.dai != SongMH.dai || moi.hs != SongMH.hs || moi.kho != SongMH.kho || moi.chua != SongMH.chua {
            SongMH := moi
            NhatKyMH("Số mới: " moi.ten " dài " dai " hs " hs " khổ " kho " chưa đặt " chua)
            CapNhatTuManHinh(moi)
        }
    } catch as e {
        NhatKyMH("Lỗi: " e.Message)
    }
    dang := false
}

; ghép số đọc trên màn hình vào số trong file của chính sơ đồ đó rồi vẽ lại bảng
CapNhatTuManHinh(s) {
    global KqCuoi
    ; số trong file đã lưu của chính sơ đồ này
    goc := 0
    for ten, kq in GanNhat
        if (ten = s.ten)
            goc := kq
    if !goc && KqCuoi && KqCuoi.ten = s.ten && !LaSong(KqCuoi)
        goc := KqCuoi
    ; số trên màn hình trùng số đã lưu: không phải "chưa lưu"
    if goc && Abs(goc.dai - s.dai) < 0.0006 && Abs(goc.hs - s.hs) < 0.006 && (s.chua = "" || s.chua = goc.chuaDat.Length) {
        if LaSong(KqCuoi) && KqCuoi.ten = s.ten
            HienBang(goc, TruocCuoi)
        return
    }
    kq := {ten: s.ten, kho: s.kho != "" ? s.kho : (goc ? goc.kho : 0), dai: s.dai, hs: s.hs
        , sp: goc ? goc.sp : 0, size: goc ? goc.size : "", duong: goc ? goc.duong : "", khoTen: goc ? goc.khoTen : 0
        , soCT: goc ? goc.soCT : 0, chuaDat: goc ? goc.chuaDat : [], thieu: goc ? goc.thieu : "", song: true
        , chuaSo: s.chua, tongSo: (s.chua != "" && goc && goc.soCT) ? goc.soCT : ""}
    ; số SP, khổ theo tên (vd ...=3K142) khi chưa có file
    if !goc && RegExMatch(s.ten, "i)(\d+)\s*K\s*(\d{2,3}(?:[.,]\d+)?)[\s,.;]*$", &m)
        kq.sp := Integer(m[1]), kq.khoTen := So(StrReplace(m[2], ",", ".")) / 100
    ; phần kiểm soát lỗi lấy theo lần lưu gần nhất (bảng ghi rõ điều này)
    kq.xoay := (goc && goc.HasOwnProp("xoay")) ? goc.xoay : []
    HienBang(kq, goc)
    GhiTam(kq)
}

ChonDocMH(*) {
    IniWrite(DocMHBat() ? "0" : "1", INI, "man_hinh", "bat")
    A_TrayMenu.ToggleCheck("Đọc số trên màn hình (chưa lưu)")
}
ChonNhatKyMH(*) {
    IniWrite(IniRead(INI, "man_hinh", "nhat_ky", "0") = "1" ? "0" : "1", INI, "man_hinh", "nhat_ky")
    A_TrayMenu.ToggleCheck("Ghi nhật ký đọc màn hình (để gửi Claude)")
}

; ---------- đọc số chi tiết chưa đặt khi đang giác (chưa lưu) ----------
; Bảng chi tiết của Diamino (dải đen phía trên dải ô số): dưới mỗi hình chi tiết có số còn phải đặt
; (vd "1 0 0 0" = chi tiết đầu còn 1 cái chưa đặt). Chữ sáng trên nền đen, cùng phông số với ô số.
; Đọc một dải chữ: trả mảng "từ" (chữ số liền nhau; chữ lạ = "?"), mỗi từ {s, x}
DocDongChu(sang, w, x0, x1, y0, y1, sangChu := true) {
    muc := sangChu ? ((x, y) => sang[y * w + x + 1] > 110) : ((x, y) => sang[y * w + x + 1] < 110)
    tu := [], cur := "", curX := 0, cuoi := -99, x := x0
    while (x <= x1) {
        co := false
        y := y0
        while (y <= y1) {
            if muc(x, y) {
                co := true
                break
            }
            y++
        }
        if !co {
            x++
            continue
        }
        a := x
        while (x <= x1) {
            co := false
            y := y0
            while (y <= y1) {
                if muc(x, y) {
                    co := true
                    break
                }
                y++
            }
            if !co
                break
            x++
        }
        tren := 99999, duoi := -1
        y := y0
        while (y <= y1) {
            xx := a
            while (xx < x) {
                if muc(xx, y) {
                    tren := Min(tren, y), duoi := Max(duoi, y)
                    break
                }
                xx++
            }
            y++
        }
        mau := ""
        y := tren
        while (y <= duoi) {
            xx := a
            while (xx < x)
                mau .= muc(xx, y) ? "#" : ".", xx++
            mau .= "/"
            y++
        }
        chu := NhanChu(RTrim(mau, "/"))
        if (chu = "")
            chu := "?"
        if (a - cuoi > 4 && cur != "")
            tu.Push({s: cur, x: curX}), cur := ""
        if (cur = "")
            curX := a
        cur .= chu, cuoi := x
    }
    if (cur != "")
        tu.Push({s: cur, x: curX})
    return tu
}
; bảng của tool hay nằm đè lên bảng chi tiết: chỉ đọc phần không bị che (bên trái hoặc bên phải bảng)
NeBangTool(&vx, &vw, vy, vh) {
    try {
        if IsObject(gBang) && WinExist("ahk_id " gBang.Hwnd) && DllCall("IsWindowVisible", "Ptr", gBang.Hwnd) {
            WinGetPos(&bx, &by, &bw, &bh, "ahk_id " gBang.Hwnd)
            if (by < vy + vh && by + bh > vy && bx < vx + vw && bx + bw > vx) {
                trai := bx - 4 - vx, phai := vx + vw - (bx + bw + 4)
                if (trai >= phai)
                    vw := trai
                else
                    vx := bx + bw + 4, vw := phai
            }
        }
    }
}
; tìm các dòng số của bảng chi tiết: dải cao 7–11 điểm, trên dưới là hàng tối, có số đọc được
TimDongBangCT(h, o) {
    WinGetPos(&x, &y, &w, &hh, "ahk_id " h)
    vx := x + 8, vy := y + 55, vw := w - 150, vh := o["Used"].y - 8 - vy
    NeBangTool(&vx, &vw, vy, vh)
    if (vw < 200 || vh < 30)
        return []
    sang := ChupVung(vx, vy, vw, vh)
    ; bỏ các cột sáng suốt (khung, đường kẻ dọc)
    cot := []
    Loop vw {
        cx := A_Index - 1, n := 0
        Loop vh
            n += sang[(A_Index - 1) * vw + cx + 1] > 110
        cot.Push(n > vh * 0.5)
    }
    hang := []
    Loop vh {
        cy := A_Index - 1, n := 0
        Loop vw
            if !cot[A_Index] && sang[cy * vw + A_Index] > 110
                n++
        hang.Push(n)
    }
    dong := [], cy := 0
    while (cy < vh) {
        if !hang[cy + 1] {
            cy++
            continue
        }
        a := cy
        while (cy < vh && hang[cy + 1])
            cy++
        cao := cy - a
        if (cao >= 7 && cao <= 11 && a >= 2 && cy <= vh - 2) {
            tu := DocDongChu(sang, vw, 0, vw - 1, a, cy - 1)
            so := 0, la := 0
            for t in tu
                RegExMatch(t.s, "^\d+$") ? so++ : la++
            if (so >= 1 && la <= 3)
                dong.Push({y: vy + a - 1, h: cao + 2})
        }
    }
    MH.bangCT := {x: vx, w: vw, dong: dong}
    NhatKyMH("Bảng chi tiết: " dong.Length " dòng số")
    return dong
}
; tổng số chi tiết còn chưa đặt theo bảng chi tiết; "" nếu không đọc được
DocChuaDatMH(h, o) {
    static choTim := 0
    if !MH.bangCT.dong.Length {
        if (A_TickCount < choTim)
            return ""
        choTim := A_TickCount + 10000      ; không thấy thì 10 giây sau mới dò lại
        if !TimDongBangCT(h, o).Length
            return ""
    }
    b := MH.bangCT, tong := 0, coSo := false
    for d in b.dong {
        bx := b.x, bw := b.w
        NeBangTool(&bx, &bw, d.y, d.h)
        if (bw < 100)
            continue
        sang := ChupVung(bx, d.y, bw, d.h)
        for t in DocDongChu(sang, bw, 0, bw - 1, 0, d.h - 1)
            if RegExMatch(t.s, "^\d+$")
                tong += Integer(t.s), coSo := true
    }
    if !coSo
        MH.bangCT.dong := []               ; bảng chi tiết đã đổi chỗ: lượt sau dò lại
    return coSo ? tong : ""
}
; ô đếm góc phải trên (dạng "1 / 68")
DocODem(h) {
    WinGetPos(&x, &y, &w, &hh, "ahk_id " h)
    vx := x + w - 170, vy := y + 32, vw := 160, vh := 28
    sang := ChupVung(vx, vy, vw, vh)
    s := ""
    for t in DocDongChu(sang, vw, 0, vw - 1, 2, vh - 3)
        s .= t.s " "
    return Trim(s)
}
