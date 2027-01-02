#Requires AutoHotkey v2.0
#SingleInstance Force
; bấm lệnh cho nhanh: bỏ các khoảng chờ mặc định của AutoHotkey
; (mặc định chờ 100 ms sau mỗi lần đưa cửa sổ lên/dời thanh, 10 ms mỗi phím/chuột)
SetWinDelay(0)
SetControlDelay(0)
SetMouseDelay(0)
SetKeyDelay(0, 15)
try ProcessSetPriority("AboveNormal")
Persistent
; ============================================================
;  THANH CÔNG CỤ MODARIS
;  Một thanh nhỏ bám theo cửa sổ Modaris (mặc định nổi trên thanh tiêu đề, đã chạy thử trên V8R5).
;  Chế độ "Gắn vào trong" (menu khay) bị Modaris V8R5 vẽ đè nên không bật mặc định.
;   ⋮⋮  kéo để dời thanh (vị trí được nhớ, tính theo cạnh phải Modaris)
;   🔍  tìm lệnh theo tên tiếng Việt hoặc tiếng Anh (cũng mở bằng Ctrl+Space trong Modaris)
;   Σ   máy tính inch: inch 16/32/10, cm, cộng theo size, nhảy size, độ co, chia nút (Ctrl+Shift+F), xem may-tinh-inch.ahk
;   F1…F8, Khác  menu lệnh theo nhóm, tên tiếng Việt + phím tắt; chọn là Modaris chạy
;   các nút ghim  lệnh hay dùng, bấm 1 lần là chạy; chuột phải để dời / bỏ
;  Ghim lệnh: mở 🔍, chuột phải vào lệnh (hoặc Ctrl+Enter).
;  Bấm vào thanh KHÔNG lấy mất con trỏ của Modaris.
;  Dữ liệu: du-lieu-modaris.tsv (cạnh file này, hoặc file mới nhất trong Downloads
;  do tool Tra Modaris xuất: ⚙ Cài đặt → "Xuất cho Bảng lệnh nổi").
;  Thay cho bang-lenh-modaris.ahk (đừng chạy cả hai cùng lúc).
; ============================================================

; ----- Số bản của file này: mỗi lần ra bản mới phải đổi cùng dòng 1 của phien-ban.txt -----
BAN_DANG_DUNG := "2027010201"

; ----- Cài đặt (sửa được) -----
PHIM_MO := "^Space"                , PHIM_MO_DOC := "Ctrl+Space"           ; mở ô tìm lệnh
PHIM_THANH := "^+Space"            , PHIM_THANH_DOC := "Ctrl+Shift+Space"  ; ẩn / hiện thanh
MODARIS_EXE := "Modaris.exe"       ; đổi nếu tên chương trình Modaris khác
; Nhóm cửa sổ dùng làm điều kiện cho phím tắt. KHÔNG dùng HotIf(hàm) cho phím tắt: với HotIf(hàm), mỗi lần
; gõ phím Windows phải đợi script trả lời (tới 1 giây nếu script đang bận), và chuột đi chung luồng nên khựng theo.
GroupAdd("NhomModaris", "ahk_exe " MODARIS_EXE)
GHI_NHAT_KY := false               ; true = ghi nhật ký bấm nút vào nhat-ky.txt (để dò lỗi)
BAM_NUT := true                    ; true = bấm thẳng vào nút lệnh của Modaris (chạy cả lệnh chưa có phím tắt)
SONG_NGU := true                   ; true = nút và menu hiện cả tên tiếng Anh gốc của Modaris
NUT_RONG := 104                    ; độ rộng mỗi nút ghim
NUT_CAO := 24
TOI_DA_RONG_GHIM := 0              ; bề ngang tối đa cho cụm lệnh ghim (px); 0 = tự lấy hết bề ngang cửa sổ Modaris
TOI_DA_GHIM := 40
SO_HAY_DUNG := 20                  ; số lệnh hiện trong mục ★ Hay dùng
SO_DONG := 14                      ; số dòng trong ô tìm lệnh

; ----- Nút lệnh Modaris V8R5: mã lệnh trong dữ liệu → tên khung ButtonCommand[…] -----
NUT_MODARIS := Map(
    "F1|Points|Slider", "pointparam"
    , "F1|Points|Developed", "pointcurvi"
    , "F1|Points|Developed Series", "seriedev"
    , "F1|Points|Linked", "ptdeport"
    , "F1|Points|Intersection", "inter"
    , "F1|Points|Add Point", "ajpt"
    , "F1|Points|Relative point", "ajptrelat"
    , "F1|Points|Ali 2Pts", "ali2p"
    , "F1|Points|Ali 3Pts", "ali3p"
    , "F1|Points|Division", "x4"
    , "F1|Lines|Straight", "droite"
    , "F1|Lines|Parallel", "i"
    , "F1|Lines|Slanted", "pseudo_par2"
    , "F1|Lines|Bezier", "j"
    , "F1|Lines|Semicircular", "k"
    , "F1|Lines|Trace", "digittrace"
    , "F1|Lines|Sym. Axis", "n"
    , "F1|Lines|Symmetrize", "o"
    , "F1|Lines|Rot. Axis", "rotation_axe"
    , "F1|Lines|Rotate", "rotation"
    , "F1|Lines|Duplicate", "copie"
    , "F1|Lines|Sequence Division", "x5"
    , "F1|Lines|Digit", "racdigit"
    , "F1|Lines|Recover Digit.", "digit"
    , "F2|Notches|Notch", "addcran"
    , "F2|Notches|Orientation", "orient"
    , "F2|Notches|Force Notch Projection", "changeorientcran"
    , "F2|Notches|Bisecting Line", "bissec"
    , "F2|Notches|Perpendicular", "perpan"
    , "F2|Notches|Inside/Outside Notch", "crext"
    , "F2|Notches|Marking", "setmrq"
    , "F2|Notches|Grain/Cross Marking", "mrqdftr"
    , "F2|Tools|Rectangle", "v"
    , "F2|Tools|Circle", "w"
    , "F2|Tools|Oval", "x3"
    , "F2|Tools|Slotted Hole", "mortaise"
    , "F2|Tools|Arc Arrow", "x1"
    , "F2|Tools|Arc Radius", "x2"
    , "F2|Tools|Tangent Arc", "cercletangent"
    , "F2|Tools|2 Circles Tangent", "tg2c"
    , "F3|Point Modification|Reshape", "b"
    , "F3|Point Modification|Section", "section"
    , "F3|Point Modification|Merge", "fuscrb"
    , "F3|Point Modification|Attach", "accrpt"
    , "F3|Point Modification|Detach", "decrpt"
    , "F3|Point Modification|Insert Point", "inspt"
    , "F3|Point Modification|Link", "contr"
    , "F3|Point Modification|Link seam val.", "valcoutdep"
    , "F3|Point Modification|Link to a Constant Measure", "contr_mesure_constante"
    , "F3|Point Modification|Link seam val. to const. meas.", "valcoutdepconst"
    , "F3|Point Modification|Constraint by Measure", "contr_mesure"
    , "F3|Point Modification|Delete Constraint", "supctrt"
    , "F3|Pins|Pin", "fm4"
    , "F3|Pins|Pin Graded Pts", "pv4"
    , "F3|Pins|Pin Characts. Pts", "epcar"
    , "F3|Pins|Pin Ends", "pv5"
    , "F3|Pins|Remove Pin", "fm5"
    , "F4|Industrialisation|Line Seam", "cout_crb"
    , "F4|Industrialisation|Del. Line Seam Val.", "sup_cout_crb"
    , "F4|Industrialisation|Piece Seam", "l"
    , "F4|Industrialisation|Del. Piece Seam Val.", "sup_cout_pce"
    , "F4|Industrialisation|Fusing Value", "val_thermo"
    , "F4|Industrialisation|Del. Fusing Val.", "sup_thermo_pce"
    , "F4|Industrialisation|Axis", "repdf"
    , "F4|Industrialisation|Add Corner", "addcoin"
    , "F4|Industrialisation|Delete Corner", "supprcoin"
    , "F4|Industrialisation|Change Corner", "chgco"
    , "F4|Industrialisation|Report Corners", "repcos"
    , "F4|Industrialisation|Perpend. Height Constraint", "perpheightconstraint"
    , "F4|Industrialisation|Exchange Data", "exchpie"
    , "F4|Industrialisation|Swap Piece's Name", "exchname"
    , "F4|Industrialisation|Pattern Hook Hole", "troucart"
    , "F5|Derived Pieces|Cut Straight", "fm1"
    , "F5|Derived Pieces|Cut 2Pts", "fm0"
    , "F5|Derived Pieces|Cut Plot", "fm2"
    , "F5|Derived Pieces|Join", "fusion"
    , "F5|Derived Pieces|Sym 2Pts", "sym2pt"
    , "F5|Folds|Effective Pleat", "creerplieff"
    , "F5|Folds|Create Pleat", "creerpli"
    , "F5|Folds|Rotating Dart", "rotpince"
    , "F5|Folds|Dart Cap", "creerchap"
    , "F5|Folds|Dep. Dart Cap", "creerchapvirt"
    , "F5|Folds|Change Fold Notches", "setcranpli"
    , "F5|Folds|Refine Smoothing", "lissagepli"
    , "F5|CAM|Add Knife Action", "ptatt"
    , "F5|CAM|Remove Knife Action", "suppptatt"
    , "F5|CAM|First Knife Action", "chgnumactlame"
    , "F5|CAM|Change Knife Direction", "chgsensactlame"
    , "F5|CAM|Inhibit Line Cut", "ptnocut"
    , "F5|CAM|Erase Inhibit Cut", "supp_nocutline"
    , "F5|CAM|Quality Area", "zone_qual"
    , "F6|Grading Control|Control", "p"
    , "F6|Grading Control|Nest", "planche"
    , "F6|Grading Control|Complex nest", "pcmplx"
    , "F6|Grading Control|Packing", "q"
    , "F6|Grading Control|Eff. Packing", "tas_ef"
    , "F6|Grading Control|Orient. 2pts", "tas_ef_2pts"
    , "F7|Evolution System|Add C.S.", "fm6"
    , "F7|Evolution System|Del C.S.", "fm7"
    , "F7|Evolution System|Add. Size to Prod.", "ajtap"
    , "F7|Evolution System|Del. Size to Prod.", "suptap"
    , "F7|Evolution System|Add[..] Size to Prod.", "ajtapinterv"
    , "F7|Evolution System|Break", "setcass"
    , "F7|Evolution System|Imp. EVT", "chtev"
    , "F7|Evolution System|Rep. EVT", "afftev"
    , "F7|Evolution System|Save EVT Num", "svtevnum"
    , "F7|Evolution System|Save EVT Alpha", "svtevalpha"
    , "F7|Evolution System|Delete EVT", "sup_cev"
    , "F7|Evolution System|numeric EVT", "tev2num"
    , "F7|Evolution System|alpha EVT", "tev2alp"
    , "F7|Evolution System|Pattern sizes link", "patsize"
    , "F7|Nest Modification|Size Grouping", "grpmt_t"
    , "F7|Nest Modification|Basic Size Slide", "glibas"
    , "F7|Nest Modification|Basic size Modification", "modbase"
    , "F7|Nest Modification|Nest Merge", "fus_planche"
    , "F7|Nest Modification|Rename Sizes", "rentail"
    , "F3|Deletion · Line Modification|Deletion", "suppr"
    , "F3|Deletion · Line Modification|Move", "fm3"
    , "F3|Deletion · Line Modification|Stretch", "pivot"
    , "F3|Deletion · Line Modification|Lengthen", "allon"
    , "F3|Deletion · Line Modification|Adjust 2 Lines", "aju"
    , "F3|Deletion · Line Modification|Len.Str.Line", "allon_dr"
    , "F3|Deletion · Line Modification|Simplify", "simplif"
    , "F3|Deletion · Line Modification|Shrinkage", "retrait"
    , "F3|Deletion · Line Modification|Intersect Dep. Parall.", "ajust_para"
    , "F2|Orientation|X Sym", "comsymx"
    , "F2|Orientation|Y Sym", "comsymy"
    , "F2|Orientation|30°/-30°", "comrot30"
    , "F2|Orientation|45°/-45°", "comrot45"
    , "F2|Orientation|90°/-90°", "comrot90"
    , "F2|Orientation|180°/0°", "comrot180"
    , "F2|Orientation|Rotation 2pts", "comrot2pt"
    , "F4|Piece|Seam", "m"
    , "F4|Piece|Cut", "mz"
    , "F4|Piece|Imp. Pce", "imp_obj"
    , "F4|Piece|Exp. Pce", "exp_obj"
    , "F4|Piece|Imp. Txt", "imp_txt"
    , "F4|Piece|Exp. Txt", "exp_txt"
    , "F4|Piece|Channel", "setcanal"
    , "F4|Piece|Not Channel", "unsetcanal"
    , "F4|Piece|Internal Cut.", "selpathintern"
    , "F4|Piece|Man. Seam Extr.", "selpathfini"
    , "F4|Piece|Man. Cut Extr.", "selpath"
    , "F4|Piece|Seam Creation", "cvfini"
    , "F4|Piece|Cut Creation", "cvdecoupe"
    , "F6|Grading Modification · Rules|Free Grading", "supgrad"
    , "F6|Grading Modification · Rules|Linearize", "lingrad"
    , "F6|Grading Modification · Rules|ReportX", "repx"
    , "F6|Grading Modification · Rules|ReportY", "repy"
    , "F6|Grading Modification · Rules|Equate", "repxy"
    , "F6|Grading Modification · Rules|Cancel. Grading", "sup1grad"
    , "F6|Grading Modification · Rules|GraPro", "fm12"
    , "F6|Grading Modification · Rules|Pro 2Pts", "fm13"
    , "F6|Grading Modification · Rules|GraRot", "grarot"
    , "F6|Grading Modification · Rules|Oriented Grading", "grador"
    , "F6|Grading Modification · Rules|XSym", "fm8"
    , "F6|Grading Modification · Rules|YSym", "fm9"
    , "F6|Grading Modification · Rules|Rot45°", "fm10"
    , "F6|Grading Modification · Rules|Rot90°", "fm11"
    , "F6|Grading Modification · Rules|Sequence Report", "fm14"
    , "F6|Grading Modification · Rules|Pantograph", "pant"
    , "F6|Grading Modification · Rules|Load Rule", "loreg"
    , "F6|Grading Modification · Rules|Save Rule", "genereg"
    , "F8|Measurements · Dynamic|Spreadsheet", "ctrl11"
    , "F8|Measurements · Dynamic|Length", "ctrl12"
    , "F8|Measurements · Dynamic|Angle", "ctrl15"
    , "F8|Measurements · Dynamic|Area", "ctrl13"
    , "F8|Measurements · Dynamic|Perimeter", "ctrl14"
    , "F8|Measurements · Dynamic|Seam Length", "mesfin"
    , "F8|Measurements · Dynamic|Length Measurement", "mesldyn"
    , "F8|Measurements · Dynamic|Create measurement", "mescremesfin"
    , "F8|Measurements · Dynamic|Angle Measurement", "mesangledyn"
    , "F8|Measurements · Dynamic|Create Measurement Chart", "barem"
    , "F8|Measurements · Dynamic|Charts Manager", "mcm"
    , "F8|Measurements · Dynamic|Add Measurement", "mesbar"
    , "F8|Measurements · Dynamic|Nest Transfer", "pl2bar"
    , "F8|Assembly · Variants|Stack", "empiler"
    , "F8|Assembly · Variants|Marry", "marierfeuil"
    , "F8|Assembly · Variants|Assemble", "montage"
    , "F8|Assembly · Variants|Select Marriages", "selmar"
    , "F8|Assembly · Variants|Marriages Grouping", "grmar"
    , "F8|Assembly · Variants|Marriages Ungrouping", "dgrmar"
    , "F8|Assembly · Variants|Move Marriages", "deplmar"
    , "F8|Assembly · Variants|Rotate Marriages", "bascmar"
    , "F8|Assembly · Variants|Walking Pcs.", "balustr"
    , "F8|Assembly · Variants|Divorce", "divorcerfeuil"
    , "F8|Assembly · Variants|Add Mark.", "ajoutmrqmar"
    , "F8|Assembly · Variants|Variant", "new_var"
    , "F8|Assembly · Variants|Create Pce Article", "ajout_art"
    , "F8|Assembly · Variants|Choose Piece", "assoc_art"
    , "F8|Assembly · Variants|Quick Estimate", "quick_conso"
    ; --- bổ sung 2026-12-09 từ file cấu hình LSModconf ---
    , "F2|Orientation|-30°", "comrot330"
    , "F2|Orientation|-45°", "comrot315"
    , "F2|Orientation|-90°", "comrot270"
    , "F2|Orientation|0°", "comresetrot"
    , "F4|Piece|Exchange", "swap"
    , "F4|Piece|Piece Shrink Adjust", "ajustretpce"
    , "F8|Variants|Quick Estimate History", "quick_conso_histo"
    , "~F1|Modaris 3D|Set as 3D", "settype_internal"
    , "~F1|Modaris 3D|Unset 3D Attribute", "unsettype_internal"
    , "~F1|Modaris 3D|Desk of Stitches", "cout_view"
    , "~F1|Modaris 3D|Create Piece to Stitch", "create_pac"
    , "~F1|Modaris 3D|Imprints Display", "visu_ajust"
    , "~F1|Modaris 3D|Delete Imprints", "supp_ajust"
    , "~F1|Modaris 3D|Check 3D Fitting", "simul_3d"
    , "~F1|Logos|Apply Logo", "importlogo"
    , "~F1|Logos|Modify Reference Point", "modiflogo"
    , "~F1|Nomenclature|Paste Name", "btn_coller"
    , "~F1|Nomenclature|Leading Point", "rdptprinc"
    , "~F1|Nomenclature|Unnamed Point", "denommept"
    , "~F1|Nomenclature|field Duplicate", "reportchps"
    , "~F1|Nomenclature|Copy Name", "btn_copier"
    , "~F1|Alterations|Create Alteration", "modif_mesure_indus"
    , "~F1|Alterations|Save Alteration", "modif_deltas_var"
    , "~F1|Alterations|Apply Alteration", "exec_modif"
)

