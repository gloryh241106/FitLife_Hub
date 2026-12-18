# KB05_AVR: Kết quả đo trung bình của KB05 (lấp đầy theo khung giờ và chi nhánh)

Người làm: Hoàng. Số đo thật trên CSDL `CSDLNC_FITLIFE_HUB`, dữ liệu mô phỏng 1.304.717 dòng (CHECKIN 750.000; CHITIET_HOADON 129.600; HOADON và LICHHEN mỗi bảng 72.000). Đây là nguồn số đo duy nhất của KB05; phân tích ở `docs/bao_cao/P5.05_giai_phap_ket_qua_KB05_07.md`, phương án thay thế ở `KB05_PA_thay_the.md`.

**Môi trường đo:** SQL Server 2025 RTM-GDR (17.0.1165.4), Standard Developer Edition, cài trực tiếp trên Windows 11 Home (không phải Docker), 18 CPU logic, SQL Server thấy 15.800 MB RAM. Máy cá nhân của Hoàng, không có tải khác do nhóm chủ động chạy. Chỉ so sánh được Base và Opt trên cùng máy này.

**Cách đo (mỗi lần):** kết nối mới, `CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`, `SET STATISTICS IO, TIME ON`, Actual Execution Plan (`SET STATISTICS XML ON`); 2 lần, trung bình = (lần 1 + lần 2) / 2. I/O cộng trên mọi bảng và worktable của lệnh `EXEC`; CPU và Elapsed lấy từ dòng `SQL Server Execution Times` cuối (không tính biên dịch). Tệp thô: `Base/` và `Opt/` theo tên `KB05_<lần>_<STT>.rpt` và `.sqlplan`; lệnh tương đương ở `sql/baseline/KB05_07_do_baseline.sql`, `sql/baseline/KB05_07_do_opt.sql`. Ảnh plan: `Base/KB05_01_01.png`, `Opt/KB05_01_01.png` (STT 01, chụp bằng SSMS 22 từ `.sqlplan` cùng tên; Opt chỉ chụp câu lệnh đọc `TH_LAPDAY_GIO`).

**Trạng thái Base:** chỉ có khóa chính và các chỉ mục UNIQUE của DDL; chưa chạy script nào trong `sql/solutions/`; `ALLOW_SNAPSHOT_ISOLATION` TẮT. **Opt (P3.15):** đã chạy `KB05_01_index.sql`, `KB05_02_proc_opt.sql`; đối chiếu Opt = Base đạt 85/85 ca (`sql/tests/KB05_doi_chieu.sql`). Trước khi đo đã làm mới `TH_LAPDAY_GIO` cho 01/08 đến 30/11/2026 (35.136 dòng, không tính vào số đo); ngày chạy 16/12/2026, dữ liệu kết thúc 30/11/2026 nên ca đo không có phần "ngày hiện tại tính trực tiếp từ CHECKIN".

**Tham số đo (giả định của người đo):** kỳ 01/11/2026 đến trước 01/12/2026; STT 02 dùng `CN01`. Tháng 11/2026 có 749.238 lượt có giờ ra và 762 lượt thiếu giờ ra.

## STT 01: toàn hệ thống, một tháng (ca nặng nhất)

```
EXEC dbo.usp_KB05_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL;   -- Opt: usp_KB05_Opt
```

Bảng 1. KB05 STT 01, trả 6.120 dòng (12 chi nhánh x 30 ngày x 17 khung giờ) ở cả hai phía

| Chỉ số | Base lần 1 | Base lần 2 | Base TB | Opt lần 1 | Opt lần 2 | Opt TB | Mức giảm |
|---|---|---|---|---|---|---|---|
| CPU time (ms) | 43.094 | 38.781 | 40.937,5 | 125 | 140 | 132,5 | 99,7% |
| Elapsed time (ms) | 44.311 | 39.527 | 41.919 | 183 | 179 | 181 | 99,6% |
| Scan count | 37 | 37 | 37 | 24 | 24 | 24 | 35,1% |
| Logical reads | 2.326.398 | 2.326.398 | 2.326.398 | 969 | 969 | 969 | 99,96% |
| Physical reads | 6 | 6 | 6 | 16 | 16 | 16 | -166,7% |
| Read-ahead reads | 17.218 | 17.218 | 17.218 | 452 | 452 | 452 | 97,4% |

Bảng 1b. I/O theo bảng, STT 01 (trung bình hai lần; "–" là không xuất hiện)

