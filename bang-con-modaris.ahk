; ============================================================
;  CHỌN TÙY CHỌN TRONG BẢNG CON CỦA MODARIS (ví dụ Add Corner → kiểu góc Step / Bevel / Fillet…)
;  Cách Modaris mở bảng con: ở thanh dưới, BẤM GIỮ chuột vào góc nhỏ ⌐ bên phải ô tùy chọn,
;  bảng hiện ra, kéo tới tùy chọn rồi THẢ chuột.
;  Thanh làm thay: chạy lệnh cha → đọc chữ thanh dưới (OCR của Windows) tìm đúng ô →
;  bấm giữ góc ⌐ → đọc chữ trong bảng tìm đúng tùy chọn → thả chuột lên đó.
;  Thứ tự trong bảng thay đổi theo lựa chọn đang dùng nên phải đọc chữ, không dùng vị trí cố định.
;  File này được #Include trong thanh-cong-cu-modaris.ahk. OCR.ahk của Descolada (MIT).
; ============================================================
#Include OCR.ahk

BC_ChuanTu(t) => StrLower(RegExReplace(t, "[^A-Za-z0-9]"))

; tách tên thành các từ đã chuẩn hóa
BC_Tu(ten) {
    ds := []
    for w in StrSplit(ten, " ")
        if ((x := BC_ChuanTu(w)) != "")
            ds.Push(x)
    return ds
}

; tìm dãy từ `ten` trong kết quả OCR; caDong = true: dòng phải đúng bằng tên (dùng trong bảng con)
BC_TimChu(r, ten, caDong := false) {
    can := BC_Tu(ten)
    if !can.Length
        return 0
    for dong in r.Lines {
        ws := []
        for wd in dong.Words
            if (BC_ChuanTu(wd.Text) != "")
                ws.Push(wd)
        if (caDong && ws.Length != can.Length)
            continue
        Loop ws.Length - can.Length + 1 {
            i := A_Index, ok := true
            for j, t in can
                if (BC_ChuanTu(ws[i + j - 1].Text) != t) {
                    ok := false
                    break
                }
            if ok {
                a := ws[i], b := ws[i + can.Length - 1]
                return {x: a.x, y: Min(a.y, b.y), w: b.x + b.w - a.x, h: Max(a.h, b.h)}
            }
        }
    }
    return 0
}

BC_DocVung(x, y, w, h) {
    for tc in [{scale: 2, grayscale: 1}, {scale: 3, grayscale: 1}] {
        try return OCR.FromRect(x, y, w, h, tc)
    }
    return 0
}

ChonBangCon(c, h) {
    CoordMode("Mouse", "Screen")
    p := StrSplit(c.menu, " › ")
    ; 1) chạy lệnh cha (ví dụ F4 › Add Corner) để thanh dưới hiện ô tùy chọn của nó
    if (p.Length >= 2) {
        for x in DuLieu
            if (x.nhom = p[1] && x.en = p[2]) {
                GuiPhim(x, h)
                break
            }
    }
    if !WinActive("ahk_id " h) {
        WinActivate("ahk_id " h)
        WinWaitActive("ahk_id " h, , 2)
    }
    Sleep(350)
    ; 2) vùng thanh dưới của Modaris
    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " h)
    vy := wy + wh - 95, vh := 95
    r := BC_DocVung(wx, vy, ww, vh)
    if !r {
        BaoTip("Không đọc được chữ trên màn hình (OCR của Windows).")
        return
    }
    ; 3) tìm ô đang hiện một tùy chọn cùng nhóm (tên dài trước để "Previous Bevel" không bị nhận là "Bevel")
    anhEm := []
    for x in DuLieu
        if (x.nhom = "Bảng con" && x.menu = c.menu)
            anhEm.Push(x.en)
    o := 0
    for ten in SapDai(anhEm)
        if (o := BC_TimChu(r, ten))
            break
    if !o {
        Ghi("bảng con: không thấy ô tùy chọn. Chữ thanh dưới: " SubStr(r.Text, 1, 300))
        BaoTip("Không tìm thấy ô tùy chọn của «" c.menu "» ở thanh dưới Modaris.`nChọn lệnh rồi bấm giữ góc ⌐ của ô để chọn «" c.en "».")
        return
    }
    BC_MoVaChon(h, o, c, wx, ww)
}

