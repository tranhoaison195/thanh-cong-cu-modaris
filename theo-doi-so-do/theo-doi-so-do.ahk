#Requires AutoHotkey v2.0
#SingleInstance Force
; ============================================================
;  THEO DÕI SƠ ĐỒ DIAMINO
;  Chạy ngầm, canh các thư mục sơ đồ. Mỗi lần anh bấm Lưu trong Diamino,
;  file .PLX được đọc lại và một bảng nhỏ hiện ở góc phải dưới:
;  khổ, dài, hiệu suất, định mức/SP, so với lần lưu trước và với mục tiêu.
;  Chỉ ĐỌC file, không sửa sơ đồ, không cần quyền admin.
;  Mọi lần lưu được ghi vào lich-su-so-do.tsv (mở bằng Excel được).
; ============================================================
Persistent
FileEncoding "UTF-8"
#Include doc-man-hinh.ahk
#Include cap-nhat-so-do.ahk

INI := A_ScriptDir "\theo-doi-so-do.ini"
LICH_SU := A_ScriptDir "\lich-su-so-do.tsv"
DaThay := Map()          ; đường dẫn file → thời gian sửa lần cuối đã đọc
GanNhat := Map()         ; tên sơ đồ → {dai, hs} lần đọc trước
gBang := 0
LvLS := 0                ; ListView của cửa sổ lịch sử đang mở (để tự nạp lại)

; ---------- cài đặt ----------
ThuMuc() {
    s := IniRead(INI, "chung", "thu_muc", "")
    ds := []
    for t in StrSplit(s, "|")
        if (t := Trim(t)) != "" && DirExist(t)
            ds.Push(t)
    return ds
}
So(x) => IsNumber(x) ? Number(x) : 0
MucTieu() => So(IniRead(INI, "chung", "muc_tieu", "80"))
SoCap() => So(IniRead(INI, "chung", "so_cap_thu_muc_con", "3"))

; ---------- đọc file PLX ----------
; File .PLX của Diamino V6R3 là file chữ. Mỗi nhóm dữ liệu có dòng chú thích "# TÊN:cột:cột…"
; rồi các dòng "số:giá trị:…". Số nhóm thay đổi theo từng file, nên đọc theo TÊN nhóm:
;   PLC = tên sơ đồ · PSTA = dài, hiệu suất · LEZ = khổ · VART = số lượng biến thể
;   VMDL = size của biến thể · IBA = từng chi tiết (tên, biến thể) · IGEO = vị trí chi tiết
; Đơn vị dài/khổ: 1/10 mm. Hiệu suất: phần trăm × 100.
; Chi tiết chưa đặt lên sơ đồ nằm bên trái sơ đồ (toạ độ X âm).
DocPLX(duong) {
    try txt := FileRead(duong, "CP1252")
    catch
        return 0
    nhom := Map(), dong := Map(), cur := ""
    Loop Parse, txt, "`n", "`r" {
        d := A_LoopField
        if (d = "")
            continue
        if RegExMatch(d, "^# ([A-Z]+):", &m) {
            cur := m[1]
            continue
        }
        if (SubStr(d, 1, 1) = "#")
            continue
        c := StrSplit(d, ":")
        if !IsInteger(c[1])
            continue
        if (!nhom.Has(c[1]) && cur != "")
            nhom[c[1]] := cur
        ten := nhom.Has(c[1]) ? nhom[c[1]] : "?"
        if !dong.Has(ten)
            dong[ten] := []
        dong[ten].Push(c)
    }
    L(t) => dong.Has(t) ? dong[t] : []
    kq := {ten: "", kho: 0, dai: 0, hs: 0, sp: 0, size: "", duong: duong, khoTen: 0
        , soCT: 0, chuaDat: [], thieu: ""}
    for c in L("PLC")
        if (c.Length >= 4) {
            kq.ten := c[4]
            break
        }
    for c in L("PSTA")
        if (c.Length >= 6) {
            kq.dai := So(c[4]) / 10000, kq.hs := So(c[6]) / 100
            break
        }
    for c in L("LEZ")
        if (c.Length >= 3) {
            kq.kho := So(c[3]) / 10000
            break
        }
    for c in L("VART")
        if (c.Length >= 4)
            kq.sp += So(c[4])
    sizeCua := Map(), dsSize := []
    for c in L("VMDL")
        if (c.Length >= 4) {
            sizeCua[c[2]] := c[4]
            daCo := false
            for x in dsSize
                if (x = c[4])
                    daCo := true
            if (!daCo && c[4] != "")
                dsSize.Push(c[4])
        }
    for s in dsSize
        kq.size .= (A_Index > 1 ? " " : "") s
    viTri := Map(), huong := Map()
    for c in L("IGEO")
        if (c.Length >= 5) {
            viTri[c[2]] := (So(c[3]) >= 0)
            ; hướng nằm theo khung bao (rộng IXDI, cao IYDI); chi tiết gần vuông thì bỏ qua
            if (c.Length >= 8) {
                rw := So(c[7]), rh := So(c[8])
                if (rw > 0 && rh > 0 && Max(rw, rh) / Min(rw, rh) >= 1.3)
                    huong[c[2]] := rw > rh ? "ngang" : "dọc"
            }
        }   ; chưa đặt = nằm bên trái sơ đồ (X âm); Y âm vẫn có thể là chi tiết lật
    demSize := Map()
    for c in L("IBA")
        if (c.Length >= 7) {
            kq.soCT++
            sz := sizeCua.Has(c[3]) ? sizeCua[c[3]] : "?"
            demSize[sz] := (demSize.Has(sz) ? demSize[sz] : 0) + 1
            if !(viTri.Has(c[2]) && viTri[c[2]])
                kq.chuaDat.Push(Trim(c[7]) " (" sz ")")
        }
    ; canh sợi: chi tiết cùng tên phải nằm cùng hướng. Chi tiết nằm khác hướng với số đông → nghi xoay 90°
    kq.xoay := []
    nhomTen := Map()
    for c in L("IBA")
        if (c.Length >= 7 && huong.Has(c[2]) && viTri.Has(c[2]) && viTri[c[2]]) {
            t := Trim(c[7])
            if !nhomTen.Has(t)
                nhomTen[t] := []
            nhomTen[t].Push({h: huong[c[2]], sz: sizeCua.Has(c[3]) ? sizeCua[c[3]] : "?"})
        }
    for t, ds in nhomTen {
        if (ds.Length < 3)
            continue
        nNgang := 0
        for x in ds
            nNgang += x.h = "ngang"
        if (nNgang = 0 || nNgang = ds.Length || nNgang * 2 = ds.Length)
            continue
        soDong := nNgang * 2 > ds.Length ? "ngang" : "dọc"
        for x in ds
            if (x.h != soDong)
                kq.xoay.Push(t " size " x.sz " nằm " x.h ", các size khác nằm " soDong)
    }
    ; size nào ít chi tiết hơn size nhiều nhất → có thể thiếu chi tiết
    nhieu := 0
    for sz, n in demSize
        nhieu := Max(nhieu, n)
    for sz, n in demSize
        if (n < nhieu)
            kq.thieu .= (kq.thieu = "" ? "" : ", ") sz " (" n "/" nhieu ")"
    if (kq.ten = "")
        SplitPath(duong, , , , &tenFile), kq.ten := tenFile
    ; cách đặt tên của anh: ...=3K142 → 3 sản phẩm, khổ 142 cm. Số trong tên được ưu tiên.
    if RegExMatch(kq.ten, "i)(\d+)\s*K\s*(\d{2,3}(?:[.,]\d+)?)[\s,.;]*$", &m) {
        kq.sp := Integer(m[1])
        kq.khoTen := So(StrReplace(m[2], ",", ".")) / 100
    }
    return kq
}

