# KB05_PA_thay_the: So sánh phương án thay thế cho giải pháp KB05 (P3.18)

Người làm: Hoàng. Review chéo: Trung. Môi trường: SQL Server 2025 RTM-GDR (17.0.1165.4) trên Windows 11, 18 CPU logic, 15.800 MB RAM (máy cá nhân của Hoàng), dữ liệu 1.304.717 dòng như `KB05_AVR.md`.

Mục tiêu: giải pháp chính của KB05 là chỉ mục `IX_CHECKIN_MaCN_ThoiGianVao` + bảng tổng hợp `TH_LAPDAY_GIO` (PA B). Phần này đo (1) chỉ chỉ mục, (2) ba biến thể chỉ mục, (3) indexed view, để xem chỉ mục có đủ không và chi phí ghi ra sao.

Cách đo: ca toàn hệ thống một tháng (`@TuNgay = '2026-11-01'`, `@DenNgay = '2026-12-01'`, `@MaCN = NULL`) và ca một chi nhánh `CN01`; 2 lần cold cache (`CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`), `SET STATISTICS IO, TIME ON`, trung bình hai lần. Các phương án thay thế đo trên bản sao `FitLife_Test_P318` (khôi phục từ `CSDLNC_FITLIFE_HUB_baseline.bak`, cùng dữ liệu, cùng máy, đã xóa sau khi đo), mỗi cấu hình chỉ có đúng các chỉ mục ghi trong bảng, dùng `usp_KB05_Base` (vì Opt không đọc CHECKIN ở kỳ đã làm mới). Chi phí ghi: mỗi phép 5 lần, cache ấm, `ROLLBACK`. Số của PA B lấy từ `KB05_AVR.md`. Tệp thô: `PhuongAnThayThe/KB05_PA<k>_<lần>_<STT>.rpt` và `.sqlplan` (PA1 = V1, PA2 = V2, PA3 = V3, PA5 = indexed view).

## So sánh phương án

Bảng. Trung bình hai lần (ca toàn hệ thống; ghi thêm ca `CN01`)

| Phương án | Logical reads toàn HT | Elapsed toàn HT (ms) | Reads / Elapsed một CN (ms) | Chỉ mục (trang) | INSERT 25.000 dòng (ms) / log (KB) | INSERT / UPDATE từng dòng (micro giây) |
|---|---|---|---|---|---|---|
| Base: không chỉ mục | 2.326.398 | 41.919 | 152.142 / 3.795,5 | 0 | 235 / 7.122 | 21 / 23 |
| V1 (PA1): `(MaCN, ThoiGianVao)` INCLUDE `(ThoiGianRa, TrangThaiLuot)`, proc vẫn Base | 2.320.066 | 29.646,5 | 145.810 / 2.746 | 4.679 | 360 / 15.961 | 27 / 87 |
| V2 (PA2): như V1, bỏ `TrangThaiLuot` | 2.317.042 | 31.096,5 | 142.786 / 2.666,5 | 3.167 | 374 / 14.699 | 28 / 97 |
| V3 (PA3): `(ThoiGianVao, MaCN)` INCLUDE `(ThoiGianRa)` | 2.317.042 | 32.748 | 142.786 / 2.996,5 | 3.167 | 385 / 14.662 | 28 / 88 |
| B (chọn): V1 + `TH_LAPDAY_GIO` + `usp_KB05_Opt` (số ở `KB05_AVR.md`) | 969 | 181 | 1.300 / 102,5 | 4.679 + 205 | 365 / 17.199 | 27 / 87 |
| C (PA5): indexed view `vw_KB05_LuotVaoTheoGio` (không thay được tỷ lệ) | đọc lượt vào theo giờ: 25 | đọc view 3,5 so với 190 khi đếm từ CHECKIN (5.303 reads) | – | view 25 | 426 (so với 235) | 60 (so với 20) / 25 (so với 23) |

