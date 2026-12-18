# KB07_AVR: Kết quả đo trung bình của KB07 (hoa hồng PT theo nơi công tác lúc dạy)

Người làm: Hoàng. Số đo thật trên CSDL `CSDLNC_FITLIFE_HUB`, dữ liệu mô phỏng 1.304.717 dòng (CHECKIN 750.000; CHITIET_HOADON 129.600; HOADON và LICHHEN mỗi bảng 72.000). Đây là nguồn số đo duy nhất của KB07; phân tích ở `docs/bao_cao/P5.05_giai_phap_ket_qua_KB05_07.md`, phương án thay thế ở `KB07_PA_thay_the.md`.

**Môi trường đo:** SQL Server 2025 RTM-GDR (17.0.1165.4), Standard Developer Edition, cài trực tiếp trên Windows 11 Home (không phải Docker), 18 CPU logic, SQL Server thấy 15.800 MB RAM. Máy cá nhân của Hoàng, không có tải khác do nhóm chủ động chạy. Chỉ so sánh được Base và Opt trên cùng máy này.

**Cách đo (mỗi lần):** kết nối mới, `CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`, `SET STATISTICS IO, TIME ON`, Actual Execution Plan (`SET STATISTICS XML ON`); 2 lần, trung bình = (lần 1 + lần 2) / 2. I/O cộng trên mọi bảng và worktable của lệnh `EXEC`; CPU và Elapsed lấy từ dòng `SQL Server Execution Times` cuối (không tính biên dịch). Tệp thô: `Base/` và `Opt/` theo tên `KB07_<lần>_<STT>.rpt` và `.sqlplan`; lệnh tương đương ở `sql/baseline/KB05_07_do_baseline.sql`, `sql/baseline/KB05_07_do_opt.sql`. Ảnh plan: `Base/KB07_01_01.png`, `Opt/KB07_01_01.png` (câu lệnh đọc `TH_HOAHONG_THANG`), chụp bằng SSMS 22 từ `.sqlplan` cùng tên.

**Trạng thái Base:** chỉ có khóa chính và các chỉ mục UNIQUE của DDL; chưa chạy script nào trong `sql/solutions/`. **Opt (P3.15):** đã chạy `KB07_01_index.sql`, `KB07_02_proc_opt.sql`; đối chiếu Opt = Base đạt 20/20 ca (`sql/tests/KB07_doi_chieu.sql`). Trước khi đo STT 01 đã chốt `usp_KB07_TinhThang` cho tháng 08 đến 11/2026 (đơn giá 100.000, không tính vào số đo).

**Tham số đo (giả định của người đo):** kỳ 01/11/2026 đến trước 01/12/2026, tất cả PT, `@DonGiaBuoi` mặc định 100.000 đồng/buổi, cả hai result set. STT 03 dùng `NV007` tại 15/11/2026 10:00:00. Tháng 11/2026 có 15.156 buổi hoàn thành, 3 buổi dạy ở chi nhánh khác nơi công tác; `usp_KB07_Base` phân bổ đủ 15.156 buổi (result set 1: 104 dòng, result set 2: 0 dòng).

## STT 01: hoa hồng PT tháng 11/2026, tất cả PT

```
EXEC dbo.usp_KB07_Base @TuThoiDiem = '2026-11-01', @DenThoiDiem = '2026-12-01';   -- Opt: usp_KB07_Opt (đọc TH_HOAHONG_THANG)
```

Bảng 1. KB07 STT 01

| Chỉ số | Base lần 1 | Base lần 2 | Base TB | Opt lần 1 | Opt lần 2 | Opt TB | Mức giảm |
|---|---|---|---|---|---|---|---|
| CPU time (ms) | 266 | 312 | 289 | 15 | 16 | 15,5 | 94,6% |
| Elapsed time (ms) | 273 | 322 | 297,5 | 18 | 21 | 19,5 | 93,4% |
| Scan count | 9 | 9 | 9 | 4 | 4 | 4 | 55,6% |
| Logical reads | 91.947 | 91.947 | 91.947 | 422 | 422 | 422 | 99,5% |
| Physical reads | 6 | 6 | 6 | 6 | 6 | 6 | 0,0% |
| Read-ahead reads | 818 | 818 | 818 | 0 | 0 | 0 | 100,0% |

Bảng 1b. I/O theo bảng, STT 01 (trung bình hai lần; "–" là không xuất hiện)

