; ============================================================
;  ĐỌC SỐ TRÊN MÀN HÌNH DIAMINO (chưa cần bấm Lưu)
;  Diamino tự vẽ các ô số (không phải ô chữ Windows) và chạy quyền admin,
;  nên đọc bằng cách chụp vùng số trên màn hình rồi nhận dạng chữ (OCR của Windows).
;  Chỉ chụp màn hình, không bấm gì vào Diamino.
;  Lấy: Used (dài đã dùng), Effic. (hiệu suất), Width (khổ), ô đếm "chưa đặt / tổng" góc phải trên.
;  File này được #Include trong theo-doi-so-do.ahk.
; ============================================================
#Include OCR.ahk

MH := {hwnd: 0, kich: "", vung: 0, dem: 0, loi: 0}   ; vị trí các vùng số đã dò được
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

; Lần đầu (hoặc khi đổi cỡ cửa sổ): nhận dạng cả nửa trên cửa sổ để tìm chữ Used / Effic. / Width và ô đếm.
DoVung(h) {
    global MH
    WinGetPos(&x, &y, &w, &hh, "ahk_id " h)
    r := OCR.FromRect(x, y, w, Round(hh * 0.5), {scale: 1.5, grayscale: 1})
    nhan := Map()
    for wd in r.Words {
        t := RegExReplace(wd.Text, "[^A-Za-z]")
        if (t = "Used" || t = "Effic" || t = "Width" || t = "Length") && !nhan.Has(t)
            nhan[t] := wd
    }
    ; ô đếm "x / y" ở cột phải, trên cùng
    dem := 0
    for ln in r.Lines {
        if RegExMatch(ln.Text, "^\s*\d+\s*/\s*\d+\s*$") {
            b := OCR.WordsBoundingRect(ln.Words*)
            if (b.x > x + w * 0.8 && b.y < y + hh * 0.15)
                dem := {x: b.x - 30, y: b.y - 6, w: b.w + 60, h: b.h + 12}
        }
    }
    if !(nhan.Has("Used") && nhan.Has("Effic")) {
        NhatKyMH("Không tìm thấy chữ Used/Effic. Chữ đọc được: " SubStr(r.Text, 1, 400))
        MH.vung := 0
        return false
    }
    ; vùng số: từ chữ Length/Width bên trái tới hết ô Effic. (+ ~260px), cao 2 dòng
    trai := nhan.Has("Width") ? nhan["Width"].x - 10 : nhan["Used"].x - 400
    tren := Min(nhan["Used"].y, nhan["Effic"].y) - 8
    if nhan.Has("Length")
        tren := Min(tren, nhan["Length"].y - 8)
    duoi := Max(nhan["Used"].y + nhan["Used"].h, nhan["Effic"].y + nhan["Effic"].h) + 8
    if nhan.Has("Width")
        duoi := Max(duoi, nhan["Width"].y + nhan["Width"].h + 8)
    phai := Max(nhan["Used"].x, nhan["Effic"].x) + 260
    MH.vung := {x: Max(x, trai), y: tren, w: Min(x + w, phai) - Max(x, trai), h: duoi - tren}
    MH.dem := dem
    MH.hwnd := h, MH.kich := x "," y "," w "," hh
    NhatKyMH("Dò được vùng số " MH.vung.x "," MH.vung.y " " MH.vung.w "x" MH.vung.h (dem ? " · có ô đếm" : " · không thấy ô đếm"))
    return true
}

; số đứng ngay bên phải một nhãn, cùng dòng
SoSauNhan(r, nhan) {
    for wd in r.Words {
        if (RegExReplace(wd.Text, "[^A-Za-z]") != nhan)
            continue
        tot := "", kc := 99999
        for w2 in r.Words {
            if (w2.x <= wd.x + wd.w - 2) || Abs((w2.y + w2.h / 2) - (wd.y + wd.h / 2)) > wd.h * 0.8
                continue
            v := SoMH(w2.Text)
            if (v != "" && w2.x - wd.x < kc)
                kc := w2.x - wd.x, tot := v
        }
        return tot
    }
    return ""
}