; ----- Máy tính inch (nút Σ, Ctrl+Shift+F) -----
#Include may-tinh-inch.ahk

; ----- Ô AI: gõ tiếng Việt, AI chọn lệnh (nút 🤖, Ctrl+Shift+A) -----
#Include ai-modaris.ahk

; ----- Chọn tùy chọn trong bảng con (kiểu góc, …) bằng 1 lần bấm -----
#Include bang-con-modaris.ahk

; ----- Tự cập nhật từ GitHub -----
#Include cap-nhat.ahk

; ----- Chỉ chạy 1 thanh: tắt các bản khác (vd. chạy cùng lúc từ thư mục cài và từ Downloads) -----
DetectHiddenWindows(true)
for h in WinGetList("ahk_class AutoHotkey") {
    try {
        p := WinGetPID("ahk_id " h)
        if (p != ProcessExist() && RegExMatch(WinGetTitle("ahk_id " h), "i)thanh-cong-cu-modaris|ThanhCongCuModaris|tao-cong-thuc-quan"))
            ProcessClose(p)
    }
}
DetectHiddenWindows(false)

; ----- Biến chung -----
MODARIS_WIN := "ahk_exe " MODARIS_EXE
FILE_CAI := A_ScriptDir "\thanh-cong-cu-modaris.ini"
; bản sao nút ghim để ngoài thư mục cài: cài lại / cài sang thư mục khác vẫn giữ được nút đã ghim
SAO_LUU_GHIM := A_AppData "\ThanhCongCuModaris\ghim-sao-luu.ini"
LNK_KHOI_DONG := A_Startup "\Thanh cong cu Modaris.lnk"
NHOM := ["F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "~F1", "Menu", "Bảng con", "Khác"]
NHOM_TEN := Map("F1", "Điểm, đường", "F2", "Bấm, hướng, hình", "F3", "Sửa đường, điểm, ghim", "F4", "Đường may, chi tiết"
    , "F5", "Tách, ly, chiết, dao cắt", "F6", "Nhảy cỡ", "F7", "Bảng cỡ EVT", "F8", "Đo, ráp, biến thể", "~F1", "Sửa đổi, 3D, logo, đặt tên"
    , "Menu", "12 menu trên cùng + Creation/Modification/…", "Bảng con", "Tùy chọn con của lệnh (ví dụ Axis → Grain Line 'DF')", "Khác", "Thanh dưới, Macro, Config")
NGAN := Chr(0x2016)                ; ký tự ngăn danh sách ghim trong file .ini

DuLieu := [], TheoMa := Map(), DangHien := [], FileDangDung := "", TgFile := ""
DungNhieu := Map(), Ghim := [], MenuNhom := Map(), NutTip := Map(), NutMa := Map()
HwndM := 0, HwndTruoc := 0, gT := 0, Grip := 0, ThanhHien := false, ViTriCu := "", DangKeo := false

if !FileExist(FILE_CAI)
    try FileAppend("[chung]`nhien=1`n", FILE_CAI, "UTF-16")
BatThanh := IniRead(FILE_CAI, "chung", "hien", "1") = "1"
; GanTrong = true: thanh thành cửa sổ con NẰM TRONG Modaris (như một phần của Modaris)
; GanTrong = false: thanh nổi, bám theo cửa sổ Modaris (an toàn hơn)
GanTrong := IniRead(FILE_CAI, "chung", "gan_trong", "0") = "1"   ; V8R5: chế độ gắn trong bị Modaris vẽ đè, nên mặc định là nổi
Gon := IniRead(FILE_CAI, "chung", "gon", "0") = "1"     ; thanh đang thu gọn
Doc := IniRead(FILE_CAI, "chung", "doc", "0") = "1"     ; thanh đứng dọc
GiaoDien := IniRead(FILE_CAI, "chung", "giao_dien", "toi")   ; toi | sang
SoHang := Integer(IniRead(FILE_CAI, "chung", "so_hang", "1"))   ; số hàng lệnh ghim (1–3)
NutNhom := Map(), TranGhim := []
GapPhai := 0, CachTren := 0, TraiGap := 20, DayNgang := 0, RongModaris := 0
DocViTri()

TatLenh := Map(), gC := 0, lvC := 0, RowMa := [], ChonTam := Map()
NutHwnd := Map(), NutCuaSo := 0, MDungCuoi := 0
PhimRieng := Map(), gK := 0, gDs := 0, lvDs := 0, DsMa := []
TatBanKhac()
NapDuLieu()
DocTat()
DocDem()
DocGhim()
DungMenu()
DungThanh()

; ----- Ô tìm lệnh -----
gP := Gui("+AlwaysOnTop -MinimizeBox +ToolWindow", "Tìm lệnh Modaris  ·  bản " BAN_DANG_DUNG)
gP.SetFont("s11", "Segoe UI")
oTim := gP.Add("Edit", "w720")
SendMessage(0x1501, 1, StrPtr("Gõ tên tiếng Việt hoặc tiếng Anh"), oTim)  ; EM_SETCUEBANNER: chữ mờ khi ô trống
lv := gP.Add("ListView", "w720 r" SO_DONG " -Multi Grid NoSortHdr", ["Tên tiếng Việt", "Phím", "Tên Modaris", "Nhóm · Menu"])
lv.ModifyCol(1, 300), lv.ModifyCol(2, 130), lv.ModifyCol(3, 160), lv.ModifyCol(4, 110)
gP.SetFont("s9")
oGhiChu := gP.Add("Text", "w720 r3", "")
oTim.OnEvent("Change", (*) => Loc())
lv.OnEvent("DoubleClick", (*) => Chay())
lv.OnEvent("ItemFocus", (*) => HienGhiChu())
lv.OnEvent("ContextMenu", (ctl, item, *) => (item ? GhimDong(item) : 0))
gP.OnEvent("Escape", (*) => An())
gP.OnEvent("Close", (*) => An())

; ----- Phím -----
HotIfWinActive("ahk_group NhomModaris")
Hotkey(PHIM_MO, (*) => MoBang())
Hotkey(PHIM_THANH, (*) => PhimThanh())     ; trong Modaris: ẩn / gọi thanh hiện lại chắc chắn
HotIfWinActive("ahk_id " gP.Hwnd)
Hotkey("Up", (*) => Di(-1))
Hotkey("Down", (*) => Di(1))
Hotkey("PgUp", (*) => Di(-SO_DONG))
Hotkey("PgDn", (*) => Di(SO_DONG))
Hotkey("Enter", (*) => Chay())
Hotkey("NumpadEnter", (*) => Chay())
Hotkey("^Enter", (*) => GhimDong(lv.GetNext(0, "F")))
Hotkey("F2", (*) => DatPhimDong(lv.GetNext(0, "F")))
HotIfWinActive()
DocPhimRieng()
CN_SauKhiMo()

OnMessage(0x0201, ChuotXuong)    ; WM_LBUTTONDOWN: kéo thanh / chạy nút ngay khi nhấn xuống
OnMessage(0x0203, ChuotXuong)    ; WM_LBUTTONDBLCLK: bấm 2 lần liền cũng chạy như nhấn thường
OnMessage(0x0200, ChuotDi)       ; WM_MOUSEMOVE: chú thích nút
OnMessage(0x0232, KeoXong)       ; WM_EXITSIZEMOVE: nhớ vị trí
SetTimer(TheoDoi, 60)
SetTimer(DonThanhThua, 3000)

; ----- Độ trễ khi thanh bấm nút lệnh (menu khay → "Độ trễ khi bấm lệnh") -----
; ba số: chờ sau khi rê chuột vào nút, chờ trước khi bấm, chờ sau khi bấm (mili giây)
DO_TRE := Map("nhanh", [0, 10, 0], "vua", [10, 15, 10], "cham", [25, 40, 25])
TEN_DO_TRE := Map("nhanh", "Nhanh nhất (mặc định)", "vua", "Vừa (như bản cũ)", "cham", "Chậm mà chắc (nếu lệnh hay bị trượt)")
DoTre := IniRead(FILE_CAI, "chung", "do_tre", "nhanh")
if !DO_TRE.Has(DoTre)
    DoTre := "nhanh"
PhimGoc := IniRead(FILE_CAI, "chung", "phim_rieng_gui_phim_goc", "1") = "1"
TEN_PHIM_GOC := "Phím tắt riêng không kéo chuột đi (lệnh có phím gốc)"
MenuDoTre := Menu()
for k in ["nhanh", "vua", "cham"]
    MenuDoTre.Add(TEN_DO_TRE[k], DatDoTre.Bind(k), "Radio")
MenuDoTre.Add()
MenuDoTre.Add(TEN_PHIM_GOC, DoiPhimGoc)
VeDoTre()

; ----- Khay hệ thống -----
A_IconTip := "Thanh công cụ Modaris – bản " BAN_DANG_DUNG "`n(bấm vào đây để hiện lại thanh)"
A_TrayMenu.Add()
A_TrayMenu.Add("Đang dùng bản " BAN_DANG_DUNG, CN_KiemTra.Bind(false))   ; bấm vào thì kiểm tra có bản mới hơn không
A_TrayMenu.Add("Hiện lại thanh công cụ", (*) => HienLaiThanh())
A_TrayMenu.Default := "Hiện lại thanh công cụ"
A_TrayMenu.ClickCount := 1          ; bấm 1 lần vào biểu tượng chữ H ở khay là hiện lại thanh
A_TrayMenu.Add("Tìm lệnh", (*) => MoBang())
A_TrayMenu.Add("Máy tính inch (Ctrl+Shift+F)", MT_Mo)
A_TrayMenu.Add("Hỏi AI lệnh Modaris (Ctrl+Shift+A)", AI_Mo)
A_TrayMenu.Add("Cài API key cho ô AI…", AI_CaiKey)
A_TrayMenu.Add("Cập nhật bản mới", CN_KiemTra.Bind(false))
A_TrayMenu.Add("Ẩn / hiện thanh công cụ", (*) => DoiHienThanh())
A_TrayMenu.Add("Thu gọn / mở rộng thanh", DoiGon)
A_TrayMenu.Add("Xoay thanh dọc / ngang", DoiXoay)
A_TrayMenu.Add("Đổi nền sáng / tối", DoiGiaoDien)
A_TrayMenu.Add("Đưa thanh về chỗ mặc định", (*) => DatViTri())
A_TrayMenu.Add("Nạp lại dữ liệu", (*) => (NapDuLieu(), DocGhim(), DungMenu(), DungThanh(), BaoTip("Đã nạp " DuLieu.Length " lệnh từ`n" FileDangDung)))
A_TrayMenu.Add("Chọn chức năng Modaris dùng trên thanh…", MoChon)
A_TrayMenu.Add("Phím tắt riêng của tôi…", MoDsPhim)
A_TrayMenu.Add("Độ trễ khi bấm lệnh", MenuDoTre)
A_TrayMenu.Add("Gắn vào trong cửa sổ Modaris", DoiCheDoGan)
if GanTrong
    A_TrayMenu.Check("Gắn vào trong cửa sổ Modaris")
A_TrayMenu.Add("Tự chạy khi mở máy", BatTatKhoiDong)
if FileExist(LNK_KHOI_DONG)
    A_TrayMenu.Check("Tự chạy khi mở máy")
TrayTip("Thanh công cụ sẽ hiện trên cửa sổ Modaris.`n" PHIM_MO_DOC " = tìm lệnh, " PHIM_THANH_DOC " = ẩn/hiện thanh.`n" DuLieu.Length " lệnh.", "Thanh công cụ Modaris")
return

; ============================================================
;  THANH CÔNG CỤ
; ============================================================
DungThanh() {
    global gT, Grip, ThanhHien, ViTriCu, NutTip, NutMa, NutNhom, TranGhim, DayNgang, RongModaris, GapPhai
    DayNgang := 0
    if gT
        try gT.Destroy()
    ThanhHien := false, ViTriCu := "", NutTip := Map(), NutMa := Map(), NutNhom := Map(), TranGhim := []
    M := MauThanh()
    ; +E0x08000000 = WS_EX_NOACTIVATE: bấm vào thanh không lấy con trỏ của Modaris
    gT := Gui("-Caption +ToolWindow +E0x08000000" (HwndM && !GanTrong ? " +Owner" HwndM : ""), "Thanh công cụ Modaris")
    gT.BackColor := M.nen
    gT.MarginX := 4, gT.MarginY := 3
    gT.SetFont("s9 norm c" M.chu, "Segoe UI")
    H := 24, WD := 210                          ; cao mỗi nút; bề ngang khi đứng dọc
    L := {x: 4, y: 3, w: 0}
    xuong := () => (L.x := 4, L.y += H + 3)     ; dọc: sang hàng mới

    ; ⋮ kéo để dời thanh
    if Doc
        Grip := gT.Add("Text", "x4 y3 w" WD " h10 Center Background" M.nen " c" M.mo, "⋯⋯⋯")
    else
        Grip := gT.Add("Text", "x4 y3 w10 h" H " Center +0x200 Background" M.nen " c" M.mo, "⋮")
    NutTip[Grip.Hwnd] := "Kéo để dời thanh công cụ. Chuột phải: thêm tùy chọn"
    if Doc
        L.y := 16
    else
        L.x := 16

    ; thu gọn
    if Gon {
        b := ThemO(L, (Doc ? "▼" : "▶") "  Modaris", 0, H, M.chip, M.nhom, "s9 bold")
        NutBam(b, [b], M.chip, (*) => DoiGon(), "Mở rộng thanh công cụ")
        HoanTat()
        return
    }

    ; cụm công cụ
    for x in [["◀", (*) => DoiGon(), "Thu gọn thanh công cụ"]
            , [Chr(0xE721), (*) => MoBang(true), "Tìm lệnh theo tên tiếng Việt hoặc tiếng Anh (" PHIM_MO_DOC ")"]
            , ["Σ", MT_Mo, "Máy tính inch: bấm lần nữa để đóng (Ctrl+Shift+F)"]
            , [Chr(0xE99A), AI_Mo, "Hỏi AI: gõ tiếng Việt việc cần làm, AI chọn lệnh Modaris (Ctrl+Shift+A)"]
            , [Chr(0xE8FD), MoBangConHienTai, "Bảng con của lệnh đang dùng (kiểu góc, tùy chọn…): bấm để chọn, khỏi bấm giữ góc ⌐ ở thanh dưới"]] {
        b := ThemO(L, x[1], 28, H, M.nen, M.chu, x[1] = "Σ" ? "s10 bold" : x[1] = "◀" ? "" : "s10 norm", , , x[1] = "Σ" || x[1] = "◀" ? "" : "Segoe MDL2 Assets")
        NutBam(b, [b], M.nen, x[2], x[3])
        L.x += 28 + 1
    }
    ; ★ Hay dùng: các lệnh anh bấm nhiều nhất, tự xếp theo số lần dùng
    b := ThemO(L, "★ Hay dùng", 0, H, M.nen, M.sao, "s9 bold", 7)
    NutBam(b, [b], M.nen, MenuHayDung, "Các lệnh anh dùng nhiều nhất (tự xếp theo số lần bấm)")
    L.x += L.w + 1
    ThemVach(L, H, M)

    ; cụm nhóm F1…F8
    soCot := 5, rongNhom := (WD - (soCot - 1) * 2) // soCot, i := 0
    if Doc
        xuong()
    for nh in NHOM {
        if !MenuNhom.Has(nh)
            continue
        nhan := nh = "Bảng con" ? "B.con" : nh = "Menu" ? "☰" : nh
        if Doc {
            if (i && Mod(i, soCot) = 0)
                xuong()
            b := ThemO(L, nhan, rongNhom, H, M.chip, M.nhom, "s9 bold")
            L.x += rongNhom + 2, i++
        } else {
            b := ThemO(L, nhan, 0, H, M.nen, M.nhom, "s9 bold", 10)
            L.x += L.w + 1
        }
        NutBam(b, [b], Doc ? M.chip : M.nen, HienMenuNhom.Bind(nh), nh " · " NHOM_TEN[nh])
    }
    ThemVach(L, H, M)

    ; nằm ngang: hàng 1 = nút công cụ + menu, lệnh ghim xuống các hàng dưới
    rongMenu := L.x
    if (!Doc && !Gon)
        L.x := 4, L.y += H + 3
    ; cụm lệnh ghim: tự giãn theo tên, dư thì dồn vào nút »
    x0 := L.x, y0 := L.y, hang := 1, coGhim := false
    rongGhim := TOI_DA_RONG_GHIM
    if !rongGhim {
        rongGhim := 600
        try {
            if GanTrong
                WinGetClientPos(, , &mw, , "ahk_id " HwndM)
            else
                WinGetPos(, , &mw, , "ahk_id " HwndM)
            RongModaris := mw
            ; nằm ngang: thanh trải từ mép trái (TraiGap) tới sát mép phải cửa sổ Modaris,
            ; nhưng không vượt quá mép phải màn hình đang chứa thanh
            DayNgang := Max(500, mw - TraiGap - 8)
            if !GanTrong {
                WinGetPos(&mx, &my, , , "ahk_id " HwndM)
                if (WinGetMinMax("ahk_id " HwndM) = 1)
                    my += 8
                ManPhai := MepPhaiManHinh(mx + TraiGap + 10, my + CachTren + 10)
                if ManPhai
                    DayNgang := Max(500, Min(DayNgang, ManPhai - (mx + TraiGap) - 8))
            }
            ; hàng lệnh ghim dài cỡ hàng menu (ít nhất 1100), không quá mép phải Modaris / màn hình
            rongGhim := Max(400, Min(Max(rongMenu, 1400), DayNgang) - x0 - 30)
        }
    }
    for ma in Ghim {
        if (!TheoMa.Has(ma) || TatLenh.Has(ma))
            continue
        c := TheoMa[ma]
        tip := c.vi "  [" PhimDoc(c.phim) "]" (PhimCua(c.ma) != "" ? "  · phím riêng: " TenPhim(PhimCua(c.ma)) : "") "`n" c.nhom " › " c.menu " › " c.en "`nChuột phải: dời / bỏ khỏi thanh"
        if Doc {
            xuong()
            rv := SONG_NGU ? Round(WD * 0.56) : WD
            a := ThemO(L, " " Cat(c.vi, 24), rv, H, M.chip, M.chu, "", 0, "Left")
            ds := [a]
            if SONG_NGU {
                L.x += rv
                ds.Push(ThemO(L, Cat(c.en, 18) " ", WD - rv, H, M.chip, M.phu, "s8", 0, "Right"))
            }
        } else {
            if (TranGhim.Length) {          ; đã tràn: các lệnh sau vào »
                TranGhim.Push(ma)
                continue
            }
            xa := L.x
            ds := [ThemO(L, Cat(c.vi, 26), 0, H, M.chip, M.chu, "", SONG_NGU ? 8 : 12)]
            L.x += L.w
            if SONG_NGU {
                ds.Push(ThemO(L, Cat(c.en, 22), 0, H, M.chip, M.phu, "s8", 6))
                L.x += L.w
            }
            if (coGhim && L.x - x0 > rongGhim) {   ; hết chỗ hàng này
                rongNut := L.x - xa
                if (hang < Max(SoHang, 4)) {     ; tự thêm dòng cho đủ hết lệnh ghim (tối đa 4 dòng)                  ; xuống hàng mới, dời nút về đầu hàng
                    hang++, L.y += H + 3, L.x := x0
                    for o in ds {
                        o.GetPos(&ox)
                        o.Move(x0 + ox - xa, L.y)
                    }
                    L.x := x0 + rongNut
                } else {                              ; hết hàng: ẩn nút này, cho vào »
                    for o in ds
                        o.Visible := false
                    L.x := xa
                    TranGhim.Push(ma)
                    continue
                }
            }
            L.x += 3
        }
        coGhim := true
        for o in ds
            NutMa[o.Hwnd] := ma
        NutBam(ds[1], ds, M.chip, BamLenh.Bind(ma), tip)
    }
    if TranGhim.Length {
        b := ThemO(L, "»", 24, H, M.nen, M.nhom, "s10 bold")
        NutBam(b, [b], M.nen, MenuTran, "Còn " TranGhim.Length " lệnh ghim nữa")
    } else if !coGhim {
        if Doc
            xuong()
        gT.SetFont("s8 norm")
        gT.Add("Text", "x" L.x " y" L.y " h" H " +0x200 Background" M.nen " c" M.phu, Doc ? "Ghim lệnh: 🔍 → chuột phải" : "Ghim lệnh hay dùng: 🔍 → chuột phải vào lệnh")
        gT.SetFont("s9 norm c" M.chu)
    }
    HoanTat()
}

; thêm một ô chữ phẳng tại L.x, L.y; rong = 0 thì tự giãn theo chữ (cộng đệm 2 bên)
ThemO(L, chu, rong, cao, nen, mau, font := "", dem := 8, canh := "Center", tenFont := "") {
    if (font != "")
        gT.SetFont(font, tenFont != "" ? tenFont : "Segoe UI")
    o := gT.Add("Text", "x" L.x " y" L.y (rong ? " w" rong : "") " h" cao " +0x200 " canh " Background" nen " c" mau, StrReplace(chu, "&", "&&"))
    if !rong {
        o.GetPos(, , &w0)
        rong := w0 + 2 * dem
        o.Move(, , rong)
    }
    if (font != "")
        gT.SetFont("s9 norm", "Segoe UI")
    L.w := rong
    return o
}

ThemVach(L, cao, M) {
    if Doc
        return
    L.x += 4
    gT.Add("Text", "x" L.x " y" (L.y + 4) " w1 h" (cao - 8) " Background" M.vach)
    L.x += 1 + 5
}

; gắn bấm chuột, chú thích và hiệu ứng rê chuột cho một nhóm ô (một nút)
NutBam(chinh, ds, nen, fn, tip) {
    for o in ds {
        o.OnEvent("Click", fn)            ; dự phòng (thường đã chạy ngay khi nhấn xuống, xem ChuotXuong)
        NutTip[o.Hwnd] := tip
        NutNhom[o.Hwnd] := {ds: ds, nen: nen, id: ds[1].Hwnd, fn: fn}
    }
}

; mép phải vùng làm việc của màn hình chứa điểm (x, y); 0 nếu không rõ
MepPhaiManHinh(x, y) {
    Loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index, &l, &t, &r, &b)
        if (x >= l && x < r && y >= t && y < b)
            return r
    }
    try {
        MonitorGetWorkArea(MonitorGetPrimary(), , , &r)
        return r
    }
    return 0
}

