; ============================================================
;  Ô AI cho Thanh công cụ Modaris (nút 🤖, Ctrl+Shift+A)
;  Anh gõ tiếng Việt ("nối 2 đường", "tạo điểm giữa"...),
;  Claude chọn lệnh Modaris hợp nhất trong du-lieu-modaris.tsv, anh bấm là chạy.
;  Cần API key Claude của anh (console.anthropic.com → API Keys),
;  dán vào: chuột phải biểu tượng H → "Cài API key cho ô AI…".
;  File này được #Include trong thanh-cong-cu-modaris.ahk.
; ============================================================

PHIM_AI := "^+a"                          ; Ctrl+Shift+A mở ô AI
AI_MODEL := "claude-opus-5-5"
AI_URL := "https://api.anthropic.com/v1/messages"
AI_HE_THONG := ""                         ; lời dặn + danh sách lệnh (dựng 1 lần, AI lưu đệm)
gAI := 0, oHoi := 0, lbAI := 0, oTinh := 0, oChayLuon := 0, AI_Ma := [], AI_Dang := false

AI_Key() {
    return Trim(IniRead(FILE_CAI, "ai", "key", ""))
}

AI_CaiKey(*) {
    g := Gui("+AlwaysOnTop +ToolWindow", "Cài API key Claude cho ô AI")
    g.SetFont("s10", "Segoe UI")
    g.Add("Text", "w440", "1. Vào console.anthropic.com, đăng nhập, mục API Keys → Create Key.`n2. Nạp ít tiền ở Billing (mỗi lần hỏi chỉ tốn khoảng vài chục đồng).`n3. Copy key (bắt đầu bằng sk-ant-...) và dán vào ô dưới.")
    e := g.Add("Edit", "w440 Password", AI_Key())
    g.Add("Text", "w440 cGray", "Key chỉ lưu trong máy này (file thanh-cong-cu-modaris.ini). Để trống rồi Lưu = xóa key.")
    b := g.Add("Button", "w100 Default", "Lưu")
    b.OnEvent("Click", (*) => (IniWrite(Trim(e.Value), FILE_CAI, "ai", "key"), g.Destroy(), BaoTip(Trim(e.Value) = "" ? "Đã xóa API key." : "Đã lưu API key. Bấm 🤖 hoặc Ctrl+Shift+A để hỏi AI.")))
    g.Add("Button", "x+8 w100", "Hủy").OnEvent("Click", (*) => g.Destroy())
    g.OnEvent("Escape", (*) => g.Destroy())
    g.Show()
}

AI_Mo(*) {
    global gAI, oHoi, lbAI, oTinh, oChayLuon, HwndTruoc
    h := WinExist("A")
    if (h && h != (gAI ? gAI.Hwnd : 0))
        HwndTruoc := h
    if (AI_Key() = "") {
        AI_CaiKey()
        return
    }
    if !gAI {
        gAI := Gui("+AlwaysOnTop +ToolWindow", "🤖 Hỏi AI lệnh Modaris")
        gAI.SetFont("s10", "Segoe UI")
        gAI.Add("Text", , "Anh muốn làm gì? (gõ tiếng Việt, ví dụ: nối 2 đường, tạo điểm giữa, đo chiều dài đường)")
        oHoi := gAI.Add("Edit", "w520")
        gAI.Add("Button", "x+6 yp-1 w80 Default", "Hỏi").OnEvent("Click", AI_Hoi)
        oChayLuon := gAI.Add("Checkbox", "xm", "Chạy luôn lệnh hợp nhất (không cần chọn)")
        oChayLuon.Value := IniRead(FILE_CAI, "ai", "chay_luon", "0") = "1"
        oChayLuon.OnEvent("Click", (*) => IniWrite(oChayLuon.Value, FILE_CAI, "ai", "chay_luon"))
        lbAI := gAI.Add("ListBox", "xm w606 r5")
        lbAI.OnEvent("DoubleClick", (*) => AI_Chay(lbAI.Value))
        lbAI.OnEvent("Change", (*) => (lbAI.Value && lbAI.Value <= AI_Ma.Length ? (oTinh.Text := AI_LyDo(AI_Ma[lbAI.Value])) : 0))
        oTinh := gAI.Add("Text", "xm w606 r2 cGray", "Gợi ý hiện ở đây. Bấm đúp (hoặc chọn rồi bấm Chạy) để chạy lệnh trong Modaris.")
        gAI.Add("Button", "xm w100", "Chạy").OnEvent("Click", (*) => AI_Chay(lbAI.Value))
        gAI.Add("Button", "x+8 w100", "Đóng").OnEvent("Click", (*) => gAI.Hide())
        gAI.OnEvent("Escape", (*) => gAI.Hide())
    }
    gAI.Show()
    oHoi.Focus()
    SendMessage(0xB1, 0, -1, oHoi)          ; chọn hết chữ cũ để gõ đè
}