; ---------- canh thư mục ----------
Quet(ghiNhan := true) {
    global DaThay
    for goc in ThuMuc() {
        Loop Files, goc "\*.plx", "R" {
            ; bỏ qua thư mục quá sâu
            StrReplace(SubStr(A_LoopFileDir, StrLen(goc) + 1), "\", "", , &cap)
            if (cap > SoCap())
                continue
            t := A_LoopFileTimeModified
            if DaThay.Has(A_LoopFileFullPath) && DaThay[A_LoopFileFullPath] = t
                continue
            moi := !DaThay.Has(A_LoopFileFullPath)
            DaThay[A_LoopFileFullPath] := t
            if (!ghiNhan) {   ; lần quét đầu: chỉ nhớ số cũ để so sánh
                if (kq := DocPLX(A_LoopFileFullPath)) && kq.dai
                    GanNhat[kq.ten] := kq
                continue
            }
            Sleep 400   ; chờ Diamino ghi xong
            if !(kq := DocPLX(A_LoopFileFullPath)) || !kq.dai
                continue
            BaoMoi(kq, moi)
        }
    }
}

; ---------- bám theo sơ đồ đang mở trong Diamino ----------
; Đọc tiêu đề cửa sổ "MarkerMaking@MÁY _ TÊN.PLX" (đọc được dù Diamino chạy quyền admin).
; Tìm file đó (trong thư mục canh, nếu chưa có thì tìm trên các ổ đĩa rồi tự thêm thư mục),
; sau đó canh riêng file đó mỗi giây: bấm Lưu là bảng cập nhật ngay.
TenDangMo := "", DuongDangMo := ""
TenTrenDiamino() {
    ; nhiều cửa sổ Diamino: ưu tiên cửa sổ đang dùng, không thì cửa sổ đầu tiên có mở sơ đồ
    dau := ""
    for h in WinGetList("MarkerMaking@") {
        try t := WinGetTitle("ahk_id " h)
        catch
            continue
        if RegExMatch(t, "i) _ (.+?)\.plx\s*\*?\s*$", &m) {
            if WinActive("ahk_id " h)
                return Trim(m[1])
            if (dau = "")
                dau := Trim(m[1])
        }
    }
    return dau
}
; ---------- tìm file .PLX của sơ đồ đang mở ----------
; Danh mục mọi file .PLX trên các ổ đĩa cứng (chi-muc-plx.txt), lập bằng lệnh DIR chạy NGẦM
; ở tiến trình riêng: tool không bị đứng khi tìm (trước đây dò cả ổ đĩa mất tới 1 phút).
CHI_MUC := A_ScriptDir "\chi-muc-plx.txt"
PidChiMuc := 0, ChiMucLuc := 0
LapChiMuc() {
    global PidChiMuc, ChiMucLuc
    if (PidChiMuc && ProcessExist(PidChiMuc)) || (A_TickCount - ChiMucLuc < 30000 && ChiMucLuc)
        return
    ChiMucLuc := A_TickCount
    o := ""
    for d in StrSplit(DriveGetList("FIXED"))
        o .= ' "' d ':\*.plx"'
    tam := CHI_MUC ".tam", pid := 0
    try Run(A_ComSpec ' /u /c dir /s /b /a-d' o ' > "' tam '" 2>nul & move /y "' tam '" "' CHI_MUC '" >nul', , "Hide", &pid)
    PidChiMuc := pid
}
ChiMucXong() => !(PidChiMuc && ProcessExist(PidChiMuc))
TuChiMuc(ten) {
    static noi := "", tg := ""
    ds := []
    if !FileExist(CHI_MUC)
        return ds
    if (FileGetTime(CHI_MUC) != tg) {   ; chỉ đọc lại khi danh mục mới lập xong
        try noi := FileRead(CHI_MUC, "UTF-16"), tg := FileGetTime(CHI_MUC)
        catch
            return ds
    }
    can := "\" ten ".plx"
    Loop Parse noi, "`n", "`r" {
        if (StrLen(A_LoopField) > StrLen(can) && SubStr(A_LoopField, -StrLen(can)) = can && FileExist(A_LoopField))
            ds.Push(A_LoopField)
    }
    return ds
}
; mọi file cùng tên: đã thấy + thư mục đang canh + danh mục ổ đĩa (không trùng)
UngVien(ten) {
    ds := [], co := Map()
    co.CaseSense := "Off"
    them := (d) => (!co.Has(d) && FileExist(d)) ? (co[d] := 1, ds.Push(d)) : 0
    for duong, t in DaThay {
        SplitPath(duong, , , , &tenFile)
        if (tenFile = ten)
            them(duong)
    }
    for goc in ThuMuc()
        Loop Files, goc "\" ten ".plx", "R"
            them(A_LoopFileFullPath)
    for d in TuChiMuc(ten)
        them(d)
    return ds
}
; chọn đúng file: ưu tiên file có số khớp số đang hiện trên màn hình Diamino, không thì file sửa gần nhất
ChonFile(ds, ten) {
    if !ds.Length
        return ""
    if (ds.Length > 1 && SongMH && SongMH.ten = ten) {
        for d in ds
            if (kq := DocPLX(d)) && Abs(kq.dai - SongMH.dai) < 0.0006 && Abs(kq.hs - SongMH.hs) < 0.006
                return d
    }
    tot := ds[1]
    for d in ds
        if (FileGetTime(d) > FileGetTime(tot))
            tot := d
    return tot
}
TimFile(ten) => ChonFile(UngVien(ten), ten)

; Bảng chỉ hiện khi Diamino đang mở (và không bị thu nhỏ xuống thanh tác vụ),
; giống thanh công cụ Modaris. Tắt được trong khay: "Chỉ hiện bảng khi mở Diamino".
ChiKhiDiamino() => IniRead(INI, "bang", "chi_khi_diamino", "1") = "1"
DiaminoDangMo() {
    for h in WinGetList("MarkerMaking@")
        try if (WinGetMinMax("ahk_id " h) != -1)
            return true
    return false
}
CoDiamino := -1, XemTay := false   ; XemTay: anh tự mở bảng (Ctrl+Alt+D / khay) dù chưa mở Diamino
ChoChon := 0
MoFile(duong) {
    global DuongDangMo
    DuongDangMo := duong
    DaThay[duong] := FileGetTime(duong)
    if (kq := DocPLX(duong)) && kq.dai {
        truoc := GanNhat.Has(kq.ten) ? GanNhat[kq.ten] : 0
        GanNhat[kq.ten] := kq
        HienBang(kq, truoc)
        GhiTam(kq)
    }
}
TheoDiamino() {
    global TenDangMo, DuongDangMo, DaThay, CoDiamino, XemTay, BangMoiLuc, ChoChon
    co := DiaminoDangMo()
    if (co != CoDiamino) {
        CoDiamino := co, XemTay := false, BangMoiLuc := A_TickCount
        VeBang()
    }
    ten := TenTrenDiamino()
    if (ten != "" && ten != TenDangMo) {
        TenDangMo := ten
        if LoaiPhien.Has(ten)   ; mở sơ đồ: về Thường
            LoaiPhien.Delete(ten)
        DuongDangMo := "", ChoChon := {ten: ten, luc: A_TickCount}
        ds := UngVien(ten)
        if !ds.Length
            LapChiMuc()          ; chưa thấy file: lập lại danh mục ổ đĩa (chạy ngầm)
        ChoChon.ds := ds
    }
    ; chờ chọn file: có ngay nếu chỉ 1 file; nhiều file cùng tên thì chờ số trên màn hình (tối đa 4 giây) để chọn đúng
    if (ChoChon && ChoChon.ten = TenDangMo && DuongDangMo = "") {
        if !ChoChon.ds.Length && ChiMucXong()
            ChoChon.ds := TuChiMuc(TenDangMo)
        ds := ChoChon.ds
        if (ds.Length = 1 || (ds.Length > 1 && ((SongMH && SongMH.ten = TenDangMo) || A_TickCount - ChoChon.luc > 4000))) {
            duong := ChonFile(ds, TenDangMo)
            ChoChon := 0
            MoFile(duong)
        } else if (!ds.Length && ChiMucXong() && A_TickCount - ChoChon.luc > 120000) {
            ChoChon.luc := A_TickCount   ; sơ đồ mới chưa lưu: 2 phút sau lập lại danh mục, xem đã lưu ở đâu chưa
            LapChiMuc()
        }
        return
    }
    ; sơ đồ mới chưa có file: chờ anh lưu vào một thư mục đang canh
    if (DuongDangMo = "" && TenDangMo != "") {
        for duong, t in DaThay {
            SplitPath(duong, , , , &tenFile)
            if (tenFile = TenDangMo)
                DuongDangMo := duong
        }
    }
    ; canh riêng file đang mở: lưu là cập nhật
    if (DuongDangMo != "" && FileExist(DuongDangMo)) {
        t := FileGetTime(DuongDangMo)
        if !(DaThay.Has(DuongDangMo) && DaThay[DuongDangMo] = t) {
            DaThay[DuongDangMo] := t
            Sleep 400
            if (kq := DocPLX(DuongDangMo)) && kq.dai
                BaoMoi(kq, false)
        }
    }
}

BaoMoi(kq, moi) {
    global GanNhat
    truoc := GanNhat.Has(kq.ten) ? GanNhat[kq.ten] : 0
    GanNhat[kq.ten] := kq
    GhiLichSu(kq)
    HienBang(kq, truoc)
}

DAU_LS := "Thời gian`tTên sơ đồ`tKhổ (m)`tDài (m)`tHiệu suất (%)`tSố SP`tSize`tFile`tChưa đặt`tLoại`tĐịnh mức (m/SP)`tĐịnh mức (yd/SP)`tTrạng thái"
DongLS(kq, trangThai) {
    tt := TinhTrangCT(kq)
    return FormatTime(, "yyyy-MM-dd HH:mm:ss") "`t" kq.ten "`t" Format("{:.3f}", kq.kho) "`t" Format("{:.4f}", kq.dai) "`t"
        . Format("{:.2f}", kq.hs) "`t" kq.sp "`t" kq.size "`t" kq.duong "`t" (tt ? tt.chua "/" tt.tong : "") "`t" LOAI[LoaiCua(kq.ten)][1] "`t"
        . (kq.sp ? Format("{:.4f}", DinhMucM(kq)) : "") "`t" (kq.sp ? Format("{:.3f}", DinhMuc(kq)) : "") "`t" trangThai "`r`n"
}
DamBaoDauLS() {
    if !FileExist(LICH_SU) {
        FileAppend(DAU_LS "`r`n", LICH_SU, "UTF-8-RAW")
        return
    }
    dau := ""
    Loop Read, LICH_SU {
        dau := A_LoopReadLine
        break
    }
    if !InStr(dau, "m/SP") {   ; file lịch sử cũ: thêm cột Trạng thái, Định mức (m/SP)
        s := ""
        Loop Read, LICH_SU {
            if (A_Index = 1) {
                s .= DAU_LS "`r`n"
                continue
            }
            c := StrSplit(A_LoopReadLine, "`t")
            if (c.Length < 8)
                continue
            while (c.Length < 11)
                c.Push("")
            tt := c.Length >= 12 ? c[12] : "Đã lưu"
            yd := StrReplace(c[11], ",", ".")
            m := IsNumber(yd) ? Format("{:.4f}", yd * 0.9144) : ""
            d := ""
            Loop 10
                d .= c[A_Index] "`t"
            s .= d m "`t" c[11] "`t" tt "`r`n"
        }
        GhiLaiLichSu(s)
    }
}
; bỏ dòng "Tạm" cũ của sơ đồ này (mỗi sơ đồ chỉ giữ 1 dòng tạm mới nhất)
BoTamLS(ten) {
    s := "", doi := false
    Loop Read, LICH_SU {
        c := StrSplit(A_LoopReadLine, "`t")
        if (A_Index > 1 && c.Length >= 13 && c[2] = ten && SubStr(c[13], 1, 3) = "Tạm") {
            doi := true
            continue
        }
        s .= A_LoopReadLine "`r`n"
    }
    if doi
        GhiLaiLichSu(s)
}
; lưu thật: dòng chính thức, xoá dòng tạm của sơ đồ đó
GhiLichSu(kq) {
    Critical
    DamBaoDauLS()
    BoTamLS(kq.ten)
    FileAppend(DongLS(kq, "Đã lưu"), LICH_SU, "UTF-8-RAW")
    NapLaiNeuMo()
}
; mở sơ đồ / đang giác chưa lưu: ghi 1 dòng tạm, cập nhật khi số đổi (tối đa 5 giây/lần)
GhiTam(kq) {
    Critical
    static cuoi := Map()
    if !kq || !kq.dai
        return
    khoa := Format("{:.4f}|{:.2f}", kq.dai, kq.hs)
    if cuoi.Has(kq.ten) && (cuoi[kq.ten].khoa = khoa || A_TickCount - cuoi[kq.ten].luc < 5000)
        return
    cuoi[kq.ten] := {khoa: khoa, luc: A_TickCount}
    DamBaoDauLS()
    BoTamLS(kq.ten)
    FileAppend(DongLS(kq, LaSong(kq) ? "Tạm (chưa lưu)" : "Tạm (đang mở)"), LICH_SU, "UTF-8-RAW")
    NapLaiNeuMo()
}
DongCuaSoLS(*) {
    global LvLS
    LvLS := 0
}
NapLaiNeuMo() {
    global LvLS
    if IsObject(LvLS) {
        try NapLichSu(LvLS)
        ; chọn sẵn dòng của sơ đồ đang mở (dòng mới nhất nằm trên cùng)
        try {
            if KqCuoi
                Loop LvLS.GetCount()
                    if (LvLS.GetText(A_Index, 2) = KqCuoi.ten) {
                        LvLS.Modify(0, "-Select")
                        LvLS.Modify(A_Index, "Select Focus Vis")
                        break
                    }
        }
    }
}

; ---------- bảng số liệu (hiện suốt, kéo đi được) ----------
; 3 chế độ: "day" = đầy đủ, "nho" = thu nhỏ 1 dòng, "an" = ẩn. Ctrl+Alt+D bật/tắt.
KqCuoi := 0, TruocCuoi := 0, NutBang := Map(), BangMoiLuc := 0
CheDo() => IniRead(INI, "bang", "che_do", "day")

; ---------- định mức (yard/SP) ----------
; Định mức = (dài sơ đồ + hao đầu bàn) ÷ số SP ÷ 0,9144
LOAI := [["Thường", 0.03], ["Bông", 0.05], ["Ép tảng dài", 0.05], ["Ép tảng ngắn", 0.04]]
KhoaTen(ten) => StrReplace(StrReplace(StrReplace(ten, "=", "~"), "[", "("), "]", ")")
; Loại của sơ đồ: mỗi lần mở sơ đồ là "Thường"; chỉ đổi khi anh bấm chữ vàng (nhớ đến khi mở lại sơ đồ).
LoaiPhien := Map()
LoaiCua(ten) => LoaiPhien.Has(ten) ? LoaiPhien[ten] : 1
DinhMucM(kq) => kq.sp ? (kq.dai + LOAI[LoaiCua(kq.ten)][2]) / kq.sp : 0   ; mét/SP (chưa chia 0,9144)
DinhMuc(kq) => DinhMucM(kq) / 0.9144                                          ; yard/SP
; ---------- bảng kiểu mới (2026-12-17) ----------
Pha(x, d) => StrReplace(Format("{:." d "f}", x), ".", ",")   ; số kiểu Việt: dấu phẩy thập phân
BanDangDung() {
    try return Trim(StrSplit(FileRead(A_ScriptDir "\phien-ban.txt"), "`n")[1], " `r")
    return "?"
}
; số lỗi cần báo: chi tiết chưa đặt + chi tiết nghi xoay lệch canh sợi
SoLoi(kq) {
    n := 0
    if (tt := TinhTrangCT(kq))
        n += tt.chua ? 1 : 0
    if kq.HasOwnProp("xoay")
        n += kq.xoay.Length
    n += kq.thieu != ""
    n += kq.khoTen && Abs(kq.khoTen - kq.kho) > 0.0015
    return n
}
; ô số: nền xanh đậm, nhãn nhỏ, số to, đơn vị, mức tăng/giảm so lần lưu trước
VeO(g, x, y, nhan, so, donVi, tang, chuTang) {
    g.AddText("x" x " y" y " w104 h82 Background10283F")
    g.SetFont("s7 norm c8FA3BF")
    g.AddText("x" x + 9 " y" y + 6 " w90 BackgroundTrans", nhan)
    g.SetFont("s15 bold cF2F6FB")
    g.AddText("x" x + 8 " y" y + 19 " w94 BackgroundTrans", so)
    g.SetFont("s7 norm c8FA3BF")
    g.AddText("x" x + 9 " y" y + 46 " w90 BackgroundTrans", donVi)
    if (chuTang != "") {
        g.SetFont("s8 bold " (tang > 0 ? "cFF8A8A" : "c41E0A0"))
        g.AddText("x" x + 9 " y" y + 60 " w92 BackgroundTrans", (tang > 0 ? "▲ " : "▼ ") chuTang)
    }
}
VeBangDay(g, kq, truoc, mt) {
    global NutBang
    song := LaSong(kq)
    ; ô khổ · SP · size
    g.SetFont("s9 bold cE9EEF5")
    o1 := g.AddText("xm y+4 h20 +0x200 Background121A24 +Border", "  Khổ " Pha(kq.kho, 3) " m  ")
    if kq.sp
        g.AddText("x+6 yp h20 +0x200 Background121A24 +Border", "  SP " kq.sp "  ")
    if (kq.size != "") {
        sz := StrLen(kq.size) > 18 ? SubStr(kq.size, 1, 17) "…" : kq.size
        g.AddText("x+6 yp h20 +0x200 Background121A24 +Border", "  Size " sz "  ")
    }
    if song {
        g.SetFont("s8 bold c8CC2FF")
        g.AddText("xm y+5 w330", "● Đang giác · số đọc trên màn hình (chưa lưu)")
    }
    ; thanh hiệu suất + vạch vàng mục tiêu
    dat := kq.hs >= mt
    g.SetFont("s8 norm c7D8B9C")
    g.AddText("xm y+8 w56 Section", "Hiệu suất")
    g.AddProgress("x+4 ys+4 w186 h8 -Theme Range0-1000 Background1B2633 c" (dat ? "41E0A0" : "FF7B7B"), Round(kq.hs * 10))
    g.AddText("x" 14 + 60 + Round(186 * mt / 100) - 1 " ys+1 w2 h14 BackgroundFFD166")
    g.SetFont("s13 bold " (dat ? "c41E0A0" : "cFF7B7B"))
    ptHs := g.AddText("x258 ys-5 w82 Right", Pha(kq.hs, 2) "%")
    ; 3 ô số lớn
    ptHs.GetPos(, &py, , &ph)
    yO := py + ph + 6
    dDai := truoc ? kq.dai - truoc.dai : 0
    dM := (truoc && kq.sp && truoc.sp) ? DinhMucM(kq) - DinhMucM(truoc) : 0
    coTruoc := truoc && (Abs(dDai) >= 0.0005 || Abs(kq.hs - truoc.hs) >= 0.005)
    VeO(g, 14, yO, "DÀI SƠ ĐỒ", Pha(kq.dai, 3) " m", "", dDai, coTruoc && Abs(dDai) >= 0.0005 ? (dDai > 0 ? "+" : "−") Pha(Abs(dDai) * 100, 1) " cm" : "")
    if kq.sp {
        VeO(g, 125, yO, "ĐỊNH MỨC", Pha(DinhMucM(kq), 4), "m/SP", dM, coTruoc && Abs(dM) >= 0.00005 ? (dM > 0 ? "+" : "−") Pha(Abs(dM), 4) : "")
        VeO(g, 236, yO, "ĐỊNH MỨC", Pha(DinhMuc(kq), 3), "yd/SP", dM, coTruoc && Abs(dM / 0.9144) >= 0.0005 ? (dM > 0 ? "+" : "−") Pha(Abs(dM / 0.9144), 3) : "")
    } else {
        g.SetFont("s9 norm cB8C7DC")
        g.AddText("x130 y" yO + 30 " w200", "Chưa biết số SP (đặt tên …=3K142)")
    }
    ; dòng công thức ngắn + chữ vàng chọn loại
    if kq.sp {
        g.SetFont("s8 norm c9FB0C4")
        ct := g.AddText("xm y" yO + 90 " w232", "(" Pha(kq.dai, 3) " + " Pha(LOAI[LoaiCua(kq.ten)][2], 2) ") ÷ " kq.sp " SP = " Pha(DinhMucM(kq), 4) " m/SP ÷ 0,9144 = " Pha(DinhMuc(kq), 3) " yd/SP")
        g.SetFont("s9 bold cFFCF5A")
        nl := g.AddText("x+2 yp+1 w92 Right +0x100", ChuLoai(kq.ten))
        nl.OnEvent("Click", DoiLoai)
        NutBang[nl.Hwnd] := 1
        ct.GetPos(, &cy, , &ch)
        g.AddText("xm y" cy + ch " w1 h1")   ; dòng sau nằm dưới hết công thức
    }
    ; so với lần lưu trước
    if truoc {
        dHs := kq.hs - truoc.hs
        tot := dHs >= 0
        chu := (song ? "So với lần lưu gần nhất: " : "So với lần lưu trước: ")
        if (Abs(dDai) < 0.0005 && Abs(dHs) < 0.005)
            chu .= "không đổi"
        else {
            chu .= "sơ đồ " (Abs(dDai) < 0.0005 ? "dài không đổi" : (dDai > 0 ? "dài hơn " : "ngắn hơn ") Pha(Abs(dDai) * 100, 1) " cm")
                . ", hiệu suất " (dHs >= 0 ? "+" : "−") Pha(Abs(dHs), 2) "%"
            if (kq.sp && Abs(dM) >= 0.00005)
                chu .= (dM > 0 ? " → tốn thêm " : " → tiết kiệm ") Pha(Abs(dM), 4) " m/SP"
        }
        g.SetFont("s8 bold " (tot ? "c9FF0C9" : "cFFB3B3"))
        g.AddText("xm y+7 w326 +0x80 Background" (tot ? "0F2A1F" : "2A1616"), " " chu " ")
    } else {
        g.SetFont("s8 italic norm c7D8B9C")
        g.AddText("xm y+8 w326", "Chưa có lần lưu trước để so.")
    }
    ; khung kiểm soát lỗi
    nLoi := SoLoi(kq)
    g.SetFont("s8 bold " (nLoi ? "cFF9C9C" : "c7D8B9C"))
    g.AddText("xm y+8 w326 h18 +0x200 Background" (nLoi ? "2A1414" : "121A24"), "  KIỂM SOÁT LỖI" (nLoi ? " · " nLoi " LỖI" : "") (song ? "  (canh sợi theo lần lưu gần nhất)" : ""))
    DongLoi(ok, chu) {
        g.SetFont("s9 bold " (ok ? "c41E0A0" : "cFF7B7B"))
        g.AddText("xm+6 y+4 w16", ok ? "✓" : "✕")
        g.SetFont("s9 norm cE9EEF5")
        g.AddText("x+2 yp w300", chu)
    }
    if (tt := TinhTrangCT(kq)) {
        if (tt.chua) {
            ds := ""
            if (kq.chuaDat.Length = tt.chua)
                for x in kq.chuaDat {
                    if (A_Index > 5) {
                        ds .= ", …"
                        break
                    }
                    ds .= (A_Index > 1 ? ", " : ": ") x
                }
            DongLoi(false, "Còn " tt.chua "/" tt.tong " chi tiết chưa đặt" (ds = "" && song ? " (trên màn hình)" : ds))
        } else
            DongLoi(true, "Đủ " tt.tong "/" tt.tong " chi tiết, đã đặt hết")
        if (kq.thieu != "")
            DongLoi(false, "Size ít chi tiết hơn các size khác: " kq.thieu)
    }
    if kq.HasOwnProp("xoay") {
        if !kq.xoay.Length
            DongLoi(true, "Canh sợi: không chi tiết nào bị xoay lệch")
        else
            for x in kq.xoay {
                if (A_Index > 4) {
                    DongLoi(false, "… và " kq.xoay.Length - 4 " chi tiết khác nghi xoay lệch")
                    break
                }
                DongLoi(false, x " → nghi xoay 90° lệch canh sợi")
            }
    }
    if (kq.khoTen && Abs(kq.khoTen - kq.kho) > 0.0015)
        DongLoi(false, "Tên ghi khổ " Pha(kq.khoTen, 2) " m nhưng sơ đồ khổ " Pha(kq.kho, 3) " m")
    g.AddText("xm y+6 w1 h1")
}
ChuLoai(ten) => LOAI[LoaiCua(ten)][1] " +" Round(LOAI[LoaiCua(ten)][2] * 100) "cm ▾"
DoiLoai(*) {
    if !KqCuoi
        return
    ; bảng vừa hiện sơ đồ mới (vd. vừa mở sơ đồ bằng bấm đúp): bỏ qua cú bấm lỡ rơi vào chữ vàng
    if (A_TickCount - BangMoiLuc < 1000)
        return
    i := Mod(LoaiCua(KqCuoi.ten), LOAI.Length) + 1
    LoaiPhien[KqCuoi.ten] := i
    VeBang()
    CapNhatLoaiLS(KqCuoi.ten)   ; Critical bên trong: bấm nhanh nhiều lần cũng ghi lần lượt, đúng loại cuối
}
; đổi loại (thường/bông/tảng) thì sửa luôn dòng mới nhất của sơ đồ đó trong lịch sử
CapNhatLoaiLS(ten) {
    Critical
    if !FileExist(LICH_SU)
        return
    DamBaoDauLS()
    ds := []
    Loop Read, LICH_SU
        ds.Push(A_LoopReadLine)
    i := ds.Length
    while (i > 1) {
        c := StrSplit(ds[i], "`t")
        if (c.Length >= 13 && c[2] = ten)
            break
        i--
    }
    if (i <= 1)
        return
    ; chú ý: AutoHotkey không phân biệt hoa/thường, không đặt biến tên "loai" (trùng LOAI)
    lo := LOAI[LoaiCua(ten)]
    dai := So(StrReplace(c[4], ",", ".")), sp := So(c[6])
    c[10] := lo[1]
    c[11] := sp ? Format("{:.4f}", (dai + lo[2]) / sp) : ""
    c[12] := sp ? Format("{:.3f}", (dai + lo[2]) / sp / 0.9144) : ""
    d := ""
    for x in c
        d .= (A_Index > 1 ? "`t" : "") x
    ds[i] := d
    s := ""
    for x in ds
        s .= x "`r`n"
    GhiLaiLichSu(s)
    NapLaiNeuMo()
}

HienBang(kq, truoc) {
    global KqCuoi, TruocCuoi, BangMoiLuc
    if !(KqCuoi && KqCuoi.ten = kq.ten)
        BangMoiLuc := A_TickCount
    KqCuoi := kq, TruocCuoi := truoc
    VeBang()
}

DoiCheDo(cd, *) {
    if (cd = "an" && CheDo() != "an")
        IniWrite(CheDo(), INI, "bang", "truoc_khi_an")
    IniWrite(cd, INI, "bang", "che_do")
    VeBang()
    if (cd = "an")
        TrayTip("Bảng đã ẩn. Ấn Ctrl+Alt+D hoặc chuột phải chữ H dưới khay để mở lại.", "Theo dõi sơ đồ")
}
ChonChiKhiDiamino(ten, *) {
    bat := !ChiKhiDiamino()
    IniWrite(bat ? "1" : "0", INI, "bang", "chi_khi_diamino")
    bat ? A_TrayMenu.Check(ten) : A_TrayMenu.Uncheck(ten)
    VeBang()
}
BatTatBang(*) {
    global XemTay
    if (ChiKhiDiamino() && !DiaminoDangMo()) {
        ; Diamino chưa mở: Ctrl+Alt+D để xem/ẩn tạm bảng
        XemTay := !XemTay
        if (CheDo() = "an")
            IniWrite(IniRead(INI, "bang", "truoc_khi_an", "day"), INI, "bang", "che_do")
        VeBang()
        return
    }
    if (CheDo() = "an")
        DoiCheDo(IniRead(INI, "bang", "truoc_khi_an", "day"))
    else
        DoiCheDo("an")
}
^!d:: BatTatBang()

LuuViTri() {
    global gBang
    if !IsObject(gBang)
        return
    try {
        gBang.GetPos(&x, &y)
        IniWrite(x, INI, "bang", "x"), IniWrite(y, INI, "bang", "y")
    }
}

; tình trạng chi tiết: ưu tiên ô đếm đọc trên màn hình, không có thì lấy từ file
TinhTrangCT(kq) {
    if (kq.HasOwnProp("chuaSo") && kq.chuaSo != "" && kq.tongSo != "")
        return {chua: kq.chuaSo, tong: kq.tongSo}
    return kq.soCT ? {chua: kq.chuaDat.Length, tong: kq.soCT} : 0
}
LaSong(kq) => kq && kq.HasOwnProp("song") && kq.song

VeBang() {
    global gBang, NutBang
    Critical   ; không cho bộ đếm giờ khác chen vào giữa lúc vẽ (trước đây sinh ra 2 bảng)
    LuuViTri()
    try gBang.Destroy()
    gBang := 0, NutBang := Map()
    cd := CheDo()
    if (cd = "an")
        return
    if (ChiKhiDiamino() && !XemTay && !DiaminoDangMo())
        return
    kq := KqCuoi, truoc := TruocCuoi, mt := MucTieu()
    coLoi := kq && cd != "nho" && SoLoi(kq) > 0
    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")   ; không cướp chuột/phím của Diamino
    g.BackColor := coLoi ? "1A0E10" : "0B0F14"
    g.MarginX := 14, g.MarginY := 10
    ; hàng đầu: tên sơ đồ (dài quá thì cắt "…") + nút khởi động lại / thu nhỏ / ẩn
    g.SetFont("s11 cE9EEF5 bold", "Segoe UI")
    g.AddText("w262 r1 +0x4000", kq ? kq.ten : "Theo dõi sơ đồ")
    g.SetFont("s11 bold c7D8B9C")
    n0 := g.AddText("x+4 yp-2 w18 Center +0x100", "↻")
    n0.OnEvent("Click", (*) => Reload())
    NutBang[n0.Hwnd] := 1
    n1 := g.AddText("x+2 yp w18 Center +0x100", cd = "nho" ? "▢" : "–")
    n1.OnEvent("Click", DoiCheDo.Bind(cd = "nho" ? "day" : "nho"))
    n2 := g.AddText("x+2 yp w18 Center +0x100", "×")
    n2.OnEvent("Click", DoiCheDo.Bind("an"))
    NutBang[n1.Hwnd] := 1, NutBang[n2.Hwnd] := 1
    if !kq {
        g.SetFont("s9 italic norm cB8C7DC")
        g.AddText("xm w300", "Chưa có sơ đồ. Bấm Lưu trong Diamino là có số.")
    } else if (cd = "nho") {
        mau := kq.hs >= mt ? "c7CE0A0" : "cFF8A8A"
        g.SetFont("s12 bold " mau)
        g.AddText("xm", Pha(kq.hs, 2) "%")
        g.SetFont("s12 bold cFFFFFF")
        g.AddText("x+10 yp", Pha(kq.dai, 3) " m")
        if (kq.sp)
            g.AddText("x+10 yp", "ĐM " Pha(DinhMucM(kq), 4) " m · " Pha(DinhMuc(kq), 3) " yd")
        if (tt := TinhTrangCT(kq)) {
            g.SetFont("s10 bold " (tt.chua ? "cFF8A8A" : "c7CE0A0"))
            g.AddText("x+10 yp+2", tt.chua ? "còn " tt.chua " CT" : "đủ CT ✓")
        }
        if LaSong(kq) {
            g.SetFont("s8 norm c8FA3BF")
            g.AddText("x+8 yp+2", "● chưa lưu")
        }
    } else {
        VeBangDay(g, kq, truoc, mt)
    }
    if (kq && cd != "nho") {
        g.SetFont("s7 norm c566476")
        g.AddText("xm w170 Section", "Theo dõi sơ đồ · v" BanDangDung())
        g.AddText("x+0 ys w156 Right", "© 2026 THS-0979483817")
    }
    g.Show("NoActivate AutoSize Hide")
    g.GetPos(, , &w, &h)
    if coLoi {   ; viền đỏ khi có lỗi
        g.AddText("x0 y0 w" w " h2 BackgroundC0392B")
        g.AddText("x0 y" h - 2 " w" w " h2 BackgroundC0392B")
        g.AddText("x0 y0 w2 h" h " BackgroundC0392B")
        g.AddText("x" w - 2 " y0 w2 h" h " BackgroundC0392B")
    }
    MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
    x := IniRead(INI, "bang", "x", ""), y := IniRead(INI, "bang", "y", "")
    ; vị trí đã lưu phải còn nằm trong màn hình (đề phòng rút bớt màn hình)
    if !(IsInteger(x) && IsInteger(y) && x >= SysGet(76) - w + 40 && y >= SysGet(77) && x <= SysGet(76) + SysGet(78) - 40 && y <= SysGet(77) + SysGet(79) - 30)
        x := r - w - 16, y := b - h - 16
    g.Show("NoActivate x" x " y" y)
    try WinSetRegion("0-0 w" w " h" h " R18-18", g)   ; bo góc
    gBang := g
}

; kéo bảng: bấm vào chỗ trống/chữ (không phải nút) là kéo được cả bảng
KeoBang(wParam, lParam, msg, hwnd) {
    global gBang
    if !IsObject(gBang) || NutBang.Has(hwnd)
        return
    if (hwnd = gBang.Hwnd || DllCall("GetAncestor", "Ptr", hwnd, "UInt", 2, "Ptr") = gBang.Hwnd) {
        PostMessage(0xA1, 2, , , "ahk_id " gBang.Hwnd)   ; WM_NCLBUTTONDOWN, HTCAPTION
        return 0
    }
}
XongKeo(wParam, lParam, msg, hwnd) {
    global gBang
    if IsObject(gBang) && hwnd = gBang.Hwnd
        LuuViTri()
}
OnMessage(0x0201, KeoBang)
OnMessage(0x0232, XongKeo)   ; WM_EXITSIZEMOVE

; ---------- cửa sổ lịch sử ----------
MoLichSu(*) {
    global LvLS
    if !FileExist(LICH_SU) {
        MsgBox("Chưa có lần lưu nào được ghi.", "Theo dõi sơ đồ")
        return
    }
    try DamBaoDauLS()   ; file cũ: thêm cột mới trước khi hiện
    g := Gui("+Resize", "Lịch sử sơ đồ")
    g.SetFont("s9", "Segoe UI")
    ; cột cuối (ẩn) = số dòng trong file, để xoá đúng dòng
    lv := g.AddListView("w900 r25 Grid", ["Thời gian", "Tên sơ đồ", "Khổ (m)", "Dài (m)", "Hiệu suất (%)", "Số SP", "Size", "File", "Chưa đặt", "Loại", "Định mức (m/SP)", "Định mức (yd/SP)", "Trạng thái", "#"])
    LvLS := lv
    g.OnEvent("Close", DongCuaSoLS)
    NapLichSu(lv)
    g.AddButton("xm", "Chép cho tab Báo cáo").OnEvent("Click", (*) => ChepBaoCao(lv))
    g.AddButton("x+8", "Mở bằng Excel").OnEvent("Click", (*) => Run('"' LICH_SU '"'))
    g.AddButton("x+24", "Xoá dòng đã chọn (Delete)").OnEvent("Click", (*) => XoaDongChon(lv))
    g.AddButton("x+8", "Xoá hết lịch sử").OnEvent("Click", (*) => XoaHetLichSu(lv))
    g.OnEvent("Size", (gg, mm, w, h) => (mm = -1 ? 0 : lv.Move(, , w - 20, h - 50)))
    HotIfWinActive("ahk_id " g.Hwnd)
    Hotkey("Delete", (*) => XoaDongChon(lv), "On")
    HotIfWinActive()
    g.Show()
}
NapLichSu(lv) {
    lv.Delete()
    if FileExist(LICH_SU)
        Loop Read, LICH_SU {
            if (A_Index = 1)
                continue
            c := StrSplit(A_LoopReadLine, "`t")
            if (c.Length >= 8) {
                while (c.Length < 13)
                    c.Push("")
                c.Push(A_Index)
                lv.Insert(1, , c*)
            }
        }
    Loop 13
        lv.ModifyCol(A_Index, "AutoHdr")
    lv.ModifyCol(8, 120)
    lv.ModifyCol(14, 0)
    for i in [3, 4, 5, 6]
        lv.ModifyCol(i, "Float")
}
XoaDongChon(lv) {
    bo := Map(), r := 0
    while (r := lv.GetNext(r))
        bo[Integer(lv.GetText(r, 14))] := 1
    if !bo.Count {
        ToolTip("Chọn dòng cần xoá trước (giữ Ctrl hoặc Shift để chọn nhiều dòng).")
        SetTimer(() => ToolTip(), -2500)
        return
    }
    if MsgBox("Xoá " bo.Count " dòng đã chọn khỏi lịch sử?`n(Chỉ xoá trong lịch sử, file sơ đồ .PLX không bị đụng tới.)", "Theo dõi sơ đồ", "YesNo Icon? 262144") != "Yes"
        return
    giu := ""
    Loop Read, LICH_SU
        if !bo.Has(A_Index)
            giu .= A_LoopReadLine "`r`n"
    GhiLaiLichSu(giu)
    NapLichSu(lv)
}
XoaHetLichSu(lv) {
    if MsgBox("Xoá HẾT lịch sử sơ đồ?`n(File sơ đồ .PLX không bị đụng tới.)", "Theo dõi sơ đồ", "YesNo Icon! Default2 262144") != "Yes"
        return
    dau := ""
    Loop Read, LICH_SU {
        dau := A_LoopReadLine "`r`n"
        break
    }
    GhiLaiLichSu(dau)
    NapLichSu(lv)
}
GhiLaiLichSu(noiDung) {
    Critical
    ; ghi file tạm rồi thay, để không mất lịch sử nếu đang ghi dở
    tam := LICH_SU ".tmp"
    try FileDelete(tam)
    FileAppend(noiDung, tam, "UTF-8-RAW")
    FileMove(tam, LICH_SU, true)
}
; chỉ lấy lần lưu MỚI NHẤT của mỗi sơ đồ, đúng thứ tự cột tab Báo cáo: tên, khổ, dài, hiệu suất, số SP
ChepBaoCao(lv) {
    da := Map(), s := ""
    Loop lv.GetCount() {
        ten := lv.GetText(A_Index, 2)
        if da.Has(ten)
            continue
        da[ten] := 1
        s .= ten "`t" lv.GetText(A_Index, 3) "`t" lv.GetText(A_Index, 4) "`t" lv.GetText(A_Index, 5) "`t" lv.GetText(A_Index, 6) "`r`n"
    }
    A_Clipboard := s
    ToolTip("Đã chép " da.Count " sơ đồ. Dán vào tab Báo cáo → Dán danh sách.")
    SetTimer(() => ToolTip(), -2500)
}

; ---------- khay hệ thống ----------
ThemThuMuc(*) {
    d := DirSelect(, 0, "Chọn thư mục chứa sơ đồ (.PLX) cần canh")
    if (d = "")
        return
    ds := ThuMuc()
    for t in ds
        if (t = d)
            return
    ds.Push(d)
    LuuThuMuc(ds)
    Quet(false)
    TrayTip("Đang canh: " d, "Theo dõi sơ đồ")
}
BoThuMuc(*) {
    ds := ThuMuc()
    if !ds.Length
        return
    s := ""
    for i, t in ds
        s .= i ". " t "`n"
    r := InputBox("Gõ số thứ tự thư mục muốn bỏ:`n`n" s, "Bỏ thư mục canh", "w520 h" (160 + 18 * ds.Length))
    if (r.Result = "OK" && IsInteger(r.Value) && r.Value >= 1 && r.Value <= ds.Length)
        ds.RemoveAt(r.Value), LuuThuMuc(ds)
}
LuuThuMuc(ds) {
    s := ""
    for t in ds
        s .= (A_Index > 1 ? "|" : "") t
    IniWrite(s, INI, "chung", "thu_muc")
}
DatMucTieu(*) {
    r := InputBox("Hiệu suất mục tiêu (%):", "Theo dõi sơ đồ", "w260 h120", MucTieu())
    if (r.Result = "OK" && IsNumber(r.Value))
        IniWrite(r.Value, INI, "chung", "muc_tieu")
}
MoiNhat(hien := true, *) {
    global XemTay
    ; lấy sơ đồ lưu gần nhất trong các thư mục canh
    moi := "", tMoi := 0
    for goc in ThuMuc()
        Loop Files, goc "\*.plx", "R"
            if (A_LoopFileTimeModified > tMoi)
                tMoi := A_LoopFileTimeModified, moi := A_LoopFileFullPath
    if (moi = "") {
        if hien
            MsgBox("Chưa có thư mục canh hoặc thư mục chưa có file .PLX.", "Theo dõi sơ đồ")
        return
    }
    if (kq := DocPLX(moi)) {
        if hien
            XemTay := true
        if (hien && CheDo() = "an")
            IniWrite("day", INI, "bang", "che_do")
        HienBang(kq, 0)
    }
}

A_IconTip := "Theo dõi sơ đồ Diamino · bản " CNS_PhienBanMay()
tray := A_TrayMenu
tray.Delete()
tray.Add("Xem lịch sử sơ đồ", MoLichSu)
tray.Add("Hiện / ẩn bảng số liệu  (Ctrl+Alt+D)", BatTatBang)
tray.Add("Hiện sơ đồ lưu gần nhất", MoiNhat.Bind(true))
tray.Add("Đọc số trên màn hình (chưa lưu)", ChonDocMH)
if DocMHBat()
    tray.Check("Đọc số trên màn hình (chưa lưu)")
tray.Add("Ghi nhật ký đọc màn hình (để gửi Claude)", ChonNhatKyMH)
if IniRead(INI, "man_hinh", "nhat_ky", "0") = "1"
    tray.Check("Ghi nhật ký đọc màn hình (để gửi Claude)")
tray.Add()
tray.Add("Chỉ hiện bảng khi mở Diamino", ChonChiKhiDiamino)
if ChiKhiDiamino()
    tray.Check("Chỉ hiện bảng khi mở Diamino")
tray.Add("Thêm thư mục canh…", ThemThuMuc)
tray.Add("Bỏ thư mục canh…", BoThuMuc)
tray.Add("Đặt hiệu suất mục tiêu…", DatMucTieu)
tray.Add("Khởi động lại tool", (*) => Reload())
tray.Add("Cập nhật bản mới", CNS_KiemTra.Bind(false))
tray.Add("Đang dùng bản " CNS_PhienBanMay(), (*) => 0)
tray.Disable("Đang dùng bản " CNS_PhienBanMay())
tray.Add()
tray.Add("Thoát", (*) => ExitApp())
tray.Default := "Xem lịch sử sơ đồ"

Quet(false)
MoiNhat(false)
; tắt các bản "Theo dõi sơ đồ" khác còn sót (vd bản cũ bị treo lúc tự cập nhật) để chỉ còn 1 bảng
TatBanKhac() {
    if (A_ScriptName != "theo-doi-so-do.ahk" && A_ScriptName != "TheoDoiSoDo.exe")
        return   ; đang chạy trong bản thử: không đụng tới tool thật
    toi := DllCall("GetCurrentProcessId")
    try for p in ComObjGet("winmgmts:").ExecQuery("SELECT ProcessId, CommandLine FROM Win32_Process WHERE Name LIKE 'AutoHotkey%' OR Name = 'TheoDoiSoDo.exe'")
        if (p.ProcessId != toi && (InStr(p.CommandLine, "theo-doi-so-do.ahk") || InStr(p.CommandLine, "TheoDoiSoDo.exe")))
            try ProcessClose(p.ProcessId)
}
SetTimer(TatBanKhac, -1500)
SetTimer(Quet, 2000)
SetTimer(TheoDiamino, 1000)
SetTimer(DocManHinh, 1000)
; danh mục file .PLX: lập ngầm khi chưa có hoặc đã cũ hơn 12 giờ
if !FileExist(CHI_MUC) || DateDiff(A_Now, FileGetTime(CHI_MUC), "Hours") >= 12
    LapChiMuc()
CNS_SauKhiMo()
TrayTip("Bảng số liệu sẽ hiện khi anh mở Diamino và tự bám theo sơ đồ đang mở. Ctrl+Alt+D: hiện/ẩn bảng.", "Theo dõi sơ đồ")