Dòng B lấy từ đợt đo chính thức trong `KB05_AVR.md`; các dòng khác đo ở đợt P3.18. Thời gian ghi trên máy này dao động khoảng 1,5 đến 2,5 lần giữa các đợt (giải thích ở `KB05_AVR.md`), nên chỉ so chiều tăng.

Nhận xét kế hoạch:

- Chỉ chỉ mục (V1) chỉ thay quét bảng 15.680 trang bằng quét chỉ mục hẹp hơn; bước tách mỗi lượt theo 25 khung giờ (`Worktable` 2,31 triệu reads) vẫn tính lại nên reads gần như không đổi (giảm 0,3%), Elapsed giảm 29%.
- Ba biến thể chỉ mục cho kết quả đọc gần giống nhau. V2 nhỏ hơn V1 khoảng 32% (3.167 so với 4.679 trang) và ghi nhẹ hơn khoảng 8% log, vì Base và Opt không đọc `TrangThaiLuot`. V3 không tốt hơn V1 về Elapsed (trong độ nhiễu); chỉ có ý nghĩa nếu kết hợp partition theo tuần.
- Indexed view đúng việc đếm lượt vào (25 trang) nhưng không tính được tỷ lệ lấp đầy (cần tách lượt theo khung, MIN/MAX, APPLY) và làm INSERT từng dòng chậm gấp 3 lần, tệ nhất trong các phương án; chỉ dùng để so sánh rồi gỡ vì có thể chặn SWITCH/MERGE phân vùng.
- Chỉ mục lọc `WHERE ThoiGianRa IS NULL` không đo: chỉ 762 trên 749.238 lượt thiếu giờ ra, cột `ThoiGianRa` đã nằm trong INCLUDE nên không đáng thêm chỉ mục phải bảo trì.

Script tạo indexed view của PA5 (chỉ để đo; gỡ bằng `sql/solutions/KB05_07_go_giai_phap.sql`):

```sql
CREATE VIEW dbo.vw_KB05_LuotVaoTheoGio
WITH SCHEMABINDING
AS
SELECT c.MaCN,
       CAST(c.ThoiGianVao AS DATE)   AS Ngay,
       DATEPART(HOUR, c.ThoiGianVao) AS Gio,
       COUNT_BIG(*)                  AS SoLuotVao
FROM dbo.CHECKIN c
GROUP BY c.MaCN, CAST(c.ThoiGianVao AS DATE), DATEPART(HOUR, c.ThoiGianVao);
GO
CREATE UNIQUE CLUSTERED INDEX UX_vw_KB05_LuotVaoTheoGio ON dbo.vw_KB05_LuotVaoTheoGio (MaCN, Ngay, Gio);
```

## Lý do chọn phương án cuối

- **Bảng tổng hợp thay vì chỉ chỉ mục:** B giảm Elapsed 99,6% và reads 99,96%, A (V1) chỉ 29% và 0,3%. Tỷ lệ lấp đầy là dữ liệu dẫn xuất tính lặp lại trên bảng 750.000 dòng; lưu sẵn tổng giây theo (chi nhánh, ngày, giờ) tiết kiệm CPU và thời gian truy cập, đổi lại phải giữ giá trị đúng hiện hành bằng `usp_KB05_CapNhatTongHop` mỗi ngày, ngày chưa làm mới được tính trực tiếp (Chap07 T17-18); đây là một dạng phi chuẩn hóa vì hiệu năng (Chap07 T41).
- **Chỉ mục trên CHECKIN:** giữ đúng một chỉ mục vì CHECKIN là bảng hay ghi (25.000 INSERT và 25.000 UPDATE giờ ra mỗi ngày): đọc nhanh, ghi chậm (seminar-INDEX T39; Chap07 T32, gợi ý 8). Tải ghi thêm khoảng 2 giây mỗi ngày (INSERT 0,2 giây, UPDATE 1,8 giây, tính ở `KB05_AVR.md`), chấp nhận được.
- **V1 hay V2:** V2 gọn hơn, nên đề xuất đổi khi Trung chốt chỉ mục chung của CHECKIN (KB01, KB09); script hiện vẫn tạo V1 (Chap07 T28-32).
