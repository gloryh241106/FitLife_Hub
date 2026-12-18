# KB06_AVR: Kết quả đo trung bình của KB06 (doanh thu theo tháng)

Người làm: Hoàng. Số đo thật trên CSDL `CSDLNC_FITLIFE_HUB`, dữ liệu mô phỏng 1.304.717 dòng (CHECKIN 750.000; CHITIET_HOADON 129.600; HOADON và LICHHEN mỗi bảng 72.000). Đây là nguồn số đo duy nhất của KB06; phân tích ở `docs/bao_cao/P5.05_giai_phap_ket_qua_KB05_07.md`, phương án thay thế ở `KB06_PA_thay_the.md`.

**Môi trường đo:** SQL Server 2025 RTM-GDR (17.0.1165.4), Standard Developer Edition, cài trực tiếp trên Windows 11 Home (không phải Docker), 18 CPU logic, SQL Server thấy 15.800 MB RAM. Máy cá nhân của Hoàng, không có tải khác do nhóm chủ động chạy. Chỉ so sánh được Base và Opt trên cùng máy này.

**Cách đo (mỗi lần):** kết nối mới, `CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`, `SET STATISTICS IO, TIME ON`, Actual Execution Plan (`SET STATISTICS XML ON`); 2 lần, trung bình = (lần 1 + lần 2) / 2. I/O cộng trên mọi bảng và worktable của lệnh `EXEC`; CPU và Elapsed lấy từ dòng `SQL Server Execution Times` cuối (không tính biên dịch). Tệp thô: `Base/` và `Opt/` theo tên `KB06_<lần>_<STT>.rpt` và `.sqlplan`; lệnh tương đương ở `sql/baseline/KB05_07_do_baseline.sql`, `sql/baseline/KB05_07_do_opt.sql`. Ảnh plan: `Base/KB06_01_01.png`, `Opt/KB06_01_01.png` (câu lệnh đọc `TH_DOANHTHU_NGAY`), chụp bằng SSMS 22 từ `.sqlplan` cùng tên.

**Trạng thái Base:** chỉ có khóa chính và các chỉ mục UNIQUE của DDL; chưa chạy script nào trong `sql/solutions/`. **Opt (P3.15):** đã chạy `KB06_01_partition_hoadon.sql` (HOADON chia 18 phân vùng theo tháng trên 6 filegroup theo quý), `KB06_02_index.sql`, `KB06_03_proc_opt.sql`; đối chiếu Opt = Base đạt 32/32 ca (`sql/tests/KB06_doi_chieu.sql`). Trước khi đo đã chạy `usp_KB06_CapNhatTongHop` cho 01/08 đến 30/11/2026 (không tính vào số đo); ngày chạy 16/12/2026 sau dữ liệu (đến 30/11/2026) nên STT 01 và 02 không có phần "ngày hiện tại tính trực tiếp". `ALLOW_SNAPSHOT_ISOLATION` TẮT ở cả Base lẫn Opt (KB08 chưa cài trên CSDL này); hai phía so sánh được với nhau nhưng chưa đúng điều kiện mẫu đo, cần đo lại nếu nhóm bắt buộc điều kiện đó.

**Tham số đo (giả định của người đo):** kỳ 01/11/2026 đến trước 01/12/2026 (STT 02: 01/08 đến trước 01/12/2026); `@MaCN = NULL` (toàn công ty), `@MucGom = 'M'`, bán chạy `@Top = 10`. Tháng 11/2026 có 18.003 hóa đơn thành công, doanh thu 70.058.912.998 đồng (khớp truy vấn độc lập).

## STT 01: doanh thu theo tháng, toàn công ty, tháng 11/2026

```
EXEC dbo.usp_KB06_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'M';   -- Opt: usp_KB06_Opt
```

Bảng 1. KB06 STT 01, trả 13 dòng ở cả hai phía