HoanTat() {
    gT.OnEvent("ContextMenu", MenuThanh)
    global GapPhai
    gT.Show("Hide AutoSize")
    gT.GetPos(, , &w, &h)
    if (DayNgang && !Doc && !Gon && RongModaris) {
        GapPhai := RongModaris - TraiGap - w      ; giữ mép trái đúng chỗ anh kéo
    }
    rg := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", w + 1, "Int", h + 1, "Int", 9, "Int", 9, "Ptr")
    DllCall("SetWindowRgn", "Ptr", gT.Hwnd, "Ptr", rg, "Int", 1)
    DatCon()
}

MenuHayDung(*) {
    ds := ""
    for ma, n in DungNhieu
        if (n > 0 && TheoMa.Has(ma) && !TatLenh.Has(ma))
            ds .= Format("{:06}`t{}`n", 999999 - n, ma)
    m := Menu()
    if (ds = "") {
        m.Add("Chưa có lệnh nào. Bấm lệnh từ thanh, menu F1–F8 hoặc 🔍,", (*) => 0)
        m.Add("thanh sẽ tự ghi nhớ lệnh anh dùng nhiều.", (*) => 0)
        m.Disable("1&"), m.Disable("2&")
    } else {
        for x in StrSplit(Sort(RTrim(ds, "`n")), "`n") {
            if (A_Index > SO_HAY_DUNG)
                break
            ma := StrSplit(x, "`t")[2], c := TheoMa[ma], n := DungNhieu[ma]
            nhan := StrReplace(SONG_NGU ? c.vi "   (" c.en ")" : c.vi, "&", "&&")
            m.Add((LaGhim(ma) ? "📌 " : "") nhan "`t" n " lần · " PhimDoc(c.phim), BamLenh.Bind(ma))
        }
        m.Add()
        mg := Menu()
        for x in StrSplit(Sort(RTrim(ds, "`n")), "`n") {
            if (A_Index > SO_HAY_DUNG)
                break
            ma := StrSplit(x, "`t")[2]
            mg.Add((LaGhim(ma) ? "Bỏ ghim: " : "Ghim: ") StrReplace(TheoMa[ma].vi, "&", "&&"), ((k, *) => DoiGhim(k)).Bind(ma))
        }
        m.Add("Ghim / bỏ ghim lên thanh", mg)
        m.Add("Xóa số đếm, đếm lại từ đầu", XoaDem)
    }
    m.Show()
    TraLaiModaris()
}