; bấm giữ góc ⌐ của ô o (toạ độ chữ trên màn hình) rồi thả lên tùy chọn c.en
BC_MoVaChon(h, o, c, wx, ww) {
    CoordMode("Mouse", "Screen")
    if !WinActive("ahk_id " h) {
        WinActivate("ahk_id " h)
        WinWaitActive("ahk_id " h, , 2)
    }
    g := BC_GocO(h, o, wx, ww), gx := g.x, gy := g.y
    Ghi("bảng con: ô chữ " o.x "," o.y " → góc " gx "," gy " (" g.nguon ")")
    MouseGetPos(&mx, &my)
    BlockInput("MouseMove")          ; khóa chuột tay lúc bấm giữ/thả để không trượt sang tùy chọn khác
    SetTimer(MoKhoaChuot, -4000)   ; chốt an toàn
    try {
        MouseMove(gx, gy, 0)
        Sleep(60)
        Click("Down")
        Sleep(450)
        r2 := BC_DocVung(Max(0, gx - 400), Max(0, gy - 900), 700, 900 + 20)
        t := r2 ? BC_TimChu(r2, c.en, true) : 0
        if t {
            MouseMove(t.x + t.w // 2, t.y + t.h // 2, 3)
            Sleep(80)
            Click("Up")
            TangDem(c.ma)
            Ghi("bảng con: chọn «" c.en "» tại " t.x "," t.y)
        } else {
            ; không thấy tùy chọn: thả chuột ra ngoài bảng để đóng, không đổi gì
            MouseMove(gx - 600, gy - 300, 0)
            Click("Up")
            Ghi("bảng con: không thấy «" c.en "» trong bảng. Chữ đọc được: " (r2 ? SubStr(r2.Text, 1, 300) : "-"))
            BaoTip("Đã mở bảng nhưng không thấy «" c.en "». Anh chọn tay giúp em.")
        }
        Sleep(60)
    } finally {
        MouseMove(mx, my, 0)
        SetTimer(MoKhoaChuot, 0)
        MoKhoaChuot()
    }
}

; ----- Nút "Bảng con": hiện mọi bảng con của lệnh đang dùng thành menu tiếng Việt -----
MoBangConHienTai(*) {
    h := TimModaris()
    if !h {
        BaoTip("Chưa thấy cửa sổ Modaris đang mở.")
        return
    }
    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " h)
    r := BC_DocVung(wx, wy + wh - 95, ww, 95)
    if !r {
        BaoTip("Không đọc được chữ trên màn hình (OCR của Windows).")
        return
    }
    ; tên lệnh đang dùng: chữ trong ô bên trái thanh dưới
    tenLenh := ""
    for dong in r.Lines
        for wd in dong.Words
            if (wd.x < wx + ww * 0.045)
                tenLenh .= BC_ChuanTu(wd.Text)
    ; gom các bảng con, tìm bảng nào đang có ô ở thanh dưới
    nhom := Map(), thuTu := []
    for x in DuLieu
        if (x.nhom = "Bảng con" && !TatLenh.Has(x.ma)) {
            if !nhom.Has(x.menu)
                nhom[x.menu] := [], thuTu.Push(x.menu)
            nhom[x.menu].Push(x)
        }
    hop := [], hopLenh := []
    for tenBang in thuTu {
        ds := []
        for x in nhom[tenBang]
            ds.Push(x.en)
        for ten in SapDai(ds)
            if (o := BC_TimChu(r, ten)) {
                p := StrSplit(tenBang, " › ")
                muc := {menu: tenBang, o: o, dang: ten, ds: nhom[tenBang]}
                hop.Push(muc)
                if (tenLenh != "" && p.Length >= 2 && InStr(BC_ChuanTu(p[2]), tenLenh) = 1)
                    hopLenh.Push(muc)
                break
            }
    }
    if hopLenh.Length
        hop := hopLenh
    if !hop.Length {
        Ghi("nút bảng con: không khớp. Lệnh=" tenLenh "  chữ: " SubStr(r.Text, 1, 300))
        BaoTip("Lệnh đang dùng không có bảng con nào ở thanh dưới (hoặc em chưa đọc được).")
        return
    }
    Ghi("nút bảng con: lệnh=" tenLenh "  khớp " hop.Length " bảng. Chữ thanh dưới: " SubStr(r.Text, 1, 600))
    ; một ô có thể khớp nhiều bảng trùng tên tùy chọn: giữ mỗi ô một bảng
    daCo := Map(), m := Menu()
    for muc in hop {
        k := Round(muc.o.x / 40) "," Round(muc.o.y / 10)
        if daCo.Has(k)
            continue
        daCo[k] := 1
        con := Menu()
        for x in muc.ds {
            nhan := StrReplace(SONG_NGU ? x.vi "   (" x.en ")" : x.vi, "&", "&&")
            con.Add(nhan, ((hh, oo, cc, a, b, *) => BC_MoVaChon(hh, oo, cc, a, b)).Bind(h, muc.o, x, wx, ww))
            if (x.en = muc.dang)
                con.Check(nhan)
        }
        p := StrSplit(muc.menu, " › ")
        m.Add(StrReplace(p[p.Length] "  —  đang: " muc.dang, "&", "&&"), con)
    }
    ; chỉ có 1 bảng thì hiện thẳng danh sách
    if (daCo.Count = 1)
        con.Show()
    else
        m.Show()
}

SapDai(ds) {
    s := ""
    for t in ds
        s .= Format("{:04}", 999 - StrLen(t)) "`t" t "`n"
    kq := []
    if (s != "")
        for x in StrSplit(Sort(RTrim(s, "`n")), "`n")
            kq.Push(StrSplit(x, "`t")[2])
    return kq
}

; góc ⌐ nằm ở mép phải của ô chứa chữ. Mỗi ô ở thanh dưới là một khung con riêng
; tên "ButtonCommand[...]" (vd. men_coin), bề rộng các ô KHÔNG đều nhau, nên lấy đúng khung
; chứa chữ rồi bấm sát mép phải của nó. Không đọc được khung thì ước theo tỉ lệ cửa sổ.
BC_GocO(h, o, wx, ww) {
    cx := o.x + o.w / 2, cy := o.y + o.h / 2
    DetectHiddenWindows(true)
    tot := 0
    for ch in WinGetControlsHwnd("ahk_id " h) {
        t := ""
        try t := ControlGetText(ch)
        if !InStr(t, "ButtonCommand")
            continue
        try WinGetPos(&bx, &by, &bw, &bh, "ahk_id " ch)
        catch
            continue
        if (bh > 30 || bw > 400 || cx < bx || cx > bx + bw || cy < by - 2 || cy > by + bh + 2)
            continue
        if (!tot || bw < tot.w)
            tot := {x: bx, y: by, w: bw, h: bh, t: t}
    }
    if tot
        return {x: tot.x + tot.w - 7, y: tot.y + tot.h // 2, nguon: "ô " tot.t " " tot.x "," tot.y "," tot.w "," tot.h}
    trai := wx + Round(ww * 0.046), cot := ww * 0.853 / 5
    k := Max(0, Min(4, Floor((cx - trai) / cot)))
    return {x: Round(trai + (k + 1) * cot) - 12, y: o.y + o.h // 2, nguon: "ước"}
}

; ============================================================
;  CHẠY LỆNH TRONG MENU TRÊN CÙNG CỦA MODARIS (vd. Parameters › Length Unit › cm)
;  Bấm chữ menu ở thanh trên (đọc OCR) → bấm mục con trong bảng xổ ra → nếu mở ra hộp chọn
;  (vd. hộp "Length Unit") thì bấm đúng lựa chọn rồi bấm Close.
; ============================================================
MENU_TEN_HIEN := Map(
    "inches and 16ths (phân số)", "inches fract.",
    "inch 1/16", "inches and 16ths",
    "inch 1/32", "inches and 32ths",
    "inch 1/10", "inches and 10ths")

ChayMenu(c, h) {
    CoordMode("Mouse", "Screen")
    MouseGetPos(&mx, &my)
    WinActivate("ahk_id " h)
    WinWaitActive("ahk_id " h, , 2)
    Sleep(200)
    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " h)
    buoc := StrSplit(c.menu, " › ")
    ten := MENU_TEN_HIEN.Has(c.en) ? MENU_TEN_HIEN[c.en] : c.en
    buoc.Push(ten)
    ; bước 1: chữ menu ở thanh trên cùng (2 hàng menu)
    r := BC_DocVung(wx, wy, ww, 100)
    o := r ? BC_TimChu(r, buoc[1], true) : 0
    if !o
        o := r ? BC_TimChu(r, buoc[1]) : 0
    if !o {
        Ghi("menu: không thấy «" buoc[1] "» ở thanh trên. Chữ: " (r ? SubStr(r.Text, 1, 300) : "-"))
        BaoTip("Không thấy menu «" buoc[1] "» ở thanh trên Modaris.")
        return false
    }
    truoc := DanhSachCuaSo(h)
    Click(o.x + o.w // 2, o.y + o.h // 2)
    Sleep(400)
    vx := o.x + o.w // 2, vy := o.y + o.h
    ; các bước sau: mục con trong bảng xổ / hộp chọn mới mở
    Loop buoc.Length - 1 {
        ten := buoc[A_Index + 1], cuoi := A_Index = buoc.Length - 1
        moi := CuaSoMoi(h, truoc)
        if moi {
            WinGetPos(&cx, &cy, &cw, &ch, "ahk_id " moi)
            r := BC_DocVung(cx, cy, cw, ch)
        } else
            r := BC_DocVung(Max(wx, vx - 400), vy, 800, Min(800, wy + wh - vy))
        o := r ? BC_TimChu(r, ten, true) : 0
        if !o {
            Ghi("menu: không thấy «" ten "». Chữ: " (r ? SubStr(r.Text, 1, 400) : "-"))
            Send("{Esc}")
            MouseMove(mx, my, 0)
            BaoTip("Đã mở menu nhưng không thấy «" ten "». Anh chọn tay giúp em.")
            return false
        }
        if !moi
            truoc := DanhSachCuaSo(h)
        Click(o.x + o.w // 2, o.y + o.h // 2)
        Sleep(400)
        vx := o.x + o.w // 2, vy := o.y
        ; lựa chọn cuối nằm trong hộp có nút Close: bấm Close cho gọn
        if (cuoi && moi && WinExist("ahk_id " moi)) {
            WinGetPos(&cx, &cy, &cw, &ch, "ahk_id " moi)
            r2 := BC_DocVung(cx, cy, cw, ch)
            if (r2 && (k := BC_TimChu(r2, "Close", true)))
                Click(k.x + k.w // 2, k.y + k.h // 2)
        }
    }
    Ghi("menu: đã chọn " c.menu " › " c.en)
    TangDem(c.ma)
    MouseMove(mx, my, 0)
    return true
}

; các cửa sổ đang hiện của chương trình Modaris (để nhận ra hộp mới mở)
DanhSachCuaSo(h) {
    ds := Map()
    try for x in WinGetList("ahk_pid " WinGetPID("ahk_id " h))
        if DllCall("IsWindowVisible", "Ptr", x)
            ds[x] := 1
    return ds
}

CuaSoMoi(h, truoc) {
    Loop 8 {
        for x, _ in DanhSachCuaSo(h)
            if (!truoc.Has(x) && x != h) {
                WinGetPos(, , &w, &hh, "ahk_id " x)
                if (w > 60 && hh > 60)
                    return x
            }
        Sleep(100)
    }
    return 0
}