| Chỉ số | Base lần 1 | Base lần 2 | Base TB | Opt lần 1 | Opt lần 2 | Opt TB | Mức giảm |
|---|---|---|---|---|---|---|---|
| CPU time (ms) | 62 | 109 | 85,5 | 31 | 62 | 46,5 | 45,6% |
| Elapsed time (ms) | 68 | 88 | 78 | 52 | 58 | 55 | 29,5% |
| Scan count | 21 | 21 | 21 | 5 | 5 | 5 | 76,2% |
| Logical reads | 1.851 | 1.851 | 1.851 | 375 | 375 | 375 | 79,7% |
| Physical reads | 7 | 7 | 7 | 4 | 4 | 4 | 42,9% |
| Read-ahead reads | 1.754 | 1.754 | 1.754 | 1 | 1 | 1 | 99,9% |

Bảng 1b. I/O theo bảng, STT 01 (trung bình hai lần; "–" là không xuất hiện)

| Bảng | Base scan | Base logical | Base physical | Base read-ahead | Opt scan | Opt logical | Opt physical | Opt read-ahead |
|---|---|---|---|---|---|---|---|---|
| HOADON | 10 | 960 | 3 | 911 | – | – | – | – |
| CHITIET_HOADON | 10 | 889 | 3 | 843 | – | – | – | – |
| TH_DOANHTHU_NGAY | – | – | – | – | 3 | 8 | 3 | 1 |
| #Ngay (bảng tạm) | – | – | – | – | 1 | 363 | 0 | 0 |
| CHINHANH | 1 | 2 | 1 | 0 | 1 | 2 | 1 | 0 |
| sysdbreg | – | – | – | – | 0 | 2 | 0 | 0 |

## STT 02: doanh thu theo tháng, toàn công ty, bốn tháng 08 đến 11/2026

```
EXEC dbo.usp_KB06_Base @TuNgay = '2026-08-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'M';   -- Opt: usp_KB06_Opt
```

Bảng 2. KB06 STT 02, trả 52 dòng (4 tháng x 13) ở cả hai phía

| Chỉ số | Base lần 1 | Base lần 2 | Base TB | Opt lần 1 | Opt lần 2 | Opt TB | Mức giảm |
|---|---|---|---|---|---|---|---|
| CPU time (ms) | 312 | 438 | 375 | 47 | 32 | 39,5 | 89,5% |
| Elapsed time (ms) | 115 | 148 | 131,5 | 58 | 59 | 58,5 | 55,5% |
| Scan count | 21 | 21 | 21 | 5 | 5 | 5 | 76,2% |
| Logical reads | 1.851 | 1.851 | 1.851 | 1.469 | 1.469 | 1.469 | 20,6% |
| Physical reads | 7 | 7 | 7 | 4 | 4 | 4 | 42,9% |
| Read-ahead reads | 2.076 | 2.074 | 2.075 | 6 | 6 | 6 | 99,7% |

Bảng 2b. I/O theo bảng, STT 02 (trung bình hai lần)

| Bảng | Base scan | Base logical | Base physical | Base read-ahead | Opt scan | Opt logical | Opt physical | Opt read-ahead |
|---|---|---|---|---|---|---|---|---|
| HOADON | 10 | 960 | 3 | 911 | – | – | – | – |
| CHITIET_HOADON | 10 | 889 | 3 | 843 | – | – | – | – |
| TH_DOANHTHU_NGAY | – | – | – | – | 3 | 14 | 3 | 6 |
| #Ngay (bảng tạm) | – | – | – | – | 1 | 1.451 | 0 | 0 |
| CHINHANH | 1 | 2 | 1 | 0 | 1 | 2 | 1 | 0 |
| sysdbreg | – | – | – | – | 0 | 2 | 0 | 0 |
| Worktable | 0 | 0 | 0 | 321 | 0 | 0 | 0 | 0 |

## STT 03: bán chạy tháng 11/2026 (Q05)

```
EXEC dbo.usp_KB06_BanChay_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL, @Top = 10;   -- Opt: usp_KB06_BanChay_Opt
```

Bảng 3. KB06 STT 03, trả 10 dòng ở cả hai phía (Opt tính từ nguồn, không dùng bảng tổng hợp)