XoaDem(*) {
    global DungNhieu
    if (MsgBox("Xóa số lần dùng của mọi lệnh và đếm lại từ đầu?", "Hay dùng", "YesNo Icon?") != "Yes")
        return
    DungNhieu := Map()
    try IniDelete(FILE_CAI, "dem")
}

MenuTran(*) {
    m := Menu()
    for ma in TranGhim {
        c := TheoMa[ma]
        m.Add(StrReplace(SONG_NGU ? c.vi "   (" c.en ")" : c.vi, "&", "&&") "`t" PhimDoc(c.phim), BamLenh.Bind(ma))
    }
    m.Show()
    TraLaiModaris()
}

; màu thanh: tối (mặc định) hoặc sáng
MauThanh() {
    if (GiaoDien = "sang")
        return {nen: "F4F6F9", chip: "E3E8EF", hover: "CCD6E2", chu: "1A2330", phu: "5E6B7D", nhom: "1F5FBF", vach: "C5CDD8", mo: "9AA4B2", sao: "B7791F"}
    return {nen: "1D2633", chip: "263243", hover: "3A4B63", chu: "E8EDF3", phu: "8E9BAD", nhom: "9FD0FF", vach: "3A4759", mo: "6B7788", sao: "FFC857"}
}

DatSoHang(n) {
    global SoHang
    SoHang := n
    IniWrite(n, FILE_CAI, "chung", "so_hang")
    DungThanh()
}

DoiGiaoDien(*) {
    global GiaoDien
    GiaoDien := GiaoDien = "sang" ? "toi" : "sang"
    IniWrite(GiaoDien, FILE_CAI, "chung", "giao_dien")
    DungThanh()
}

; rê chuột: tô sáng nút đang trỏ, trả màu khi rời đi
ToSang(hwnd) {
    static cu := 0
    moi := NutNhom.Has(hwnd) ? NutNhom[hwnd] : 0
    if (moi && cu && moi.id = cu.id)
        return
    if cu {
        for o in cu.ds
            try o.Opt("Background" cu.nen), o.Redraw()
        cu := 0
    }
    if moi {
        mau := MauThanh().hover
        for o in moi.ds
            try o.Opt("Background" mau), o.Redraw()
        cu := moi
        SetTimer(KiemTraRoi, 150)
    }
}

KiemTraRoi() {
    MouseGetPos(, , &win, &ctl, 2)
    if (!gT || win != gT.Hwnd || !NutNhom.Has(ctl)) {
        SetTimer(KiemTraRoi, 0)
        ToSang(0)
    }
}

DatCon() {
    if (GanTrong && HwndM) {
        gT.Opt("-0x80000000 +0x40000000")                       ; WS_POPUP → WS_CHILD
        DllCall("SetParent", "Ptr", gT.Hwnd, "Ptr", HwndM, "Ptr")  ; đặt vào trong cửa sổ Modaris
    }
}

; thu gọn thành một nút nhỏ / mở rộng lại
DoiGon(*) {
    global Gon
    Gon := !Gon
    IniWrite(Gon ? "1" : "0", FILE_CAI, "chung", "gon")
    DungThanh()
}

; xoay thanh: nằm ngang (trên thanh tiêu đề) ↔ đứng dọc (cạnh phải Modaris)
DoiXoay(*) {
    global Doc, GapPhai, CachTren
    Doc := !Doc
    IniWrite(Doc ? "1" : "0", FILE_CAI, "chung", "doc")
    DocViTri()
    DungThanh()
}

ConCuaSo() {
    try return DllCall("IsWindow", "Ptr", gT.Hwnd)
    return 0
}

DocViTri() {
    global GapPhai, CachTren, TraiGap
    hau := (GanTrong ? "_trong" : "") (Doc ? "_doc" : "")
    TraiGap := Integer(IniRead(FILE_CAI, "vi_tri", "trai" hau, "20"))
    GapPhai := Integer(IniRead(FILE_CAI, "vi_tri", "phai" hau, Doc ? "250" : GanTrong ? "20" : "150"))
    CachTren := Integer(IniRead(FILE_CAI, "vi_tri", "tren" hau, Doc ? "120" : GanTrong ? "40" : "1"))
}

DoiCheDoGan(*) {
    global GanTrong, ThanhHien
    GanTrong := !GanTrong
    IniWrite(GanTrong ? "1" : "0", FILE_CAI, "chung", "gan_trong")
    if ThanhHien
        try gT.Hide()
    ThanhHien := false
    DocViTri()
    DungThanh()
    if GanTrong
        A_TrayMenu.Check("Gắn vào trong cửa sổ Modaris")
    else
        A_TrayMenu.Uncheck("Gắn vào trong cửa sổ Modaris")
    BaoTip(GanTrong ? "Thanh đã gắn vào trong cửa sổ Modaris." : "Thanh chuyển sang nổi, bám theo Modaris.")
}

; cửa sổ chính có tiêu đề kiểu "tên file - ModarisV8R5"; bảng con của Modaris (bảng đo theo size…)
; có tiêu đề chỉ là "Modaris" nên không tính, nếu không thanh sẽ nhảy sang bảng con
LaCuaSoChinh(h) {
    try {
        t := Trim(WinGetTitle("ahk_id " h))
        return InStr(t, "Modaris") && t != "Modaris"
    }
    return false
}

TimModaris() {
    global MODARIS_EXE, MODARIS_WIN, MDungCuoi
    tot := 0, dt := 0
    if !WinExist(MODARIS_WIN) {   ; tự nhận tên chương trình (vd. ModarisV8R5: không phải Modaris.exe)
        for h in WinGetList() {
            try {
                ten := WinGetProcessName("ahk_id " h)
                if (InStr(ten, "modaris") && WinGetTitle("ahk_id " h) != "") {
                    MODARIS_EXE := ten, MODARIS_WIN := "ahk_exe " ten
                    GroupAdd("NhomModaris", MODARIS_WIN), GroupAdd("NhomMayTinh", MODARIS_WIN)
                    break
                }
            }
        }
    }
    ; có nhiều cửa sổ Modaris (vd. mở 2 lần): ưu tiên cửa sổ đang dùng, rồi cửa sổ dùng gần nhất
    a := WinExist("A")
    if (a && WinExist(MODARIS_WIN " ahk_id " a) && LaCuaSoChinh(a) && (WinGetPos(, , &aw, , "ahk_id " a), aw > 600)) {
        MDungCuoi := a
        return a
    }
    if (MDungCuoi && WinExist("ahk_id " MDungCuoi) && DllCall("IsWindowVisible", "Ptr", MDungCuoi) && WinGetMinMax("ahk_id " MDungCuoi) != -1)
        return MDungCuoi
    for h in WinGetList(MODARIS_WIN) {
        try {
            ; chỉ nhận cửa sổ chính đang hiện (tiêu đề có "Modaris"), bỏ qua MChart, hộp thoại, cửa sổ ẩn
            if !DllCall("IsWindowVisible", "Ptr", h) || !LaCuaSoChinh(h)
                continue
            if (WinGetMinMax("ahk_id " h) = -1) {
                if !tot
                    tot := h
                continue
            }
            WinGetPos(, , &w, &hh, "ahk_id " h)
            if (w * hh > dt)
                dt := w * hh, tot := h
        }
    }
    return tot
}

TheoDoi() {
    global HwndM, ThanhHien, ViTriCu
    if DangKeo
        return
    static mat := 0, khac := 0
    h := TimModaris()
    if (!BatThanh || !h || WinGetMinMax("ahk_id " h) = -1) {
        ; chỉ ẩn khi mất Modaris liên tục ~0,5 giây (tránh chớp tắt)
        if (BatThanh && ++mat < 8)
            return
        if ThanhHien {
            Ghi("ẩn thanh: " (h ? "Modaris thu nhỏ" : "không thấy Modaris"))
            try gT.Hide()
        }
        ThanhHien := false
        return
    }
    mat := 0
    if !ConCuaSo() {
        HwndM := h, khac := 0
        DungThanh()
    } else if (h != HwndM) {
        ; chỉ đổi sang cửa sổ Modaris khác khi nó giữ nguyên ~0,4 giây
        if (HwndM && WinExist("ahk_id " HwndM) && ++khac < 6)
            h := HwndM
        else {
            Ghi("đổi cửa sổ Modaris: " Format("0x{:X}", HwndM) " → " Format("0x{:X}", h) " «" WinGetTitle("ahk_id " h) "»")
            HwndM := h, khac := 0
            DungThanh()
        }
    } else {
        khac := 0
        if (!Doc && !Gon && RongModaris) {
            try {
                if GanTrong
                    WinGetClientPos(, , &cw0, , "ahk_id " h)
                else
                    WinGetPos(, , &cw0, , "ahk_id " h)
                if (Abs(cw0 - RongModaris) > 4)
                    DungThanh()
            }
        }
    }
    if GanTrong {
        try WinGetClientPos(, , &cw, , "ahk_id " h)
        catch
            return
        gT.GetPos(, , &tw)
        nx := cw - GapPhai - tw, ny := CachTren
        vt := nx "," ny
        if (!ThanhHien || vt != ViTriCu) {
            ; SWP_NOSIZE | SWP_NOACTIVATE | SWP_SHOWWINDOW, đặt lên trên các khung con của Modaris
            DllCall("SetWindowPos", "Ptr", gT.Hwnd, "Ptr", 0, "Int", nx, "Int", ny, "Int", 0, "Int", 0, "UInt", 0x1 | 0x10 | 0x40)
            ThanhHien := true, ViTriCu := vt
        }
        return
    }
    try WinGetPos(&x, &y, &w, , "ahk_id " h)
    catch
        return
    if (WinGetMinMax("ahk_id " h) = 1)
        y += 8      ; cửa sổ phóng to lấn ra ngoài màn hình 8px
    gT.GetPos(, , &tw, &th)
    nx := x + w - GapPhai - tw, ny := y + CachTren
    ; giữ thanh luôn trong màn hình chứa Modaris (cửa sổ Modaris thu nhỏ/đổi màn hình
    ; thì vị trí cũ có thể văng ra ngoài màn hình → tưởng thanh mất)
    try {
        m := MonitorGetPrimary()
        cx := x + w // 2, cy := y + 20
        Loop MonitorGetCount() {
            MonitorGetWorkArea(A_Index, &l, &t, &r, &b)
            if (cx >= l && cx < r && cy >= t && cy < b) {
                m := A_Index
                break
            }
        }
        MonitorGetWorkArea(m, &l, &t, &r, &b)
        nx := Max(l, Min(nx, r - Min(tw, r - l)))
        ny := Max(t, Min(ny, b - th))
    }
    vt := nx "," ny
    ; ThanhHien mà cửa sổ thanh lại bị ẩn (Windows ẩn theo Modaris…) thì hiện lại
    if (!ThanhHien || vt != ViTriCu || !DllCall("IsWindowVisible", "Ptr", gT.Hwnd)) {
        gT.Show("NoActivate x" nx " y" ny)
        ThanhHien := true, ViTriCu := vt
    }
}