; Bảng số liệu đang nằm đè lên vùng cần chụp thì bỏ lượt này (tránh đọc nhầm chữ của bảng)
DeLenBang(v) {
    global gBang
    if !IsObject(gBang)
        return false
    try {
        gBang.GetPos(&bx, &by, &bw, &bh)
        return !(bx > v.x + v.w || bx + bw < v.x || by > v.y + v.h || by + bh < v.y)
    }
    return false
}

DocManHinh() {
    global MH, SongMH
    static dang := false
    if dang || !DocMHBat()
        return
    if !(h := CuaSoGiac()) {
        SongMH := 0
        return
    }
    dang := true
    try {
        WinGetPos(&x, &y, &w, &hh, "ahk_id " h)
        if (MH.hwnd != h || MH.kich != x "," y "," w "," hh || !MH.vung)
            if !DoVung(h) {
                dang := false
                return
            }
        if DeLenBang(MH.vung) {
            dang := false
            return
        }
        v := MH.vung
        r := OCR.FromRect(v.x, v.y, v.w, v.h, {scale: 2, grayscale: 1})
        dai := SoSauNhan(r, "Used"), hs := SoSauNhan(r, "Effic"), kho := SoSauNhan(r, "Width")
        if (dai = "" || hs = "") {
            MH.loi++
            NhatKyMH("Đọc lỗi (" MH.loi "): " r.Text)
            if (MH.loi >= 3)
                MH.vung := 0, MH.loi := 0   ; dò lại vị trí
            dang := false
            return
        }
        MH.loi := 0
        chua := "", tong := ""
        if (MH.dem && !DeLenBang(MH.dem)) {
            d := OCR.FromRect(MH.dem.x, MH.dem.y, MH.dem.w, MH.dem.h, {scale: 2, grayscale: 1})
            if RegExMatch(d.Text, "(\d+)\s*/\s*(\d+)", &m)
                chua := Integer(m[1]), tong := Integer(m[2])
        }
        RegExMatch(WinGetTitle("ahk_id " h), "i) _ (.+?)\.plx", &mt)
        moi := {ten: Trim(mt[1]), dai: dai, hs: hs, kho: kho, chua: chua, tong: tong}
        if !SongMH || moi.ten != SongMH.ten || moi.dai != SongMH.dai || moi.hs != SongMH.hs
            || moi.kho != SongMH.kho || moi.chua != SongMH.chua {
            SongMH := moi
            NhatKyMH("Số mới: " moi.ten " dài " dai " hs " hs " khổ " kho " đếm " chua "/" tong)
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
    goc := (KqCuoi && KqCuoi.ten = s.ten) ? KqCuoi : 0
    if !goc {
        for ten, kq in GanNhat
            if (ten = s.ten)
                goc := kq
    }
    kq := {ten: s.ten, kho: s.kho != "" ? s.kho : (goc ? goc.kho : 0), dai: s.dai, hs: s.hs
        , sp: goc ? goc.sp : 0, size: goc ? goc.size : "", duong: goc ? goc.duong : "", khoTen: goc ? goc.khoTen : 0
        , soCT: goc ? goc.soCT : 0, chuaDat: goc ? goc.chuaDat : [], thieu: goc ? goc.thieu : "", song: true
        , chuaSo: s.chua, tongSo: s.tong}
    ; số SP, khổ theo tên (vd ...=3K142) khi chưa có file
    if !goc && RegExMatch(s.ten, "i)(\d+)\s*K\s*(\d{2,3}(?:[.,]\d+)?)\s*$", &m)
        kq.sp := Integer(m[1]), kq.khoTen := So(StrReplace(m[2], ",", ".")) / 100
    ; ô đếm trên màn hình là số mới nhất về chi tiết chưa đặt
    if (s.tong != "") {
        kq.soCT := s.tong
        if (s.chua != (goc ? goc.chuaDat.Length : -1))
            kq.chuaDat := []   ; tên chi tiết trong file đã cũ
    }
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