| Chỉ số | Base lần 1 | Base lần 2 | Base TB | Opt lần 1 | Opt lần 2 | Opt TB | Mức giảm |
|---|---|---|---|---|---|---|---|
| CPU time (ms) | 156 | 187 | 171,5 | 203 | 203 | 203 | -18,4% |
| Elapsed time (ms) | 167 | 204 | 185,5 | 236 | 267 | 251,5 | -35,6% |
| Scan count | 4 | 4 | 4 | 5 | 5 | 5 | -25,0% |
| Logical reads | 1.767 | 1.767 | 1.767 | 918 | 918 | 918 | 48,0% |
| Physical reads | 8 | 8 | 8 | 7 | 7 | 7 | 12,5% |
| Read-ahead reads | 1.754 | 1.754 | 1.754 | 905 | 905 | 905 | 48,4% |

Bảng 3b. I/O theo bảng, STT 03 (trung bình hai lần)

| Bảng | Base scan | Base logical | Base physical | Base read-ahead | Opt scan | Opt logical | Opt physical | Opt read-ahead |
|---|---|---|---|---|---|---|---|---|
| HOADON | 1 | 915 | 3 | 911 | 2 | 114 | 2 | 110 |
| CHITIET_HOADON | 1 | 847 | 3 | 843 | 1 | 799 | 3 | 795 |
| GOIDICHVU | 1 | 2 | 1 | 0 | 1 | 2 | 1 | 0 |
| SANPHAM | 1 | 3 | 1 | 0 | 1 | 3 | 1 | 0 |

## STT 04: phương án chỉ partition + index, tháng 11/2026 (số liệu cho `KB06_PA_thay_the.md`)

```
EXEC dbo.usp_KB06_Opt @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'M', @DungBangTongHop = 0;
```

Bảng 4. KB06 Opt STT 04 (so sánh với Base STT 01)

| Chỉ số | Lần 1 | Lần 2 | Trung bình | So với Base STT 01 |
|---|---|---|---|---|
| CPU time (ms) | 141 | 187 | 164 | -91,8% |
| Elapsed time (ms) | 197 | 222 | 209,5 | -168,6% |
| Scan count | 8 | 8 | 8 | 61,9% |
| Logical reads | 991 | 991 | 991 | 46,5% |
| Physical reads | 9 | 9 | 9 | -28,6% |
| Read-ahead reads | 974 | 974 | 974 | 44,5% |

Bảng 4b. I/O theo bảng, STT 04 (trung bình hai lần)

| Bảng | Scan count | Logical reads | Physical reads | Read-ahead reads |
|---|---|---|---|---|
| CHITIET_HOADON | 1 | 799 | 3 | 795 |
| HOADON | 2 | 114 | 2 | 110 |
| Workfile | 3 | 72 | 3 | 69 |

#Ngay, CHINHANH, sysdbreg mỗi bảng 2 lần đọc logic.

## Nhận xét plan