ChuotXuong(wParam, lParam, msg, hwnd) {
    global DangKeo
    if !gT
        return
    ; nút lệnh ghim: chạy ngay lúc nhấn chuột xuống (không đợi nhả tay) cho nhạy.
    ; Nút mở menu (F1…F8, ★, »…) vẫn chạy khi nhả tay để không lỡ chọn mục đầu menu.
    if (NutMa.Has(hwnd) && NutNhom.Has(hwnd) && NutNhom[hwnd].HasOwnProp("fn")) {
        f := NutNhom[hwnd].fn
        ctl := 0
        try ctl := GuiCtrlFromHwnd(hwnd)
        SetTimer(() => f(ctl, 0), -1)
        return 0          ; nuốt cú nhấn để nút không chạy thêm lần nữa khi nhả tay
    }
    if msg != 0x0201 || !(hwnd = gT.Hwnd || hwnd = Grip.Hwnd)
        return
    DangKeo := true
    PostMessage(0xA1, 2, 0, , "ahk_id " gT.Hwnd)    ; WM_NCLBUTTONDOWN, HTCAPTION
    return 0
}

KeoXong(wParam, lParam, msg, hwnd) {
    global GapPhai, CachTren, ViTriCu, DangKeo, TraiGap
    if !gT || hwnd != gT.Hwnd
        return
    DangKeo := false
    if !(HwndM && WinExist("ahk_id " HwndM))
        return
    hau := (GanTrong ? "_trong" : "") (Doc ? "_doc" : "")
    rc := Buffer(16, 0)
    DllCall("GetWindowRect", "Ptr", gT.Hwnd, "Ptr", rc)
    tx := NumGet(rc, 0, "Int"), ty := NumGet(rc, 4, "Int"), tw := NumGet(rc, 8, "Int") - tx
    if GanTrong {
        WinGetClientPos(&x, &y, &w, , "ahk_id " HwndM)
    } else {
        WinGetPos(&x, &y, &w, , "ahk_id " HwndM)
        if (WinGetMinMax("ahk_id " HwndM) = 1)
            y += 8
    }
    GapPhai := x + w - (tx + tw), CachTren := ty - y
    IniWrite(GapPhai, FILE_CAI, "vi_tri", "phai" hau)
    IniWrite(CachTren, FILE_CAI, "vi_tri", "tren" hau)
    ViTriCu := ""
    if (!Doc && !Gon) {
        ; nằm ngang: nhớ mép trái rồi dựng lại cho thanh dài tới sát mép phải
        TraiGap := Max(0, tx - x)
        IniWrite(TraiGap, FILE_CAI, "vi_tri", "trai" hau)
        SetTimer(DungThanh, -60)
    }
}

DatViTri(*) {
    global ViTriCu
    hau := (GanTrong ? "_trong" : "") (Doc ? "_doc" : "")
    try IniDelete(FILE_CAI, "vi_tri", "phai" hau)
    try IniDelete(FILE_CAI, "vi_tri", "tren" hau)
    try IniDelete(FILE_CAI, "vi_tri", "trai" hau)
    DocViTri()
    DungThanh()
    ViTriCu := ""
}

; Ctrl+Shift+Space: đang ở Modaris và thanh đang hiện → ẩn; còn lại → luôn gọi thanh hiện lại
PhimThanh() {
    if (WinActive(MODARIS_WIN) && BatThanh && ThanhHien && ThanhTrongManHinh())
        DoiHienThanh()
    else
        HienLaiThanh()
}

; gọi thanh hiện lại chắc chắn: bật lại, đưa Modaris lên, thanh nằm ngoài màn hình thì đưa về chỗ mặc định
HienLaiThanh() {
    global BatThanh, ThanhHien, ViTriCu, HwndM
    if !BatThanh {
        BatThanh := true
        IniWrite("1", FILE_CAI, "chung", "hien")
    }
    h := TimModaris()
    if !h {
        BaoTip("Chưa thấy cửa sổ Modaris đang mở. Mở Modaris là thanh tự hiện.")
        return
    }
    if (WinGetMinMax("ahk_id " h) = -1)
        WinRestore("ahk_id " h)
    try WinActivate("ahk_id " h)
    ThanhHien := false, ViTriCu := ""
    if (!ConCuaSo() || h != HwndM) {
        HwndM := h
        DungThanh()
    }
    TheoDoi()
    if !ThanhTrongManHinh()
        DatViTri()
    TheoDoi()
    BaoTip("Đã hiện lại thanh công cụ.")
}

; thanh có đang nằm (ít nhất một phần đủ thấy) trong một màn hình không
ThanhTrongManHinh() {
    if !ConCuaSo()
        return false
    try {
        WinGetPos(&x, &y, &w, &hh, "ahk_id " gT.Hwnd)
        Loop MonitorGetCount() {
            MonitorGetWorkArea(A_Index, &l, &t, &r, &b)
            if (x + w - 40 > l && x + 40 < r && y + 10 > t - 10 && y + 10 < b)
                return true
        }
    }
    return false
}

DoiHienThanh() {
    global BatThanh, ThanhHien, ViTriCu
    BatThanh := !BatThanh
    IniWrite(BatThanh ? "1" : "0", FILE_CAI, "chung", "hien")
    if (!BatThanh && ThanhHien)
        try gT.Hide()
    if !BatThanh
        ThanhHien := false
    ViTriCu := ""
    BaoTip(BatThanh ? "Đã hiện thanh công cụ." : "Đã ẩn thanh công cụ. " PHIM_THANH_DOC " hoặc bấm chữ H ở khay để hiện lại.")
}

ChuotDi(wParam, lParam, msg, hwnd) {
    static cu := 0
    if gT
        ToSang(hwnd)
    if NutTip.Has(hwnd) {
        if (hwnd != cu) {
            cu := hwnd
            ToolTip(NutTip[hwnd])
            SetTimer(() => ToolTip(), -2500)
        }
    } else if cu {
        cu := 0
        ToolTip()
    }
}

HienMenuNhom(nh, *) {
    if !MenuNhom.Has(nh) {
        BaoTip("Nhóm " nh " chưa có lệnh nào trong dữ liệu.")
        return
    }
    MenuNhom[nh].Show()
    TraLaiModaris()
}

MenuThanh(g, ctrl, *) {
    if (ctrl && NutMa.Has(ctrl.Hwnd)) {
        ma := NutMa[ctrl.Hwnd]
        m := Menu()
        m.Add("◀  Dời sang trái", (*) => DoiCho(ma, -1))
        m.Add("Dời sang phải  ▶", (*) => DoiCho(ma, 1))
        m.Add()
        m.Add("Bỏ khỏi thanh", (*) => DoiGhim(ma))
        m.Add()
        m.Add("Đặt phím tắt riêng…", (*) => DatPhim(ma))
    } else {
        m := Menu()
        m.Add("Tìm lệnh / ghim thêm lệnh…", (*) => MoBang(true))
        m.Add("Chọn chức năng Modaris dùng trên thanh…", MoChon)
        m.Add("Phím tắt riêng của tôi…", MoDsPhim)
        m.Add(Gon ? "Mở rộng thanh" : "Thu gọn thanh", DoiGon)
        m.Add(Doc ? "Xoay thanh nằm ngang" : "Xoay thanh đứng dọc", DoiXoay)
        m.Add(GiaoDien = "sang" ? "Đổi sang nền tối" : "Đổi sang nền sáng", DoiGiaoDien)
        mh := Menu()
        for n in [1, 2, 3]
            mh.Add(n " hàng", ((k, *) => DatSoHang(k)).Bind(n))
        mh.Check(SoHang " hàng")
        m.Add("Lệnh ghim hiện mấy hàng", mh)
        m.Add("Đưa thanh về chỗ mặc định", (*) => DatViTri())
        m.Add("Ẩn thanh (" PHIM_THANH_DOC " để hiện lại)", (*) => DoiHienThanh())
    }
    m.Show()
    TraLaiModaris()
}

TraLaiModaris() {
    if (HwndM && WinExist("ahk_id " HwndM) && !WinActive(MODARIS_WIN) && !WinActive("ahk_id " gP.Hwnd))
        try WinActivate("ahk_id " HwndM)
}

BamLenh(ma, *) {
    if TheoMa.Has(ma)
        GuiPhim(TheoMa[ma], TimModaris())
}

; ----- Ghim -----
LaGhim(ma) {
    for x in Ghim
        if (x = ma)
            return A_Index
    return 0
}

DoiGhim(ma) {
    if (i := LaGhim(ma)) {
        Ghim.RemoveAt(i)
        BaoTip("Đã bỏ «" TheoMa[ma].vi "» khỏi thanh.")
    } else {
        if (Ghim.Length >= TOI_DA_GHIM) {
            BaoTip("Thanh đã đủ " TOI_DA_GHIM " lệnh. Bỏ bớt (chuột phải vào nút) rồi ghim lại.")
            return false
        }
        Ghim.Push(ma)
        BaoTip("Đã ghim «" TheoMa[ma].vi "» lên thanh.")
    }
    LuuGhim()
    DungThanh()
    return true
}

DoiCho(ma, d) {
    i := LaGhim(ma), j := i + d
    if (!i || j < 1 || j > Ghim.Length)
        return
    t := Ghim[i], Ghim[i] := Ghim[j], Ghim[j] := t
    LuuGhim()
    DungThanh()
}

LuuGhim() {
    s := ""
    for ma in Ghim
        s .= (A_Index > 1 ? NGAN : "") ma
    IniWrite(s = "" ? "-" : s, FILE_CAI, "ghim", "ds")
    SaoLuuGhim(s = "" ? "-" : s)
}

SaoLuuGhim(s) {
    try {
        SplitPath(SAO_LUU_GHIM, , &thuMuc)
        DirCreate(thuMuc)
        if (IniRead(SAO_LUU_GHIM, "ghim", "ds", "") != s)
            IniWrite(s, SAO_LUU_GHIM, "ghim", "ds")
    }
}

DocGhim() {
    global Ghim
    Ghim := []
    s := IniRead(FILE_CAI, "ghim", "ds", "")
    if (s = "") {
        ; file cài đặt chưa có nút ghim (mới cài / cài lại): lấy lại từ bản sao
        try s := IniRead(SAO_LUU_GHIM, "ghim", "ds", "")
        if (s != "")
            try IniWrite(s, FILE_CAI, "ghim", "ds")
    } else
        SaoLuuGhim(s)
    if (s != "") {
        if (s != "-")
            for ma in StrSplit(s, NGAN)
                if (ma != "")
                    Ghim.Push(ma)
        return
    }
    ; chưa ghim gì: lấy lệnh ★ trong tool Tra Modaris, rồi lệnh dùng nhiều, rồi vài lệnh đầu có phím
    for c in DuLieu
        if (c.sao && c.phim != "" && !TatLenh.Has(c.ma) && Ghim.Length < 16)
            Ghim.Push(c.ma)
    if !Ghim.Length {
        ds := ""
        for ma, n in DungNhieu
            if (TheoMa.Has(ma) && !TatLenh.Has(ma))
                ds .= Format("{:06}`t{}`n", 99999 - n, ma)
        if (ds != "")
            for x in StrSplit(Sort(RTrim(ds, "`n")), "`n")
                if (A_Index <= 16)
                    Ghim.Push(StrSplit(x, "`t")[2])
    }
    ; còn ít thì thêm các lệnh có phím tắt cho đủ 12 nút
    for c in DuLieu
        if (Ghim.Length < 12 && c.phim != "" && !TatLenh.Has(c.ma) && !LaGhim(c.ma))
            Ghim.Push(c.ma)
}