| Bảng | Base scan | Base logical | Base physical | Base read-ahead | Opt scan | Opt logical | Opt physical | Opt read-ahead |
|---|---|---|---|---|---|---|---|---|
| CHECKIN | 2 | 15.680 | 3 | 7.836 | – | – | – | – |
| Worktable | 2 | 2.310.623 | 0 | 9.254 | 0 | 0 | 0 | 79 |
| TH_LAPDAY_GIO | – | – | – | – | 13 | 308 | 12 | 214 |
| #Ngay (bảng tạm) | – | – | – | – | 2 | 472 | 0 | 0 |
| #CN (bảng tạm) | – | – | – | – | 2 | 29 | 0 | 0 |
| #DaCo (bảng tạm) | – | – | – | – | 0 | 121 | 0 | 0 |
| #TT (bảng tạm) | – | – | – | – | 1 | 0 | 0 | 0 |
| Workfile | – | – | – | – | 2 | 32 | 1 | 31 |
| CHINHANH | 1 | 2 | 1 | 0 | 1 | 2 | 1 | 0 |
| syscolpars | 2 | 3 | 2 | 128 | 2 | 3 | 2 | 128 |
| sysobjvalues | 30 | 90 | 0 | 0 | 1 | 2 | 0 | 0 |

## STT 02: một chi nhánh (CN01), một tháng

```
EXEC dbo.usp_KB05_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = 'CN01';   -- Opt: usp_KB05_Opt
```

Bảng 2. KB05 STT 02, trả 510 dòng (30 ngày x 17 khung giờ) ở cả hai phía

| Chỉ số | Base lần 1 | Base lần 2 | Base TB | Opt lần 1 | Opt lần 2 | Opt TB | Mức giảm |
|---|---|---|---|---|---|---|---|
| CPU time (ms) | 3.469 | 3.828 | 3.648,5 | 78 | 94 | 86 | 97,6% |
| Elapsed time (ms) | 3.582 | 4.009 | 3.795,5 | 95 | 110 | 102,5 | 97,3% |
| Scan count | 37 | 37 | 37 | 10 | 10 | 10 | 73,0% |
| Logical reads | 152.142 | 152.142 | 152.142 | 1.300 | 1.300 | 1.300 | 99,1% |
| Physical reads | 6 | 6 | 6 | 5 | 5 | 5 | 16,7% |
| Read-ahead reads | 8.714 | 8.714 | 8.714 | 132 | 132 | 132 | 98,5% |

Bảng 2b. I/O theo bảng, STT 02 (trung bình hai lần)

| Bảng | Base scan | Base logical | Base physical | Base read-ahead | Opt scan | Opt logical | Opt physical | Opt read-ahead |
|---|---|---|---|---|---|---|---|---|
| CHECKIN | 2 | 15.680 | 3 | 7.836 | – | – | – | – |
| Worktable | 2 | 136.367 | 0 | 750 | 0 | 0 | 0 | 0 |
| TH_LAPDAY_GIO | – | – | – | – | 1 | 1.067 | 2 | 4 |
| #Ngay (bảng tạm) | – | – | – | – | 2 | 98 | 0 | 0 |
| #CN (bảng tạm) | – | – | – | – | 2 | 7 | 0 | 0 |
| #DaCo (bảng tạm) | – | – | – | – | 0 | 121 | 0 | 0 |
| #TT (bảng tạm) | – | – | – | – | 1 | 0 | 0 | 0 |
| CHINHANH | 1 | 2 | 1 | 0 | 1 | 2 | 1 | 0 |
| syscolpars | 2 | 3 | 2 | 128 | 2 | 3 | 2 | 128 |
| sysobjvalues | 30 | 90 | 0 | 0 | 1 | 2 | 0 | 0 |

## Nhận xét plan