AI_DungHeThong() {
    global AI_HE_THONG
    ds := ""
    for c in DuLieu {
        if (c.nhom = "Bảng con")
            continue                        ; tùy chọn con không bấm thẳng được
        ds .= c.ma " `; " c.vi (c.phim != "" ? " `; phím " c.phim : "") "`n"
    }
    AI_HE_THONG := "Bạn giúp một thợ thiết kế rập (pattern maker) người Việt dùng phần mềm Lectra Modaris V8R5. "
        . "Người dùng mô tả bằng tiếng Việt (có thể không dấu, viết tắt, từ ngữ nghề may) việc họ muốn làm. "
        . "Hãy chọn tối đa 3 lệnh trong DANH SÁCH bên dưới phù hợp nhất, lệnh hợp nhất đứng đầu.`n"
        . "Trả lời ĐÚNG định dạng, mỗi lệnh một dòng, không thêm gì khác:`n"
        . "<mã lệnh y nguyên như trong danh sách> || <một câu ngắn tiếng Việt: lệnh làm gì, cách dùng>`n"
        . "Nếu không có lệnh nào hợp, trả về đúng một dòng: KHONG_CO || <gợi ý ngắn>.`n`n"
        . "DANH SÁCH (mã `; tên tiếng Việt `; phím tắt nếu có). Mã có dạng Nhóm|Menu|Tên tiếng Anh, nhóm F1..F8 là các bảng lệnh của Modaris:`n" ds
}