; ----- Menu nhóm F1…F8 -----
DungMenu() {
    global MenuNhom
    MenuNhom := Map()
    for nh in NHOM {
        m := 0, con := Map(), daCo := Map()
        for c in DuLieu {
            if (c.nhom != nh || TatLenh.Has(c.ma))
                continue
            if !m
                m := Menu()
            if !con.Has(c.menu) {   ; "A › B › C" → menu lồng nhau
                cha := m, duong := ""
                for phan in StrSplit(c.menu, " › ") {
                    duong .= (duong = "" ? "" : " › ") phan
                    if !con.Has(duong) {
                        con[duong] := Menu(), daCo[duong] := Map()
                        cha.Add(StrReplace(phan, "&", "&&"), con[duong])
                    }
                    cha := con[duong]
                }
            }
            nhan := StrReplace(SONG_NGU ? c.vi "   (" c.en ")" : c.vi, "&", "&&")
            if daCo[c.menu].Has(nhan)
                nhan .= " · " c.en
            daCo[c.menu][nhan] := 1
            con[c.menu].Add(nhan "`t" (PhimCua(c.ma) != "" ? TenPhim(PhimCua(c.ma)) " · " : "") PhimDoc(c.phim), BamLenh.Bind(c.ma))
        }
        if m
            MenuNhom[nh] := m
    }
}

; ============================================================
;  Ô TÌM LỆNH
; ============================================================
MoBang(tuThanh := false) {
    global HwndTruoc
    a := WinExist("A")
    HwndTruoc := (a && WinGetProcessName("ahk_id " a) = MODARIS_EXE && WinGetTitle("ahk_id " a) != "Modaris") ? a : HwndM
    if NapDuLieu(true)
        DocGhim(), DungMenu(), DungThanh()
    oTim.Value := ""
    Loc()
    if (tuThanh && ThanhHien) {
        gP.Show("Hide AutoSize")
        gP.GetPos(, , &pw)
        gT.GetPos(&tx, &ty, &tw, &th)
        gP.Show("x" Max(0, tx + tw - pw) " y" (ty + th + 2))
    } else
        gP.Show("AutoSize Center")
    oTim.Focus()
    SetTimer(KiemTraMat, 250)
}

An() {
    SetTimer(KiemTraMat, 0)
    gP.Hide()
}

KiemTraMat() {
    if !WinActive("ahk_id " gP.Hwnd)
        An()
}

NhanDong(c) => (LaGhim(c.ma) ? "📌 " : "") (c.sao ? "★ " : "") c.vi

; Tên lệnh khớp chữ đang gõ tới đâu (tên và chữ gõ đều đã bỏ dấu):
; 5 = đúng y tên, 4 = đầu tên, 3 = đầu một từ, 2 = giữa từ, 1 = chỉ khớp một phần các chữ, 0 = không khớp (chỉ khớp ở menu)
MucKhop(ten, q, tu) {
    if (ten = q)
        return 5
    p := InStr(ten, q)
    if (p = 1)
        return 4
    if (p && RegExMatch(ten, "(?<![a-z0-9])\Q" StrReplace(q, "\E", "") "\E"))
        return 3
    co := 0, dauTu := true, tong := 0
    for t in tu {
        if (t = "")
            continue
        tong++
        if !InStr(ten, t)
            continue
        co++
        if !RegExMatch(ten, "(?<![a-z0-9])\Q" StrReplace(t, "\E", "") "\E")
            dauTu := false
    }
    if !co
        return 0
    return co < tong ? 1 : dauTu ? 3 : 2
}

Loc() {
    global DangHien
    q := BoDau(oTim.Value)
    tu := StrSplit(q, " ")
    dong := ""
    for i, c in DuLieu {
        if TatLenh.Has(c.ma)
            continue
        if (q != "") {
            ok := true
            for t in tu {
                if (t != "" && !InStr(c.kd, t) && c.phim != t) {
                    ok := false
                    break
                }
            }
            if !ok
                continue
        }
        d := (c.sao ? 1000 : 0) + Min(DungNhieu.Has(c.ma) ? DungNhieu[c.ma] : 0, 90) * 10
        if (q != "") {
            ; khớp tên quan trọng hơn dấu sao và số lần dùng
            muc := Max(MucKhop(c.viKd, q, tu), MucKhop(c.enKd, q, tu))
            if (c.phim != "" && c.phim = q)
                muc := Max(muc, 4), d += 80
            d += muc * 10000
        }
        if (c.phim != "")
            d += 5
        dong .= Format("{:06}`t{:04}`n", 99999 - d, i)
    }
    DangHien := []
    if (dong != "")
        for x in StrSplit(Sort(RTrim(dong, "`n")), "`n")
            DangHien.Push(DuLieu[Integer(StrSplit(x, "`t")[2])])
    lv.Opt("-Redraw")
    lv.Delete()
    for c in DangHien
        lv.Add(, NhanDong(c), CotPhim(c), c.en, c.nhom " · " c.menu)
    lv.Opt("+Redraw")
    if DangHien.Length
        lv.Modify(1, "Select Focus Vis")
    HienGhiChu()
}

Di(n) {
    if !DangHien.Length
        return
    r := lv.GetNext(0, "F")
    r := Max(1, Min(DangHien.Length, (r ? r : 1) + n))
    lv.Modify(0, "-Select")
    lv.Modify(r, "Select Focus Vis")
    HienGhiChu()
}

HienGhiChu() {
    r := lv.GetNext(0, "F")
    if !r {
        oGhiChu.Text := DangHien.Length ? "" : "Không thấy lệnh nào. Thử gõ ít chữ hơn, hoặc tên tiếng Anh."
        return
    }
    c := DangHien[r]
    if (c.phim = "" && CoNut(c.ma))
        t := "Enter = bấm thẳng nút «" c.en "» trong Modaris (lệnh này không có phím tắt)"
    else if (c.phim = "")
        t := "Lệnh này chưa có phím tắt. Vào menu " c.nhom " › " c.menu " › " c.en
    else
        t := "Enter = bấm " PhimDoc(c.phim) " trong Modaris"
    t .= LaGhim(c.ma) ? "   ·   Chuột phải / Ctrl+Enter = bỏ khỏi thanh" : "   ·   Chuột phải / Ctrl+Enter = ghim lên thanh"
    t .= "   ·   F2 = đặt phím tắt riêng" (PhimCua(c.ma) != "" ? " (đang là " TenPhim(PhimCua(c.ma)) ")" : "")
    if (c.gc != "")
        t .= "`nGhi chú: " c.gc
    oGhiChu.Text := t
}

GhimDong(r) {
    if !(r && r <= DangHien.Length)
        return
    c := DangHien[r]
    if (c.phim = "" && !CoNut(c.ma) && c.nhom != "Bảng con" && c.nhom != "Menu" && !LaGhim(c.ma)) {
        oGhiChu.Text := "⚠ Lệnh này chưa có phím tắt nên không ghim lên thanh được."
        return
    }
    DoiGhim(c.ma)
    lv.Modify(r, , NhanDong(c))
    HienGhiChu()
}

Chay() {
    r := lv.GetNext(0, "F")
    if !r
        return
    c := DangHien[r]
    if (c.phim = "" && !CoNut(c.ma)) {
        oGhiChu.Text := "⚠ Lệnh này chưa có phím tắt và chưa có nút để bấm thay. Vào menu " c.nhom " › " c.menu " › " c.en
        return
    }
    An()
    GuiPhim(c, HwndTruoc)
}

; ============================================================
;  GỬI PHÍM
; ============================================================
GuiPhim(c, h := 0, uuTienPhim := false) {
    Ghi("lệnh " c.ma "  có nút=" CoNut(c.ma) "  phím=" c.phim "  h=" h)
    if (BAM_NUT && CoNut(c.ma) && !(uuTienPhim && PhimAHK(c.phim) != "")) {
        if !(h && WinExist("ahk_id " h))
            h := TimModaris()
        if (h && BamNut(c, h)) {
            TangDem(c.ma)
            return
        }
    }
    if (c.phim = "") {
        if (c.nhom = "Bảng con") {
            if !(h && WinExist("ahk_id " h))
                h := TimModaris()
            if h
                ChonBangCon(c, h)
            else
                BaoTip("Chưa thấy cửa sổ Modaris đang mở.")
            return
        } else if (c.nhom = "Menu") {
            if !(h && WinExist("ahk_id " h))
                h := TimModaris()
            if h
                ChayMenu(c, h)
            else
                BaoTip("Chưa thấy cửa sổ Modaris đang mở.")
            return
        } else
            BaoTip("«" c.vi "» chưa có phím tắt.`nVào menu " c.nhom " › " c.menu " › " c.en)
        return
    }
    phim := PhimAHK(c.phim)
    if (phim = "") {
        BaoTip("Không hiểu ký hiệu phím: " c.phim)
        return
    }
    if !(h && WinExist("ahk_id " h))
        h := TimModaris()
    if !h {
        BaoTip("Chưa thấy cửa sổ Modaris đang mở.")
        return
    }
    if !WinActive("ahk_id " h) {
        WinActivate("ahk_id " h)
        if !WinWaitActive("ahk_id " h, , 2) {
            BaoTip("Không đưa được Modaris lên trước.")
            return
        }
    }
    KeyWait("Enter")
    Sleep(10)
    SendEvent(phim)
    TangDem(c.ma)
}

BaoTip(t) {
    ToolTip(t, , , 2)
    SetTimer(() => ToolTip(, , , 2), -3000)
}

; Ký hiệu Modaris: ^ = Ctrl, ~ = Alt, chữ HOA = Shift + chữ, F1..F12, space, Del.
PhimAHK(k) {
    bo := ""
    while (StrLen(k) > 1 && (SubStr(k, 1, 1) = "^" || SubStr(k, 1, 1) = "~")) {
        bo .= (SubStr(k, 1, 1) = "^") ? "^" : "!"
        k := SubStr(k, 2)
    }
    if (k = "space")
        return bo "{Space}"
    if (k = "Del.")
        return bo "{Delete}"
    if RegExMatch(k, "^F\d{1,2}$")
        return bo "{" k "}"
    if (StrLen(k) = 1 && RegExMatch(k, "^[A-Z]$") && !InStr(bo, "^"))
        return bo "+" StrLower(k)
    if (StrLen(k) = 1)
        return bo "{" StrLower(k) "}"
    return ""
}

PhimDoc(k) {
    if (k = "")
        return "—"
    p := [], coCtrl := false
    while (StrLen(k) > 1 && (SubStr(k, 1, 1) = "^" || SubStr(k, 1, 1) = "~")) {
        if (SubStr(k, 1, 1) = "^")
            p.Push("Ctrl"), coCtrl := true
        else
            p.Push("Alt")
        k := SubStr(k, 2)
    }
    if (k = "space")
        p.Push("Space")
    else if (k = "Del.")
        p.Push("Delete")
    else if (StrLen(k) = 1 && RegExMatch(k, "^[A-Z]$") && !coCtrl)
        p.Push("Shift"), p.Push(k)
    else
        p.Push(StrUpper(k))
    out := ""
    for i, x in p
        out .= (i > 1 ? " + " : "") x
    return out
}

; ============================================================
;  DỮ LIỆU
; ============================================================
Cat(s, n) => StrLen(s) > n ? SubStr(s, 1, n - 1) "…" : s

BoDau(s) {
    s := StrReplace(s, "đ", "d", true)
    s := StrReplace(s, "Đ", "D", true)
    n := DllCall("Normaliz\NormalizeString", "Int", 2, "Str", s, "Int", -1, "Ptr", 0, "Int", 0, "Int")
    if (n > 0) {
        buf := Buffer(n * 2 + 2, 0)
        if (DllCall("Normaliz\NormalizeString", "Int", 2, "Str", s, "Int", -1, "Ptr", buf, "Int", n, "Int") > 0)
            s := StrGet(buf, "UTF-16")
    }
    s := RegExReplace(s, "[\x{0300}-\x{036F}]")
    return StrLower(Trim(RegExReplace(s, "\s+", " ")))
}

TimFile() {
    tot := "", tg := ""
    for mau in [A_ScriptDir "\du-lieu-modaris*.tsv", EnvGet("USERPROFILE") "\Downloads\du-lieu-modaris*.tsv"] {
        Loop Files, mau {
            if (tg = "" || A_LoopFileTimeModified > tg)
                tg := A_LoopFileTimeModified, tot := A_LoopFileFullPath
        }
    }
    return tot
}