- **Base:** HOADON và CHITIET_HOADON đều Clustered Index Scan trên khóa chính, nối bằng Hash Match, đọc đủ 915 và 848 trang (STT 01, 02 chạy song song DOP 9 nên Scan count 10 mỗi bảng; STT 03 một luồng). Lọc chỉ cắt dòng sau khi quét (HOADON trả 18.003 trong 72.000 dòng). STT 02 (4 tháng) đọc logic y hệt STT 01 vì Base luôn quét hết. Không partition.
- **Opt STT 01, 02:** hai bảng nguồn biến mất khỏi STATISTICS IO; `TH_DOANHTHU_NGAY` (1.460 dòng, 10 trang) chỉ 8 trang (Clustered Index Seek 360 dòng) và 14 trang. Phần lớn trang còn lại là bảng tạm `#Ngay` của thủ tục, nên STT 02 chỉ giảm 20,6% đọc logic dù giảm 55,5% Elapsed.
- **Opt STT 03, 04:** HOADON dùng Index Seek trên `IX_HOADON_ThoiDiemThanhToan` (có lọc) thay Clustered Index Scan, Actual Partition Count = 2 trên 18 (phân vùng 13 và 14, tức T10 và T11/2026; cận dưới `NgayLapHoaDon` lùi `@CuaSoNgay` = 31 ngày); HOADON giảm từ 915 xuống khoảng 114 trang. CHITIET_HOADON không phân vùng nên chỉ giảm từ 848 xuống 799 trang (Index Scan trên chỉ mục phủ, không Key Lookup). Phép nối đổi sang Merge Join (thêm Sort 18.003 dòng); STT 04 có SpillToTempDb mức 1 (Workfile 72 trang).
- **Elapsed chậm hơn Base ở STT 03 và 04** dù đọc ít hơn: hai bảng nguồn chỉ khoảng 7 MB nên Base đã nhanh và chạy song song, Opt thêm Sort, Merge Join và tập chỉ mục; chênh vài chục đến vài trăm ms với 2 lần đo.
- **Mốc ">1 phút":** Base chỉ 78 ms (STT 01), 131,5 ms (STT 02), 185,5 ms (STT 03), khoảng 1.850 lần đọc logic; không tái hiện được.

## Chi phí ghi và bảo trì (Chap07: đọc nhanh, ghi chậm)

Đo trên bản sao `FitLife_Test_P318`, mỗi phép 5 lần, cache ấm, trong giao dịch `ROLLBACK`. Base: chưa chỉ mục thêm, chưa partition; Opt: đủ partition + chỉ mục + `TH_DOANHTHU_NGAY`. Mỗi lượt: 600 hóa đơn kèm chi tiết chèn ở trạng thái "Chưa thanh toán", rồi 600 UPDATE xác nhận thanh toán (từng hóa đơn một lệnh). Tệp: `Opt/KB06_GHI_*.rpt`.

Bảng 5. Chi phí ghi của KB06 (trung bình 5 lần)

| Phép ghi | Base | Opt | Tăng |
|---|---|---|---|
| INSERT hóa đơn kèm chi tiết (micro giây/hóa đơn) | 83 | 114 | 1,4 lần |
| UPDATE xác nhận thanh toán (micro giây/hóa đơn) | 19 | 52 | 2,7 lần |
| Log của cả hai phép, 600 hóa đơn (KB) | 648 | 1.011 | 1,6 lần |

Bảng 5b. Chi phí làm mới `TH_DOANHTHU_NGAY` (cold cache, hai lần)

| Phép | CPU (ms) | Elapsed (ms) | Logical reads |
|---|---|---|---|
| `usp_KB06_CapNhatTongHop` một ngày (15/11/2026) | 31,5 | 72,5 | 2.174 |
| `usp_KB06_CapNhatTongHop` bốn tháng 08 đến 11/2026 | 335 | 215,5 | 4.831 |

Tải ghi thêm mỗi ngày: 600 hóa đơn x (31 + 33 micro giây) khoảng 38 ms; đợt làm mới khoảng 0,07 giây. Dung lượng thêm: `IX_HOADON_ThoiDiemThanhToan` 451 trang (3,5 MB), `IX_CHITIET_HOADON_MaHoaDon` 799 trang (6,2 MB), `PK_HOADON` nonclustered 181 trang (1,4 MB; clustered mới `CX_HOADON_NgayLapHoaDon` 944 trang so với 915 của PK cũ), `TH_DOANHTHU_NGAY` 10 trang. Đổi sang partition là thao tác một lần, khóa `Sch-M` trên HOADON, làm ngoài giờ và phải SPLIT thêm phân vùng khi sang tháng 03/2027. Nhiễu giữa các lần đo cùng cấu hình khoảng 1,5 lần.

## Ghi chú

- Số đo chỉ đúng với môi trường ghi ở đầu tệp; mỗi STT chỉ 2 lần đo nên Elapsed ở mức mili giây dao động; số đọc trang ổn định. Mức giảm âm nghĩa là Opt lớn hơn Base.
