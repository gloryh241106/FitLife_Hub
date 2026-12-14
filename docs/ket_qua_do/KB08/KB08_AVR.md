# KB08_AVR: Kết quả đo trung bình của KB08 (báo cáo doanh thu khi có thanh toán đồng thời)

Người làm: Sơn. Số đo thật trên CSDL `CSDLNC_FITLIFE_HUB`, dữ liệu mô phỏng 1.304.717 dòng.

**Môi trường đo:** SQL Server 2022 (16.0.4305.5) chạy trong Docker trên Linux, 12 CPU logic, SQL Server thấy 6.249 MB RAM. Máy cá nhân của Sơn.

**Cách đo (mỗi lần):** `CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`, `SET STATISTICS IO ON`, `SET STATISTICS TIME ON`, Actual Execution Plan (qua `SET STATISTICS XML ON`); 2 lần, trung bình = (lần 1 + lần 2) / 2. Scan count, Logical, Physical, Read-ahead cộng trên mọi bảng và worktable của lệnh `EXEC`. CPU time và Elapsed time lấy từ dòng `SQL Server Execution Times` cuối cùng của lệnh `EXEC` (không tính biên dịch). Số đo thật, tệp `.rpt` và `.sqlplan` trong `Base/`, `Opt/`; chưa có ảnh `.png`.

**Tham số đo (giả định của người đo):** `@MaCN = 'CN01'`, kỳ từ 01/11/2026 đến trước 01/12/2026, `@ChoGiay = 0` (không chờ giữa hai lần đọc, để đo chi phí thuần). Chi nhánh `CN01` trong kỳ này có 1.493 hóa đơn thành công.

**Thứ tự đo:** `KB08_01_proc.sql` (tạo thủ tục, bật `ALLOW_SNAPSHOT_ISOLATION`) chạy trước mọi lần đo, cho cả Base lẫn Opt. Base đo khi chưa có chỉ mục phụ. Opt đo sau `KB08_02_index.sql` (hai chỉ mục dùng chung `IX_HOADON_ThoiDiemThanhToan` có lọc và `IX_CHITIET_HOADON_MaHoaDon`), trước khi tạo chỉ mục `IX_HOADON_MaHoiVien_ThoiDiemThanhToan` của KB10.

## Trước (P2.09, Base)

```
EXEC dbo.usp_KB08_Base @MaCN = 'CN01', @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @ChoGiay = 0;
```

Bảng 1. KB08 Base, STT 01: báo cáo CN01, tháng 11/2026

| Chỉ số | Lần 1 | Lần 2 | Trung bình |
|---|---|---|---|
| CPU time (ms) | 84 | 80 | 82 |
| Elapsed time (ms) | 209 | 94 | 151,5 |
| Scan count | 6 | 6 | 6 |
| Logical reads | 8.977 | 8.977 | 8.977 |
| Physical reads | 4 | 4 | 4 |
| Read-ahead reads | 1.762 | 1.762 | 1.762 |

Bảng 1b. I/O theo bảng của KB08 Base (trung bình hai lần; mỗi bảng có hai dòng vì Q02 và Q03 đọc riêng)

| Bảng | Scan count | Logical reads | Physical reads | Read-ahead reads |
|---|---|---|---|---|
| CHITIET_HOADON | 2 | 1.696 | 3 | 851 |
| HOADON | 2 | 1.830 | 1 | 911 |
| Workfile | 0 | 0 | 0 | 0 |
| Worktable | 2 | 5.451 | 0 | 0 |

Tệp (Base): `Base/KB08_01_01.rpt`, `Base/KB08_02_01.rpt` (tên `KB08_<lần>_<STT>`), kèm `.sqlplan` cùng tên.

Nhận xét plan (Base):