| Bảng | Base scan | Base logical | Base physical | Base read-ahead | Opt scan | Opt logical | Opt physical | Opt read-ahead |
|---|---|---|---|---|---|---|---|---|
| Worktable | 3 | 90.937 | 0 | 0 | – | – | – | – |
| LICHHEN | 1 | 818 | 3 | 814 | – | – | – | – |
| LICHSU_CONGTAC | 1 | 4 | 1 | 2 | – | – | – | – |
| #Buoi (bảng tạm) | 2 | 182 | 0 | 0 | – | – | – | – |
| TH_HOAHONG_THANG | – | – | – | – | 3 | 6 | 2 | 0 |
| TH_HOAHONG_THIEUCANCU | – | – | – | – | 1 | 0 | 0 | 0 |
| NHANVIEN | 1 | 4 | 1 | 2 | 0 | 208 | 3 | 0 |
| CHINHANH | 1 | 2 | 1 | 0 | 0 | 208 | 1 | 0 |

Ở Opt, NHANVIEN và CHINHANH mỗi bảng 208 lần đọc logic là Nested Loops seek 104 lần (mỗi lần 2 trang).

## STT 02: đối chứng cách tính SAI (chi nhánh hiện tại, chỉ để so sánh)

```
EXEC dbo.usp_KB07_SaiChiNhanhHienTai @TuThoiDiem = '2026-11-01', @DenThoiDiem = '2026-12-01';
```

Bảng 2. KB07 STT 02 (Base trả 96 dòng; Opt là đo lại khi đã có chỉ mục mới)

| Chỉ số | Base lần 1 | Base lần 2 | Base TB | Opt lần 1 | Opt lần 2 | Opt TB | Mức giảm |
|---|---|---|---|---|---|---|---|
| CPU time (ms) | 47 | 46 | 46,5 | 31 | 47 | 39 | 16,1% |
| Elapsed time (ms) | 61 | 62 | 61,5 | 43 | 50 | 46,5 | 24,4% |
| Scan count | 3 | 3 | 3 | 3 | 3 | 3 | 0,0% |
| Logical reads | 826 | 826 | 826 | 77 | 77 | 77 | 90,7% |
| Physical reads | 5 | 5 | 5 | 3 | 3 | 3 | 40,0% |
| Read-ahead reads | 818 | 818 | 818 | 71 | 71 | 71 | 91,3% |

I/O theo bảng: Base LICHHEN 818 logical (read-ahead 814), Opt LICHHEN 69 (read-ahead 67); LICHSU_CONGTAC và NHANVIEN mỗi bảng 4 ở cả hai phía.

## STT 03: tra nơi công tác tại thời điểm t (CN22, Q08)

```
SELECT * FROM dbo.fn_NoiCongTacTaiThoiDiem('NV007', '2026-11-15 10:00:00');
```

Bảng 3. KB07 STT 03, trả 1 dòng; I/O chỉ `LICHSU_CONGTAC` (scan 1, logical 2, physical 2, read-ahead 0) ở cả hai phía

| Chỉ số | Base lần 1 | Base lần 2 | Base TB | Opt lần 1 | Opt lần 2 | Opt TB | Mức giảm |
|---|---|---|---|---|---|---|---|
| CPU time (ms) | 15 | 0 | 7,5 | 0 | 0 | 0 | 100,0% |
| Elapsed time (ms) | 0 | 1 | 0,5 | 0 | 1 | 0,5 | 0,0% |
| Logical reads | 2 | 2 | 2 | 2 | 2 | 2 | 0,0% |

## STT 04 và 05: phương án thay thế (số liệu cho `KB07_PA_thay_the.md`)

```
EXEC dbo.usp_KB07_Opt @TuThoiDiem = '2026-11-01', @DenThoiDiem = '2026-12-01', @DungBangTongHop = 0;   -- STT 04: tính trực tiếp + chỉ mục
EXEC dbo.usp_KB07_Opt_Apply @TuThoiDiem = '2026-11-01', @DenThoiDiem = '2026-12-01';                    -- STT 05: OUTER APPLY TOP 1
```

Bảng 4. KB07 Opt STT 04 và 05 (trung bình hai lần; mức giảm so với Base STT 01)

| Chỉ số | STT 04 lần 1 | STT 04 lần 2 | STT 04 TB | Giảm | STT 05 lần 1 | STT 05 lần 2 | STT 05 TB | Giảm |
|---|---|---|---|---|---|---|---|---|
| CPU time (ms) | 250 | 265 | 257,5 | 10,9% | 328 | 313 | 320,5 | -10,9% |
| Elapsed time (ms) | 256 | 285 | 270,5 | 9,1% | 366 | 377 | 371,5 | -24,9% |
| Scan count | 9 | 9 | 9 | 0,0% | 30.319 | 30.319 | 30.319 | – |
| Logical reads | 91.198 | 91.198 | 91.198 | 0,8% | 182.126 | 182.126 | 182.126 | -98,1% |
| Physical reads | 4 | 4 | 4 | 33,3% | 6 | 6 | 6 | 0,0% |
| Read-ahead reads | 71 | 71 | 71 | 91,3% | 69 | 69 | 69 | 91,6% |