; trả về true nếu vừa nạp dữ liệu mới
NapDuLieu(chiKhiDoi := false) {
    global DuLieu, TheoMa, FileDangDung, TgFile
    f := TimFile()
    if (f = "") {
        if !chiKhiDoi
            MsgBox("Không thấy file du-lieu-modaris.tsv cạnh script này hoặc trong thư mục Downloads.", "Thanh công cụ Modaris", "Icon!")
        return false
    }
    tg := FileGetTime(f)
    if (chiKhiDoi && f = FileDangDung && tg = TgFile)
        return false
    noiDung := LTrim(FileRead(f, "UTF-8"), Chr(0xFEFF))
    cot := Map(), ds := [], theo := Map()
    for i, dong in StrSplit(noiDung, "`n", "`r") {
        x := StrSplit(dong, "`t")
        if (i = 1) {
            for j, ten in x
                cot[ten] := j
            continue
        }
        if (x.Length < 6)
            continue
        lay := (k) => (cot.Has(k) && cot[k] <= x.Length) ? x[cot[k]] : ""
        c := {ma: lay("ma"), nhom: lay("nhom"), menu: lay("menu"), en: lay("en"), phim: lay("phim"), vi: lay("vi"), gc: lay("ghi_chu"), sao: lay("sao") = "1", kd: lay("khong_dau")}
        if (c.kd = "")
            c.kd := BoDau(c.vi " " c.en " " c.menu)
        c.viKd := BoDau(c.vi), c.enKd := BoDau(c.en)
        ds.Push(c), theo[c.ma] := c
    }
    DuLieu := ds, TheoMa := theo, FileDangDung := f, TgFile := tg
    return true
}

DocDem() {
    global DungNhieu
    DungNhieu := Map()
    try {
        for dong in StrSplit(IniRead(FILE_CAI, "dem"), "`n") {
            p := InStr(dong, "=", , -1)
            if p
                DungNhieu[SubStr(dong, 1, p - 1)] := Integer(SubStr(dong, p + 1))
        }
    }
}

TangDem(ma) {
    n := (DungNhieu.Has(ma) ? DungNhieu[ma] : 0) + 1
    DungNhieu[ma] := n
    try IniWrite(n, FILE_CAI, "dem", ma)
}

BatTatKhoiDong(ten, *) {
    if FileExist(LNK_KHOI_DONG) {
        FileDelete(LNK_KHOI_DONG)
        A_TrayMenu.Uncheck(ten)
    } else {
        FileCreateShortcut(A_ScriptFullPath, LNK_KHOI_DONG, A_ScriptDir)
        A_TrayMenu.Check(ten)
    }
}

; ============================================================
;  CHỌN CHỨC NĂNG MODARIS DÙNG ĐƯỢC TRÊN THANH
;  Bỏ tích = lệnh đó ẩn khỏi menu F1…F8, ô tìm và nút ghim.
; ============================================================
DocTat() {
    global TatLenh
    TatLenh := Map()
    for ma in StrSplit(IniRead(FILE_CAI, "chon", "tat", ""), NGAN)
        if (ma != "")
            TatLenh[ma] := 1
}

LuuTat() {
    s := ""
    for ma in TatLenh
        s .= (s = "" ? "" : NGAN) ma
    IniWrite(s, FILE_CAI, "chon", "tat")
}

MoChon(*) {
    global gC, lvC, ChonTam
    if gC
        try gC.Destroy()
    ChonTam := Map()
    for c in DuLieu
        ChonTam[c.ma] := !TatLenh.Has(c.ma)
    gC := Gui("+AlwaysOnTop", "Chọn chức năng Modaris dùng trên thanh")
    gC.SetFont("s10", "Segoe UI")
    gC.Add("Text", "w780", "Tích = dùng được trên thanh (menu F1…F8, ô tìm 🔍, nút ghim). Bỏ tích = ẩn đi. Bấm Lưu để áp dụng.")
    ds := ["Tất cả nhóm"]
    for nh in NHOM
        ds.Push(nh " · " NHOM_TEN[nh])
    ddl := gC.Add("DropDownList", "w230 Choose1", ds)
    oLoc := gC.Add("Edit", "x+6 yp w200")
    gC.Add("Text", "x+4 yp+4 cGray", "← lọc theo tên")
    lvC := gC.Add("ListView", "xm w780 r20 Checked Grid NoSortHdr", ["Tên tiếng Việt", "Phím", "Tên Modaris", "Nhóm · Menu"])
    lvC.ModifyCol(1, 300), lvC.ModifyCol(2, 120), lvC.ModifyCol(3, 180), lvC.ModifyCol(4, 150)
    lvC.OnEvent("ItemCheck", (ctl, item, bat) => (item && item <= RowMa.Length ? (ChonTam[RowMa[item]] := bat) : 0))
    oDem := gC.Add("Text", "xm w780 cGray", "")
    b1 := gC.Add("Button", "xm", "Tích hết (đang hiện)")
    b2 := gC.Add("Button", "x+6", "Bỏ hết (đang hiện)")
    b3 := gC.Add("Button", "x+6", "Chỉ giữ lệnh có phím tắt")
    b4 := gC.Add("Button", "x+40 Default w110", "Lưu")
    b5 := gC.Add("Button", "x+6 w80", "Thôi")
    veLai := (*) => VeChon(ddl.Value, oLoc.Value, oDem)
    ddl.OnEvent("Change", veLai)
    oLoc.OnEvent("Change", veLai)
    b1.OnEvent("Click", (*) => DatHetChon(true, oDem))
    b2.OnEvent("Click", (*) => DatHetChon(false, oDem))
    b3.OnEvent("Click", (*) => ChiGiuCoPhim(oDem))
    b4.OnEvent("Click", (*) => LuuChon())
    b5.OnEvent("Click", (*) => gC.Destroy())
    gC.OnEvent("Escape", (*) => gC.Destroy())
    VeChon(1, "", oDem)
    gC.Show()
}

VeChon(chiSoNhom, tuKhoa, oDem) {
    global RowMa
    q := BoDau(tuKhoa)
    nh := chiSoNhom > 1 ? NHOM[chiSoNhom - 1] : ""
    RowMa := []
    lvC.Opt("-Redraw")
    lvC.Delete()
    for c in DuLieu {
        if (nh != "" && c.nhom != nh)
            continue
        if (q != "" && !InStr(c.kd, q))
            continue
        RowMa.Push(c.ma)
        lvC.Add(ChonTam[c.ma] ? "Check" : "", c.vi, PhimDoc(c.phim), c.en, c.nhom " · " c.menu)
    }
    lvC.Opt("+Redraw")
    DemChon(oDem)
}

DatHetChon(bat, oDem) {
    for r, ma in RowMa {
        ChonTam[ma] := bat
        lvC.Modify(r, bat ? "Check" : "-Check")
    }
    DemChon(oDem)
}

ChiGiuCoPhim(oDem) {
    for r, ma in RowMa {
        bat := TheoMa[ma].phim != ""
        ChonTam[ma] := bat
        lvC.Modify(r, bat ? "Check" : "-Check")
    }
    DemChon(oDem)
}

DemChon(oDem) {
    n := 0
    for ma, bat in ChonTam
        n += bat ? 1 : 0
    oDem.Text := "Đang dùng " n " / " ChonTam.Count " chức năng. Đang hiện " RowMa.Length " dòng."
}

LuuChon() {
    global TatLenh
    TatLenh := Map()
    for ma, bat in ChonTam
        if !bat
            TatLenh[ma] := 1
    LuuTat()
    DungMenu()
    DungThanh()
    gC.Destroy()
    BaoTip("Đã lưu: " (ChonTam.Count - TatLenh.Count) " chức năng dùng được trên thanh, ẩn " TatLenh.Count ".")
}

; ============================================================
;  PHÍM TẮT RIÊNG
;  Anh tự gán phím cho lệnh hay dùng. Bấm phím đó khi đang ở Modaris
;  → thanh gửi phím gốc của lệnh vào Modaris. Lưu ở [phim_rieng] trong .ini
;  (dòng: phím=mã lệnh). Chỉ có tác dụng khi cửa sổ Modaris đang được chọn.
; ============================================================
DocPhimRieng() {
    global PhimRieng
    HotIfWinActive("ahk_group NhomModaris")
    for hk, ma in PhimRieng
        try Hotkey(hk, "Off")
    HotIfWinActive()
    PhimRieng := Map()
    try {
        for dong in StrSplit(IniRead(FILE_CAI, "phim_rieng"), "`n") {
            p := InStr(dong, "=", , -1)
            if (p > 1)
                PhimRieng[SubStr(dong, 1, p - 1)] := SubStr(dong, p + 1)
        }
    }
    HotIfWinActive("ahk_group NhomModaris")
    for hk, ma in PhimRieng
        try Hotkey(hk, BamPhimRieng, "On")
        catch
            BaoTip("Không dùng được phím «" hk "» (phím riêng). Đặt lại phím khác.")
    HotIfWinActive()
}

BamPhimRieng(hk) {
    if !PhimRieng.Has(hk)
        return
    ma := PhimRieng[hk]
    if !TheoMa.Has(ma) {
        BaoTip("Lệnh của phím này không còn trong dữ liệu.")
        return
    }
    ; chờ nhả phím riêng để Modaris chỉ nhận phím gốc của lệnh
    for k in ["Ctrl", "Alt", "Shift", "LWin"]
        KeyWait(k)
    ; lệnh có phím gốc thì gửi thẳng phím đó, khỏi kéo chuột sang nút rồi kéo về
    GuiPhim(TheoMa[ma], TimModaris(), PhimGoc)
}

; ----- Độ trễ -----
DatDoTre(k, *) {
    global DoTre
    DoTre := k
    IniWrite(k, FILE_CAI, "chung", "do_tre")
    VeDoTre()
    BaoTip("Độ trễ khi bấm lệnh: " TEN_DO_TRE[k])
}

DoiPhimGoc(*) {
    global PhimGoc
    PhimGoc := !PhimGoc
    IniWrite(PhimGoc ? "1" : "0", FILE_CAI, "chung", "phim_rieng_gui_phim_goc")
    VeDoTre()
}

VeDoTre() {
    for k, t in TEN_DO_TRE
        k = DoTre ? MenuDoTre.Check(t) : MenuDoTre.Uncheck(t)
    PhimGoc ? MenuDoTre.Check(TEN_PHIM_GOC) : MenuDoTre.Uncheck(TEN_PHIM_GOC)
}

; BlockInput("MouseMove") để lại móc chuột: từ đó mọi cú rê chuột đều phải đi qua thanh công cụ.
; Bấm xong thì gỡ ra (đợi 0,3 giây, bấm liền nhiều lệnh thì gỡ một lần).
MoKhoaChuot() {
    BlockInput("MouseMoveOff")
    SetTimer(GoMocChuot, -300)
}
GoMocChuot() => InstallMouseHook(false)

PhimCua(ma) {
    for hk, m in PhimRieng
        if (m = ma)
            return hk
    return ""
}

TenPhim(hk) {
    if (hk = "")
        return ""
    t := ""
    while (StrLen(hk) > 1 && InStr("^!+#", SubStr(hk, 1, 1))) {
        k := SubStr(hk, 1, 1), hk := SubStr(hk, 2)
        t .= (k = "^" ? "Ctrl" : k = "!" ? "Alt" : k = "+" ? "Shift" : "Win") " + "
    }
    return t StrUpper(SubStr(hk, 1, 1)) SubStr(hk, 2)
}

CotPhim(c) {
    r := PhimCua(c.ma)
    return r != "" ? TenPhim(r) " ★ (" PhimDoc(c.phim) ")" : PhimDoc(c.phim)
}

; đưa về một dạng để so: bỏ { }, chữ thường, sắp xếp ký hiệu Ctrl/Alt/Shift
ChuanPhim(k) {
    k := StrLower(StrReplace(StrReplace(k, "{"), "}"))
    bo := ""
    while (StrLen(k) > 1 && InStr("^!+#", SubStr(k, 1, 1)))
        bo .= SubStr(k, 1, 1), k := SubStr(k, 2)
    s := ""
    for x in ["^", "!", "+", "#"]
        if InStr(bo, x)
            s .= x
    return s k
}

DatPhimDong(r) {
    if (r && r <= DangHien.Length)
        DatPhim(DangHien[r].ma)
}

DatPhim(ma, *) {
    global gK
    if !TheoMa.Has(ma)
        return
    c := TheoMa[ma]
    if (c.phim = "" && !CoNut(c.ma)) {
        BaoTip("«" c.vi "» chưa có phím gốc trong Modaris nên chưa gán phím riêng được.")
        return
    }
    if gK
        try gK.Destroy()
    try An()
    gK := Gui("+AlwaysOnTop -MinimizeBox", "Đặt phím tắt riêng")
    gK.SetFont("s10", "Segoe UI")
    gK.Add("Text", "w380", "Lệnh: " c.vi "`nPhím gốc Modaris: " PhimDoc(c.phim))
    gK.Add("Text", "w380 cGray", "Bấm nút «Ghi phím» rồi bấm phím muốn dùng (vd. W, Ctrl+1, Alt+Q, F9):")
    o := gK.Add("Edit", "w270 ReadOnly", TenPhim(PhimCua(ma)))
    bG := gK.Add("Button", "x+8 yp-1 w102", "Ghi phím")
    tb := gK.Add("Text", "xm w380 r3 cRed", "")
    b1 := gK.Add("Button", "w120", "Lưu")
    b2 := gK.Add("Button", "x+8 yp w120", "Xóa phím riêng")
    b3 := gK.Add("Button", "x+8 yp w120", "Hủy")
    ghi := {hk: PhimCua(ma)}
    bG.OnEvent("Click", (*) => GhiPhim(o, tb, ghi))
    b1.OnEvent("Click", (*) => LuuPhim(ma, ghi.hk, tb))
    b2.OnEvent("Click", (*) => (DongK(), XoaPhim(ma)))
    b3.OnEvent("Click", (*) => DongK())
    gK.OnEvent("Escape", (*) => DongK())
    gK.Show("AutoSize Center")
    GhiPhim(o, tb, ghi)
}