- Q02 và Q03 đều quét toàn bộ `HOADON` và `CHITIET_HOADON` (Clustered Index Scan trên khóa chính, Hash Match); toán tử trong kế hoạch: Compute Scalar x7; Nested Loops; Stream Aggregate x3; Table Spool x2; Hash Match x4; Clustered Index Scan [HOADON.PK_HOADON] x2; Clustered Index Scan [CHITIET_HOADON.PK_CHITIET_HOADON] x2; Sort.
- Có Table Spool và Worktable (khoảng 5.451 lần đọc logic), phần chi phí lớn của Base ngoài hai lần quét bảng.
- Kết quả: Q02 trả 1.493 hóa đơn, doanh thu 5.772.074.000; Q03 theo phương thức: Tiền mặt 499, Thẻ 470, VNPay 524 hóa đơn (cộng 1.493).

## Sau (P3.10, Opt)

```
EXEC dbo.usp_KB08_Opt @MaCN = 'CN01', @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @ChoGiay = 0;
```

Bảng 2. KB08 Opt, STT 01: báo cáo CN01, tháng 11/2026

| Chỉ số | Lần 1 | Lần 2 | Trung bình |
|---|---|---|---|
| CPU time (ms) | 68 | 81 | 74,5 |
| Elapsed time (ms) | 152 | 125 | 138,5 |
| Scan count | 4 | 4 | 4 |
| Logical reads | 1.820 | 1.820 | 1.820 |
| Physical reads | 6 | 6 | 6 |
| Read-ahead reads | 965 | 965 | 965 |

Bảng 2b. I/O theo bảng của KB08 Opt (trung bình hai lần)

| Bảng | Scan count | Logical reads | Physical reads | Read-ahead reads |
|---|---|---|---|---|
| CHITIET_HOADON | 2 | 1.622 | 3 | 856 |
| HOADON | 2 | 198 | 3 | 109 |
| Workfile | 0 | 0 | 0 | 0 |
| Worktable | 0 | 0 | 0 | 0 |

Tệp (Opt): `Opt/KB08_01_01.rpt`, `Opt/KB08_02_01.rpt`, kèm `.sqlplan` cùng tên.

Nhận xét plan (Opt):

- `HOADON` được truy cập bằng Index Seek trên `IX_HOADON_ThoiDiemThanhToan` (chỉ mục có lọc `KetQuaThanhToan = Thành công`); toán tử trong kế hoạch: Compute Scalar x7; Stream Aggregate x3; Merge Join x2; Sort x2; Index Seek [HOADON.IX_HOADON_ThoiDiemThanhToan] x2; Index Scan [CHITIET_HOADON.IX_CHITIET_HOADON_MaHoaDon] x2; Hash Match.
- `CHITIET_HOADON` vẫn được đọc bằng Index Scan trên `IX_CHITIET_HOADON_MaHoaDon` (811 trang), chưa đổi thành Seek vì kỳ báo cáo gồm hơn 1.400 hóa đơn; kế hoạch dùng Merge Join thay Hash Match và không còn Table Spool.
- Kết quả của Opt giống hệt Base (cùng 1.493 hóa đơn, 5.772.074.000 và cùng ba dòng theo phương thức).

## So sánh Trước và Sau

Bảng 3. Tổng hợp trung bình hai lần

| Truy vấn | Chỉ số | Trước (Base) | Sau (Opt) | Mức giảm |
|---|---|---|---|---|
| STT 01: báo cáo CN01, tháng 11/2026 | CPU time (ms) | 82 | 74,5 | 9,1% |
| STT 01: báo cáo CN01, tháng 11/2026 | Elapsed time (ms) | 151,5 | 138,5 | 8,6% |
| STT 01: báo cáo CN01, tháng 11/2026 | Scan count | 6 | 4 | 33,3% |
| STT 01: báo cáo CN01, tháng 11/2026 | Logical reads | 8.977 | 1.820 | 79,7% |
| STT 01: báo cáo CN01, tháng 11/2026 | Physical reads | 4 | 6 | -50,0% |
| STT 01: báo cáo CN01, tháng 11/2026 | Read-ahead reads | 1.762 | 965 | 45,2% |

Số đọc trang (Logical reads) giảm rõ. CPU time và Elapsed time giảm ít và dao động giữa hai lần đo (Elapsed của Base: lần 1 và lần 2 khác nhau nhiều), nên với 2 lần đo chưa kết luận chắc về mức giảm thời gian.