Bảng 4b. I/O theo bảng (trung bình hai lần)

| Bảng | STT 04 scan | STT 04 logical | STT 05 scan | STT 05 logical |
|---|---|---|---|---|
| Worktable | 3 | 90.937 | 15.158 | 151.557 |
| LICHSU_CONGTAC | 1 | 4 | 15.156 | 30.312 |
| LICHHEN | 1 | 69 | 1 | 69 |
| #Buoi (bảng tạm) | 2 | 182 | 2 | 182 |
| NHANVIEN, CHINHANH | 1 | 4, 2 | 1 | 4, 2 |

Tệp: `Opt/KB07_01_0N.rpt`, `Opt/KB07_02_0N.rpt` (N = STT 01 đến 05; lần 1 và 2), kèm `.sqlplan`; chi phí chốt tháng: `Opt/KB07_GHI_*.rpt`.

## Nhận xét plan

- **Base STT 01:** `LICHHEN` (818 trang) và `LICHSU_CONGTAC` (240 dòng) đều Clustered Index Scan, nối Hash Match; lọc trạng thái và kỳ giữ 15.156 trong 72.000 dòng. Chi phí chính là `COUNT(...) OVER (PARTITION BY MaLichHen)`: Sort rồi Table Spool đọc lại 15.157 lần, `Worktable` 90.937 trang, khoảng 99% đọc logic. STT 02 rẻ hơn 4,8 lần Elapsed vì không phải đếm số khoảng khớp, nhưng cho kết quả sai.
- **Opt STT 01:** Clustered Index Seek trên `PK_TH_HOAHONG_THANG` (104 dòng của tháng 11); `LICHHEN`, `LICHSU_CONGTAC` và `Worktable` không còn xuất hiện.
- **STT 04:** Index Seek trên `IX_LICHHEN_ThoiGianBatDau` (có lọc, 252 trang, 2,0 MB) giảm LICHHEN từ 818 xuống 69 trang nhưng `Worktable` 90.937 trang còn nguyên, nên tổng chỉ giảm 0,8% đọc logic và 9,1% Elapsed.
- **STT 05 (OUTER APPLY):** seek `PK_LICHSU_CONGTAC` 15.156 lần, Worktable 151.557 trang (vẫn phải đếm số khoảng khớp), nên đọc gấp 2 lần Base.
- **STT 03:** Clustered Index Seek `PK_LICHSU_CONGTAC`, 2 trang, không đổi; CPU 7,5 so với 0 ms nằm trong nhiễu của một lần đo 15 ms. Không partition.
- Mốc ">1 phút" không áp dụng: Base chỉ 297,5 ms.

## Chi phí ghi và bảo trì (Chap07: đọc nhanh, ghi chậm)

Đo trên bản sao `FitLife_Test_P318`, mỗi phép 5 lần, cache ấm, trong giao dịch `ROLLBACK`: 600 INSERT lịch hẹn "Đã đặt", rồi 480 UPDATE sang "Đã hoàn thành" (từng dòng một lệnh). Chỉ mục có lọc chỉ chịu chi phí ở lượt xác nhận hoàn thành (khoảng 480/ngày), không ở 600 lịch mới/ngày của KB02.

Bảng 5. Chi phí ghi của KB07 (trung bình 5 lần)

| Phép ghi | Base (chưa có chỉ mục) | Opt (có chỉ mục có lọc) | Tăng |
|---|---|---|---|
| INSERT lịch hẹn (micro giây/dòng) | 20,4 | 24,2 | 1,2 lần |
| UPDATE xác nhận hoàn thành (micro giây/dòng) | 11,0 | 20,8 | 1,9 lần |
| Log của cả hai phép (KB) | 218 | 288 | 1,3 lần |

Chốt tháng `usp_KB07_TinhThang` tháng 11/2026 (cold cache, hai lần): CPU 195,5 ms, Elapsed 275,5 ms, 91.410 đọc logic, cùng bậc với Base vì bản chất vẫn là truy vấn Base, chạy một lần mỗi tháng. Tải ghi thêm mỗi ngày: 480 UPDATE x khoảng 10 micro giây, chưa đến 5 ms. Dung lượng thêm: `IX_LICHHEN_ThoiGianBatDau` 252 trang (2,0 MB), `TH_HOAHONG_THANG` 5 trang cho 392 dòng.

## Ghi chú

- Số đo chỉ đúng với môi trường ghi ở đầu tệp; mỗi STT chỉ 2 lần đo nên Elapsed ở mức mili giây dao động; số đọc trang ổn định. Mức giảm âm nghĩa là Opt lớn hơn Base.