; Ghi 1 phím bấm (có hoặc không Ctrl/Alt/Shift/Win), kể cả phím chữ đơn như W
GhiPhim(o, tb, ghi) {
    static ih := 0
    if ih
        try ih.Stop()
    o.Value := "… đang chờ anh bấm phím …"
    tb.Text := ""
    ih := InputHook("L0 T15")
    ih.KeyOpt("{All}", "ES")
    ih.KeyOpt("{LCtrl}{RCtrl}{LAlt}{RAlt}{LShift}{RShift}{LWin}{RWin}", "-ES")
    ih.OnEnd := XongGhi
    ih.Start()
    XongGhi(h) {
        if (h.EndReason != "EndKey") {
            o.Value := TenPhim(ghi.hk)
            return
        }
        m := ""
        for x in ["^", "!", "+", "#"]
            if InStr(h.EndMods, x)
                m .= x
        k := h.EndKey
        if (StrLen(k) = 1)
            k := StrLower(k)
        ghi.hk := m k
        o.Value := TenPhim(ghi.hk)
    }
}

LuuPhim(ma, hk, tb) {
    global gK
    if (hk = "") {
        tb.Text := "Chưa bấm phím nào."
        return
    }
    n := ChuanPhim(hk)
    if (n = ChuanPhim(PHIM_MO) || n = ChuanPhim(PHIM_THANH)) {
        tb.Text := "Phím này thanh công cụ đã dùng (" PHIM_MO_DOC " / " PHIM_THANH_DOC "). Chọn phím khác."
        return
    }
    if (n = "escape" || n = "enter" || n = "delete" || n = "backspace" || n = "tab") {
        tb.Text := "Không nên dùng phím này, Modaris cần nó. Chọn phím khác."
        return
    }
    if !RegExMatch(n, "^[\^!+#]") && !RegExMatch(n, "^f\d{1,2}$") {
        if (MsgBox("Phím không có Ctrl/Alt sẽ chiếm phím này khi gõ chữ/số trong Modaris (kể cả lúc nhập số đo).`nVẫn dùng?", "Phím tắt riêng", "YesNo Icon! Owner" gK.Hwnd) != "Yes")
            return
    }
    for c in DuLieu {
        if (c.ma != ma && c.phim != "" && ChuanPhim(PhimAHK(c.phim)) = n) {
            if (MsgBox("Phím " TenPhim(hk) " đang là phím gốc của lệnh Modaris «" c.vi "».`nGán phím riêng sẽ che lệnh đó. Vẫn dùng?", "Phím tắt riêng", "YesNo Icon! Owner" gK.Hwnd) != "Yes")
                return
            break
        }
    }
    cu := ""
    for k, m in PhimRieng
        if (ChuanPhim(k) = n && m != ma)
            cu := k
    if (cu != "") {
        if (MsgBox("Phím " TenPhim(hk) " đang gán cho «" TheoMa[PhimRieng[cu]].vi "».`nChuyển sang lệnh này?", "Phím tắt riêng", "YesNo Icon? Owner" gK.Hwnd) != "Yes")
            return
        try IniDelete(FILE_CAI, "phim_rieng", cu)
    }
    if ((k := PhimCua(ma)) != "")
        try IniDelete(FILE_CAI, "phim_rieng", k)
    IniWrite(ma, FILE_CAI, "phim_rieng", hk)
    DongK()
    SauKhiDoiPhim()
    BaoTip("Đã gán " TenPhim(hk) " → «" TheoMa[ma].vi "».")
}

XoaPhim(ma) {
    if ((k := PhimCua(ma)) = "")
        return
    try IniDelete(FILE_CAI, "phim_rieng", k)
    SauKhiDoiPhim()
    BaoTip("Đã xóa phím riêng của «" TheoMa[ma].vi "».")
}

SauKhiDoiPhim() {
    DocPhimRieng()
    DungMenu()
    DungThanh()
    if (gDs && WinExist("ahk_id " gDs.Hwnd))
        VeDsPhim()
}

MoDsPhim(*) {
    global gDs, lvDs
    if gDs
        try gDs.Destroy()
    gDs := Gui("+AlwaysOnTop", "Phím tắt riêng của tôi")
    gDs.SetFont("s10", "Segoe UI")
    gDs.Add("Text", "w620", "Phím riêng chỉ chạy khi đang ở cửa sổ Modaris. Thêm phím: mở 🔍 (" PHIM_MO_DOC "), chọn lệnh, bấm F2.")
    lvDs := gDs.Add("ListView", "w620 r14 -Multi Grid", ["Phím riêng", "Lệnh", "Phím gốc Modaris"])
    lvDs.ModifyCol(1, 150), lvDs.ModifyCol(2, 330), lvDs.ModifyCol(3, 130)
    lvDs.OnEvent("DoubleClick", (*) => (r := lvDs.GetNext(0, "F")) ? DatPhim(DsMa[r]) : 0)
    b1 := gDs.Add("Button", "w130", "Đổi phím…")
    b2 := gDs.Add("Button", "x+8 yp w130", "Xóa phím")
    b4 := gDs.Add("Button", "x+8 yp w130", "Thêm phím…")
    b3 := gDs.Add("Button", "x+8 yp w130", "Đóng")
    b1.OnEvent("Click", (*) => (r := lvDs.GetNext(0, "F")) ? DatPhim(DsMa[r]) : 0)
    b2.OnEvent("Click", (*) => (r := lvDs.GetNext(0, "F")) ? XoaPhim(DsMa[r]) : 0)
    b4.OnEvent("Click", (*) => (DongDs(), MoBang()))
    b3.OnEvent("Click", (*) => DongDs())
    gDs.OnEvent("Escape", (*) => DongDs())
    VeDsPhim()
    gDs.Show("AutoSize Center")
}

VeDsPhim() {
    global DsMa
    DsMa := []
    lvDs.Delete()
    for hk, ma in PhimRieng {
        if !TheoMa.Has(ma)
            continue
        DsMa.Push(ma)
        lvDs.Add(, TenPhim(hk), TheoMa[ma].vi, PhimDoc(TheoMa[ma].phim))
    }
    if DsMa.Length
        lvDs.Modify(1, "Select Focus")
}

DongK() {
    global gK
    if gK
        try gK.Destroy()
    gK := 0
}

DongDs() {
    global gDs
    if gDs
        try gDs.Destroy()
    gDs := 0
}

; ============================================================
;  BẤM THẲNG NÚT LỆNH CỦA MODARIS
;  Mỗi nút lệnh ở khung bên phải Modaris là một khung con tên "ButtonCommand[mã]"
;  (dò bằng kham-pha-modaris.ahk trên V8R5). Thanh mở đúng nhóm F1…F8 rồi bấm vào nút đó,
;  nên chạy được cả lệnh không có phím tắt. Chuột về lại chỗ cũ ngay.
; ============================================================
CoNut(ma) => NUT_MODARIS.Has(ma)

TimNut(h, ten) {
    global NutHwnd, NutCuaSo
    DetectHiddenWindows(true)
    if (NutCuaSo != h) {
        NutHwnd := Map(), NutCuaSo := h
        for ch in WinGetControlsHwnd("ahk_id " h) {
            try {
                t := ControlGetText(ch)     ; WM_GETTEXT: đọc được cả khung của chương trình khác
                if (SubStr(t, 1, 14) = "ButtonCommand[")
                    NutHwnd[SubStr(t, 15, -1)] := ch
            }
        }
        Ghi("dò nút: cửa sổ " Format("0x{:X}", h) " «" WinGetTitle("ahk_id " h) "» → " NutHwnd.Count " nút")
    }
    if (NutHwnd.Has(ten) && DllCall("IsWindow", "Ptr", NutHwnd[ten]))
        return NutHwnd[ten]
    if NutHwnd.Has(ten) {        ; Modaris dựng lại khung → dò lại
        NutCuaSo := 0
        return TimNut(h, ten)
    }
    return 0
}

NutHien(ch) => ch && DllCall("IsWindowVisible", "Ptr", ch) && (WinGetPos(, , &w, &hh, "ahk_id " ch), w > 4 && hh > 4)

BamVao(ch) {
    WinGetPos(&x, &y, &w, &hh, "ahk_id " ch)
    CoordMode("Mouse", "Screen")
    MouseGetPos(&mx, &my)
    ; Modaris cần thấy chuột đi vào nút trước khi bấm, nên rê vào, chờ chút rồi mới bấm
    ; khóa chuột tay trong lúc bấm (~40 ms, chỉnh được ở menu khay): anh lỡ di chuột lúc này thì cú bấm không bị
    ; trượt sang nút khác. Cú bấm gửi kèm tọa độ nên luôn rơi đúng giữa nút.
    cx := x + w // 2, cy := y + hh // 2
    cho := DO_TRE[DoTre]
    BlockInput("MouseMove")
    try {
        MouseMove(cx - 3, cy, 0)
        Sleep(cho[1])
        MouseMove(cx, cy, 0)
        Sleep(cho[2])
        Click(cx, cy)
        Sleep(cho[3])
        MouseMove(mx, my, 0)
    } finally
        MoKhoaChuot()
}

; chỉ cho chạy 1 thanh công cụ: tắt các bản khác (vd. bản cài sẵn + bản chạy thử) để không đè nhau gây chớp
TatBanKhac() {
    try {
        for p in ComObjGet("winmgmts:").ExecQuery("Select ProcessId, CommandLine from Win32_Process where Name like 'AutoHotkey%' or Name like 'ThanhCongCuModaris%'") {
            if (p.ProcessId = DllCall("GetCurrentProcessId"))
                continue
            cl := p.CommandLine ""
            if (InStr(cl, "thanh-cong-cu-modaris.ahk") || InStr(cl, "ThanhCongCuModaris.exe")) {
                Ghi("tắt bản thanh công cụ khác đang chạy: PID " p.ProcessId "  " cl)
                try ProcessClose(p.ProcessId)
            }
        }
    }
}

; đang chạy mà vẫn thấy thanh công cụ thứ hai thì dẹp, chỉ giữ thanh này
DonThanhThua() {
    static daBao := false
    if !ConCuaSo()
        return
    for h in WinGetList("Thanh công cụ Modaris ahk_class AutoHotkeyGUI") {
        try {
            if (h = gT.Hwnd || WinGetTitle("ahk_id " h) != "Thanh công cụ Modaris")
                continue
            pid := WinGetPID("ahk_id " h)
            Ghi("thấy thanh thừa: PID " pid)
            if (pid = DllCall("GetCurrentProcessId")) {
                DllCall("DestroyWindow", "Ptr", h)
                continue
            }
            ProcessClose(pid)
            if (ProcessWaitClose(pid, 1) && !daBao) {
                daBao := true
                BaoTip("Đang có hai thanh công cụ cùng chạy mà em không tắt được thanh kia.`nBấm chuột phải vào chữ H còn lại ở khay, chọn Exit.")
            }
        }
    }
}

Ghi(t) {
    if !GHI_NHAT_KY
        return
    try FileAppend(FormatTime(, "HH:mm:ss") "  " t "`n", A_ScriptDir "\nhat-ky.txt", "UTF-8")
}

BamNut(c, h) {
    ten := NUT_MODARIS[c.ma]
    Ghi("bấm " c.ma " → nút " ten)
    if !WinActive("ahk_id " h) {
        WinActivate("ahk_id " h)
        WinWaitActive("ahk_id " h, , 2)
    }
    KeyWait("LButton")
    ch := TimNut(h, ten)
    Ghi("  khung " ch " hiện=" (ch ? NutHien(ch) : 0))
    if !ch
        return false
    if !NutHien(ch) {
        ; mở nhóm F1…F8 chứa lệnh: bấm nút nhóm lớn, hoặc nút nhóm nhỏ ở dưới
        so := c.nhom = "~F1" ? 10 : RegExMatch(c.nhom, "^F(\d)$", &m) ? Integer(m[1]) + 1 : 0
        if !so
            return false
        for ten2 in ["deck" so, "deck" so "mini"] {
            nh := TimNut(h, ten2)
            Ghi("  nhóm " ten2 " khung " nh " hiện=" (nh ? NutHien(nh) : 0))
            if NutHien(nh) {
                BamVao(nh)
                loop 20 {          ; chờ nhóm mở xong (tối đa ~400 ms), có là bấm luôn
                    Sleep(20)
                    if NutHien(TimNut(h, ten))
                        break
                }
                break
            }
        }
        ch := TimNut(h, ten)
        if !NutHien(ch)
            return false
    }
    WinGetPos(&x, &y, &w, &hh, "ahk_id " ch)
    Ghi("  bấm tại " x "," y " " w "x" hh)
    BamVao(ch)
    return true
}