AI_Hoi(*) {
    global AI_Ma, AI_Dang
    cau := Trim(oHoi.Value)
    if (cau = "" || AI_Dang)
        return
    if (AI_HE_THONG = "")
        AI_DungHeThong()
    AI_Dang := true
    lbAI.Delete(), AI_Ma := []
    oTinh.Text := "Đang hỏi AI…"
    body := '{"model":"' AI_MODEL '","max_tokens":1024'
        . ',"fallbacks":"default"'
        . ',"output_config":{"effort":"low"}'
        . ',"system":[{"type":"text","text":"' AI_Json(AI_HE_THONG) '","cache_control":{"type":"ephemeral"}}]'
        . ',"messages":[{"role":"user","content":"' AI_Json(cau) '"}]}'
    try {
        tl := AI_Gui(body)
    } catch as e {
        AI_Dang := false
        oTinh.Text := "⚠ Không gọi được AI: " e.Message
        return
    }
    AI_Dang := false
    if (tl.ma != 200) {
        thongBao := AI_LayChuoi(tl.chu, "message")
        oTinh.Text := "⚠ Lỗi " tl.ma ": " (thongBao != "" ? thongBao : SubStr(tl.chu, 1, 200))
            . (tl.ma = 401 ? "`nKey sai hoặc đã bị xóa. Chuột phải biểu tượng H → Cài API key." : "")
            . (tl.ma = 400 && InStr(tl.chu, "credit") ? "`nTài khoản API hết tiền, nạp ở console.anthropic.com → Billing." : "")
        return
    }
    if RegExMatch(tl.chu, '"stop_reason"\s*:\s*"refusal"') {
        oTinh.Text := "AI từ chối câu này. Anh thử diễn đạt khác."
        return
    }
    chu := ""
    pos := 1
    while (pos := RegExMatch(tl.chu, '"type"\s*:\s*"text"\s*,\s*"text"\s*:\s*"((?:[^"\\]|\\.)*)"', &m, pos)) {
        chu .= AI_BoJson(m[1]) "`n"
        pos += m.Len
    }
    goiY := []
    for dong in StrSplit(chu, "`n", "`r") {
        p := InStr(dong, "||")
        if !p
            continue
        ma := Trim(SubStr(dong, 1, p - 1), " `t*-•`"")
        ld := Trim(SubStr(dong, p + 2))
        if (ma = "KHONG_CO") {
            oTinh.Text := "AI không thấy lệnh hợp: " ld
            return
        }
        if TheoMa.Has(ma) {
            c := TheoMa[ma]
            AI_Ma.Push(ma)
            goiY.Push(c.vi "   [" c.nhom " › " c.menu " › " c.en (c.phim != "" ? ", phím " c.phim : "") "]")
            AI_LyDo(ma, ld)
        }
    }
    if !AI_Ma.Length {
        oTinh.Text := "AI trả lời nhưng không khớp lệnh nào: " SubStr(chu, 1, 200)
        return
    }
    lbAI.Add(goiY)
    lbAI.Choose(1)
    oTinh.Text := AI_LyDo(AI_Ma[1])
    if oChayLuon.Value
        AI_Chay(1)
}

AI_LyDo(ma, ld := unset) {
    static luu := Map()
    if IsSet(ld)
        luu[ma] := ld
    return luu.Has(ma) ? luu[ma] : ""
}

AI_Chay(i) {
    if (!i || i > AI_Ma.Length)
        return
    c := TheoMa[AI_Ma[i]]
    gAI.Hide()
    h := (HwndTruoc && WinExist("ahk_id " HwndTruoc) && InStr(WinGetTitle("ahk_id " HwndTruoc), "Modaris")) ? HwndTruoc : TimModaris()
    GuiPhim(c, h)
}

; ----- Gửi HTTPS, thân UTF-8, đọc trả lời UTF-8, không làm đứng thanh công cụ -----
AI_Gui(body) {
    req := ComObject("WinHttp.WinHttpRequest.5.1")
    req.Open("POST", AI_URL, true)
    req.SetTimeouts(10000, 10000, 60000, 60000)
    req.SetRequestHeader("x-api-key", AI_Key())
    req.SetRequestHeader("anthropic-version", "2026-10-21")
    req.SetRequestHeader("anthropic-beta", "server-side-fallback-2026-07-01")
    req.SetRequestHeader("content-type", "application/json")
    n := StrPut(body, "UTF-8") - 1
    buf := Buffer(n + 1)
    StrPut(body, buf, "UTF-8")
    sa := ComObjArray(0x11, n)
    DllCall("oleaut32\SafeArrayAccessData", "ptr", ComObjValue(sa), "ptr*", &p := 0)
    DllCall("RtlMoveMemory", "ptr", p, "ptr", buf, "uptr", n)
    DllCall("oleaut32\SafeArrayUnaccessData", "ptr", ComObjValue(sa))
    req.Send(sa)
    bd := A_TickCount
    while !req.WaitForResponse(0) {
        if (A_TickCount - bd > 90000)
            throw Error("quá 90 giây chưa có trả lời")
        Sleep(50)
    }
    arr := req.ResponseBody
    dai := arr.MaxIndex() + 1
    DllCall("oleaut32\SafeArrayAccessData", "ptr", ComObjValue(arr), "ptr*", &q := 0)
    chu := StrGet(q, dai, "UTF-8")
    DllCall("oleaut32\SafeArrayUnaccessData", "ptr", ComObjValue(arr))
    return {ma: req.Status, chu: chu}
}

AI_Json(s) {
    s := StrReplace(s, "\", "\\")
    s := StrReplace(s, '"', '\"')
    s := StrReplace(s, "`r", "")
    s := StrReplace(s, "`n", "\n")
    s := StrReplace(s, "`t", "\t")
    return s
}

AI_BoJson(s) {
    s := StrReplace(s, "\\", Chr(1))
    s := StrReplace(s, '\"', '"')
    s := StrReplace(s, "\n", "`n")
    s := StrReplace(s, "\t", "`t")
    s := StrReplace(s, "\/", "/")
    while RegExMatch(s, "\\u([0-9a-fA-F]{4})", &m)
        s := StrReplace(s, m[0], Chr(Integer("0x" m[1])))
    return StrReplace(s, Chr(1), "\")
}

AI_LayChuoi(json, khoa) {
    return RegExMatch(json, '"' khoa '"\s*:\s*"((?:[^"\\]|\\.)*)"', &m) ? AI_BoJson(m[1]) : ""
}

HotIf((*) => WinActive("ahk_exe " MODARIS_EXE))
Hotkey(PHIM_AI, AI_Mo)
HotIf()