## Kiểm thử phantom read ở từng mức cô lập (P3.14)

Cách làm: hai kết nối song song. Phiên A mở giao dịch ở mức cô lập đang xét, đọc báo cáo, chờ 8 giây, đọc lại. Sau 2 giây, phiên B chèn một hóa đơn thanh toán thành công (CN01, ngày hiện tại, một dòng sản phẩm SP01 giá 500.000, tiền mặt) rồi COMMIT. Hóa đơn thử được xóa sau mỗi lượt; HOADON trở về 72.000 dòng.

Bảng 4. Số hóa đơn thành công của CN01 (từ 01/11/2026 đến hết hôm nay), phiên A đọc hai lần trong một giao dịch

| Mức cô lập của phiên A | Lần 1 | Lần 2 | Có phantom read | Phiên B phải chờ (ms) |
|---|---|---|---|---|
| READ COMMITTED | 1493 | 1494 | Có | 16 |
| READ UNCOMMITTED | 1493 | 1494 | Có | 3 |
| REPEATABLE READ | 1493 | 1494 | Có | 4 |
| SERIALIZABLE | 1493 | 1493 | Không | 5.531 |
| SNAPSHOT | 1493 | 1493 | Không | 4 |

Bảng 5. Thủ tục báo cáo: tổng Q02 so với tổng cộng của Q03 (theo phương thức) trong cùng một lần chạy

| Thủ tục (mức cô lập) | Q02: số HĐ | Q02: doanh thu | Q03 cộng lại: số HĐ | Q03 cộng lại: doanh thu | Lệch số HĐ | Lệch doanh thu | Phiên B phải chờ (ms) |
|---|---|---|---|---|---|---|---|
| usp_KB08_Base (READ COMMITTED) | 1493 | 5.772.074.000 | 1494 | 5.772.574.000 | 1 | 500.000 | 3 |
| usp_KB08_Opt (SNAPSHOT) | 1493 | 5.772.074.000 | 1493 | 5.772.074.000 | 0 | 0 | 4 |

Nhận xét:

- READ COMMITTED, READ UNCOMMITTED và REPEATABLE READ đều có phantom read: lần đọc thứ hai thấy thêm đúng 1 hóa đơn do phiên B chèn. Phiên B không bị chặn.
- SERIALIZABLE không có phantom read nhưng phiên B bị chặn đến khi phiên A kết thúc (khoảng 5,5 giây trong lượt này, phụ thuộc thời gian chờ 8 giây của phiên A).
- SNAPSHOT không có phantom read và phiên B không phải chờ.
- Ở thủ tục báo cáo, `usp_KB08_Base` (READ COMMITTED) cho Q03 lệch Q02 đúng 1 hóa đơn và 500.000 đồng, khớp Bảng 4 của mô tả KB08 (diễn tiến dự kiến); `usp_KB08_Opt` (SNAPSHOT) cho hai phần bằng nhau.
- Giữa hai lần đọc, phiên B ở SNAPSHOT vẫn ghi bình thường; chi phí của SNAPSHOT (lưu phiên bản dòng trong `tempdb`) chưa được đo riêng ở đây.

## Chi phí của giải pháp

Dung lượng chỉ mục (số trang đã dùng, mỗi trang 8 KB):

| Chỉ mục | Bảng | Số trang | MB |
|---|---|---|---|
| IX_HOADON_ThoiDiemThanhToan (có lọc, dùng chung KB06, KB10) | HOADON | 390 | 3,05 |
| IX_CHITIET_HOADON_MaHoaDon (dùng chung KB03, KB04, KB06, KB10) | CHITIET_HOADON | 823 | 6,43 |

Bảng gốc: `PK_HOADON` 915 trang (7,15 MB), `PK_CHITIET_HOADON` 848 trang (6,63 MB). `ALLOW_SNAPSHOT_ISOLATION` đã bật cho cả CSDL, nên mọi lệnh sửa trên CSDL phải lưu phiên bản dòng.
