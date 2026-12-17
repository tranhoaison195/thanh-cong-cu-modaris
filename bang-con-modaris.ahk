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
    ; 4) góc ⌐ ở mép phải ô: dò sang phải từ chữ tới vạch ngăn ô (đổi độ sáng mạnh) — mặc định 5 cột đều nhau
    g := BC_GocO(h, o, wx, ww), gx := g.x, gy := g.y
    ; 5) bấm giữ góc ⌐ → bảng hiện ra
    MouseGetPos(&mx, &my)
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
    MouseMove(mx, my, 0)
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

; góc ⌐ nằm ở mép phải của ô chứa chữ. Mỗi hàng thanh dưới (khung help_bar_info1 / help_bar_info2)
; chia đều 5 ô; nếu không đọc được khung thì ước theo tỉ lệ cửa sổ.
BC_GocO(h, o, wx, ww) {
    cy := o.y + o.h / 2
    DetectHiddenWindows(true)
    for ch in WinGetControlsHwnd("ahk_id " h) {
        t := ""
        try t := ControlGetText(ch)
        if !(t = "help_bar_info1" || t = "help_bar_info2")
            continue
        try WinGetPos(&bx, &by, &bw, &bh, "ahk_id " ch)
        catch
            continue
        if (cy >= by - 2 && cy <= by + bh + 2) {
            cot := bw / 5
            k := Max(0, Min(4, Floor((o.x + o.w / 2 - bx) / cot)))
            return {x: Round(bx + (k + 1) * cot) - 12, y: by + bh // 2}
        }
    }
    trai := wx + Round(ww * 0.046), cot := ww * 0.853 / 5
    k := Max(0, Min(4, Floor((o.x + o.w / 2 - trai) / cot)))
    return {x: Round(trai + (k + 1) * cot) - 12, y: o.y + o.h // 2}
}