- **Base:** CHECKIN là Clustered Index Scan trên `PK_CHECKIN` hai lần (lượt có giờ ra và lượt thiếu giờ ra), 15.680 trang mỗi lần; STT 02 (chỉ `CN01`) vẫn quét đủ 750.000 dòng (khóa chính không dẫn bằng thời gian). Không Key Lookup, không partition. Chi phí chính là bước tách lượt theo 25 độ lệch giờ (CROSS APPLY): Table Spool đọc lại 25 lần, tạo 1.585.317 dòng trung gian từ 749.238 lượt, `Worktable` 2.310.623 trang (hơn 99% đọc logic của STT 01); Sort tràn tempdb (SpillToTempDb, cấp 1,18 GB vẫn tràn). Ước lượng lệch: 91.194 dòng so với thực 749.238 ở quét CHECKIN. Plan chạy một luồng.
- **Opt:** CHECKIN không còn trong STATISTICS IO. `TH_LAPDAY_GIO` (205 trang, 35.136 dòng) được đọc bằng Clustered Index Seek (8.640 dòng, bước kiểm ngày đã làm mới) và Clustered Index Scan toàn bảng ở câu lệnh cuối (khóa chính dẫn bằng `MaCN`, không có chỉ mục theo `Ngay`; bảng tăng khoảng 8.640 dòng mỗi tháng nên bước này sẽ tốn thêm). STT 02: 1.067 lần đọc logic vì Nested Loops seek 510 lần.
- `IX_CHECKIN_MaCN_ThoiGianVao` (4.679 trang, 36,6 MB) không được dùng ở ca đo nào của Opt vì mọi ngày đã đóng; vẫn phải bảo trì cho mọi INSERT và UPDATE CHECKIN. CHECKIN chưa phân vùng nên không có Actual Partition Count.
- **Mốc ">1 phút":** Base STT 01 chạy trung bình 41,9 giây (lần 1: 44,3 giây, lần 2: 39,5 giây), chưa vượt 1 phút; Opt 0,18 giây.

## Chi phí ghi và bảo trì (Chap07: đọc nhanh, ghi chậm)

Đo trên bản sao `FitLife_Test_P318` (khôi phục từ `CSDLNC_FITLIFE_HUB_baseline.bak`), mỗi phép 5 lần, cache ấm, trong giao dịch `ROLLBACK`; Base là chưa có chỉ mục, Opt là có `IX_CHECKIN_MaCN_ThoiGianVao`. Lượt thử là bản sao lượt đã đóng, lùi 20 ngày sang tháng 12/2026. Tệp: `Opt/KB05_GHI_*.rpt`.

Bảng 3. Chi phí ghi của KB05 (trung bình 5 lần; đợt đo chính thức)

| Phép ghi trên CHECKIN | Base | Opt | Tăng |
|---|---|---|---|
| INSERT 25.000 dòng, một lệnh (ms) | 190 | 365 | 1,9 lần |
| UPDATE `ThoiGianRa` 25.000 dòng, một lệnh (ms) | 60 | 393 | 6,5 lần |
| Log của hai phép trên (KB) | 7.214 | 17.199 | 2,4 lần |
| INSERT từng dòng (micro giây/dòng) | 20 | 27 | 1,35 lần |
| UPDATE giờ ra từng dòng (micro giây/dòng) | 14 | 87 | 6,2 lần |

Thời gian ghi trên máy này dao động khoảng 1,5 đến 2,5 lần giữa các đợt đo: đợt đo phương án thay thế (`KB05_PA_thay_the.md`) cho UPDATE từng dòng Base 23 micro giây, INSERT 25.000 dòng Base 235 ms và UPDATE 25.000 dòng Opt 155 ms, so với 14 micro giây, 190 ms và 393 ms ở bảng trên; bảng trên là số chính thức, chiều tăng thì nhất quán. Mỗi thao tác ghi đơn lẻ vẫn dưới 0,1 ms. Tải ghi thêm mỗi ngày: INSERT 25.000 x 7 micro giây khoảng 0,2 giây, UPDATE 25.000 x 73 micro giây khoảng 1,8 giây.

Bảng 3b. Chi phí làm mới `TH_LAPDAY_GIO` (cold cache, hai lần)

| Phép | CPU (ms) | Elapsed (ms) | Logical reads |
|---|---|---|---|
| `usp_KB05_CapNhatTongHop` một ngày (15/11/2026) | 2.149 | 608,5 | 506.870 |
| `usp_KB05_CapNhatTongHop` cả tháng 11/2026 | 60.562 | 12.586 | 19.843.201 |

Làm mới một ngày chạy một lần mỗi ngày sau giờ đóng cửa (plan song song nên CPU lớn hơn Elapsed). Dung lượng thêm: `IX_CHECKIN_MaCN_ThoiGianVao` 4.679 trang (36,6 MB; CHECKIN 15.680 trang), `TH_LAPDAY_GIO` 205 trang (1,6 MB).

## Ghi chú

- Số đo chỉ đúng với môi trường ghi ở đầu tệp; mỗi STT chỉ 2 lần đo, dao động Elapsed vài chục ms không đáng kể so với mức giảm. Physical reads của Opt cao hơn Base vì Opt đọc nhiều bảng nhỏ (bảng tạm, bảng hệ thống), số tuyệt đối nhỏ.
- Mức giảm âm nghĩa là Opt lớn hơn Base.
