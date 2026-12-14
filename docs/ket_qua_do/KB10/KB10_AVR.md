# KB10_AVR: Kết quả đo trung bình của KB10 (điểm và hạng hội viên khi thanh toán)

Người làm: Sơn. Số đo thật trên CSDL `CSDLNC_FITLIFE_HUB`, dữ liệu mô phỏng 1.304.717 dòng (mốc D = 30/11/2026), đã chạy `usp_KB10_KhoiTao '2026-11-30'`.

**Môi trường đo:** SQL Server 2022 (16.0.4305.5) chạy trong Docker trên Linux, 12 CPU logic, SQL Server thấy 6.249 MB RAM. Máy cá nhân của Sơn, không có tải khác do nhóm chủ động chạy. Số đo chỉ so sánh được giữa Base và Opt trên cùng môi trường này.

**Cách đo (mỗi lần):** `CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`, `SET STATISTICS IO ON`, `SET STATISTICS TIME ON`, bật Actual Execution Plan (qua `SET STATISTICS XML ON`); đo 2 lần, trung bình = (lần 1 + lần 2) / 2. Scan count, Logical, Physical, Read-ahead cộng trên mọi bảng và worktable của lệnh `EXEC`. CPU time và Elapsed time lấy từ dòng `SQL Server Execution Times` cuối cùng của lệnh `EXEC` (không tính thời gian biên dịch). Các chỉ số khác của `STATISTICS IO` (page server, lob) không đánh giá.

**Dựng thử nghiệm:** `usp_KB10_Base` và `usp_KB10_Opt` chỉ cộng điểm khi hóa đơn đang chưa thanh toán. Mỗi lần đo mở một giao dịch, đặt hóa đơn mới nhất của hội viên về "Chưa thanh toán" (bỏ phương thức, thời điểm, tham chiếu), đo `EXEC`, rồi `ROLLBACK`, nên dữ liệu về lại như cũ sau mỗi lần. Thời điểm thanh toán truyền vào là ngày lập hóa đơn hoặc 12:00 ngày 30/11/2026, lấy giá trị muộn hơn (để không vi phạm ràng buộc `CK_HOADON_ThoiDiem`). Phương thức `VNPay`, tham chiếu nguồn `DO-Base` hoặc `DO-Opt` là **giả định** của người đo.

**Thứ tự đo:** mọi thủ tục đã được tạo và `ALLOW_SNAPSHOT_ISOLATION` đã bật (do `KB08_01_proc.sql`) trước khi đo Base; Base được đo khi chưa có chỉ mục nào ngoài khóa chính và các chỉ mục duy nhất của lược đồ. Opt của KB10 được đo sau khi chạy `KB08_02_index.sql` rồi `KB10_02_index.sql`, nên có đủ ba chỉ mục: `IX_HOADON_MaHoiVien_ThoiDiemThanhToan`, `IX_HOADON_ThoiDiemThanhToan`, `IX_CHITIET_HOADON_MaHoaDon`.

**Về Physical reads của CHITIET_HOADON:** ở Base, `CHITIET_HOADON` báo Physical reads = 0 dù đã xóa bộ nhớ đệm. Đây là nhận định (chưa kiểm chứng riêng): thủ tục gọi hàm `fn_ThanhTienHoaDon`, hàm này quét bảng trước và nạp vào RAM, còn các lần đọc bên trong hàm không hiện trong `STATISTICS IO`. Cả Base lẫn Opt đều gọi hàm này.

Số đo ghi ở đây là số đo thật của Sơn trên môi trường trên. Ảnh chụp màn hình (`.png`) chưa có; thay bằng tệp `.rpt` (nội dung `STATISTICS IO/TIME`) và `.sqlplan` (Actual Execution Plan). Tệp `.sqlplan` gộp kế hoạch của các câu lệnh trong thủ tục thành một tệp cho mỗi lần đo.

## Trước (P2.09, Base)

### STT 01: hội viên ít hóa đơn (MaHoiVien = 1, 1 hóa đơn thành công)

```
EXEC dbo.usp_KB10_Base @MaHoaDon = 43, @PhuongThuc = N'VNPay', @ThamChieuNguon = 'DO-Base', @ThoiDiem = '2026-11-30 12:00:00';
```

Bảng 1. KB10 Base, STT 01

| Chỉ số | Lần 1 | Lần 2 | Trung bình |
|---|---|---|---|
| CPU time (ms) | 54 | 44 | 49 |
| Elapsed time (ms) | 75 | 71 | 73 |
| Scan count | 2 | 2 | 2 |
| Logical reads | 1.773 | 1.772 | 1.772,5 |
| Physical reads | 8 | 7 | 7,5 |
| Read-ahead reads | 910 | 910 | 910 |

Bảng 1b. I/O theo bảng của KB10 Base, STT 01 (trung bình hai lần)

| Bảng | Scan count | Logical reads | Physical reads | Read-ahead reads |
|---|---|---|---|---|
| CHITIET_HOADON | 1 | 848 | 0 | 0 |
| HOADON | 1 | 921,5 | 4,5 | 910 |
| HOIVIEN | 0 | 3 | 3 | 0 |
| Workfile | 0 | 0 | 0 | 0 |
| Worktable | 0 | 0 | 0 | 0 |

### STT 02: hội viên nhiều hóa đơn (MaHoiVien = 60001, 51 hóa đơn thành công)

```
EXEC dbo.usp_KB10_Base @MaHoaDon = 71476, @PhuongThuc = N'VNPay', @ThamChieuNguon = 'DO-Base', @ThoiDiem = '2026-11-30 15:45:36';
```

Bảng 2. KB10 Base, STT 02

| Chỉ số | Lần 1 | Lần 2 | Trung bình |
|---|---|---|---|
| CPU time (ms) | 43 | 47 | 45 |
| Elapsed time (ms) | 54 | 57 | 55,5 |
| Scan count | 2 | 2 | 2 |
| Logical reads | 1.772 | 1.772 | 1.772 |
| Physical reads | 7 | 7 | 7 |
| Read-ahead reads | 911 | 911 | 911 |

Bảng 2b. I/O theo bảng của KB10 Base, STT 02 (trung bình hai lần)

| Bảng | Scan count | Logical reads | Physical reads | Read-ahead reads |
|---|---|---|---|---|
| CHITIET_HOADON | 1 | 848 | 0 | 0 |
| HOADON | 1 | 921 | 4 | 911 |
| HOIVIEN | 0 | 3 | 3 | 0 |
| Workfile | 0 | 0 | 0 | 0 |
| Worktable | 0 | 0 | 0 | 0 |

Tệp (Base): `Base/KB10_01_01.rpt`, `Base/KB10_01_02.rpt`, `Base/KB10_02_01.rpt`, `Base/KB10_02_02.rpt` (STATISTICS IO, TIME; tên tệp là `KB10_<lần>_<STT>`), kèm `.sqlplan` cùng tên.

Nhận xét plan (Base), lấy từ Actual Execution Plan:

- Truy cập `HOADON` và `CHITIET_HOADON`: cả hai đều là Clustered Index Scan trên khóa chính, nối bằng Hash Match, để tính lại tổng chi tiêu 12 tháng của hội viên; toán tử thật sự của kế hoạch: Assert x2; Clustered Index Update [HOADON.PK_HOADON]; Compute Scalar x6; Top; Clustered Index Seek [HOADON.PK_HOADON]; Stream Aggregate; Hash Match; Clustered Index Scan [HOADON.PK_HOADON]; Clustered Index Scan [CHITIET_HOADON.PK_CHITIET_HOADON]; Clustered Index Update [HOIVIEN.PK_HOIVIEN].
- Chi phí gần như không phụ thuộc số hóa đơn của hội viên: hội viên 1 hóa đơn và hội viên 51 hóa đơn đều quét đủ hai bảng (Logical reads xấp xỉ nhau ở cả hai STT).
- Tăng chi phí chính là hai lần quét toàn bảng (`HOADON` 915 trang, `CHITIET_HOADON` 848 trang), do chưa có chỉ mục theo `MaHoiVien` hay `MaHoaDon`.

## Sau (P3.09, Opt)

Điều kiện: đã chạy `KB10_02_index.sql`, đối chiếu Opt = Base đạt (xem mục "Kiểm tra Opt = Base"). Cùng hóa đơn, cùng thời điểm, cùng cách xóa bộ nhớ đệm như phần Trước.

### STT 01: hội viên ít hóa đơn (MaHoiVien = 1, 1 hóa đơn thành công)

```
EXEC dbo.usp_KB10_Opt @MaHoaDon = 43, @PhuongThuc = N'VNPay', @ThamChieuNguon = 'DO-Opt', @ThoiDiem = '2026-11-30 12:00:00';
```

Bảng 3. KB10 Opt, STT 01

| Chỉ số | Lần 1 | Lần 2 | Trung bình |
|---|---|---|---|
| CPU time (ms) | 31 | 7 | 19 |
| Elapsed time (ms) | 157 | 38 | 97,5 |
| Scan count | 0 | 0 | 0 |
| Logical reads | 28 | 21 | 24,5 |
| Physical reads | 11 | 12 | 11,5 |
| Read-ahead reads | 0 | 0 | 0 |

Bảng 3b. I/O theo bảng của KB10 Opt, STT 01 (trung bình hai lần)

| Bảng | Scan count | Logical reads | Physical reads | Read-ahead reads |
|---|---|---|---|---|
| HOADON | 0 | 18,5 | 8,5 | 0 |
| HOIVIEN | 0 | 6 | 3 | 0 |

### STT 02: hội viên nhiều hóa đơn (MaHoiVien = 60001, 51 hóa đơn thành công)

```
EXEC dbo.usp_KB10_Opt @MaHoaDon = 71476, @PhuongThuc = N'VNPay', @ThamChieuNguon = 'DO-Opt', @ThoiDiem = '2026-11-30 15:45:36';
```

Bảng 4. KB10 Opt, STT 02

| Chỉ số | Lần 1 | Lần 2 | Trung bình |
|---|---|---|---|
| CPU time (ms) | 17 | 17 | 17 |
| Elapsed time (ms) | 40 | 47 | 43,5 |
| Scan count | 0 | 0 | 0 |
| Logical reads | 22 | 21 | 21,5 |
| Physical reads | 10 | 11 | 10,5 |
| Read-ahead reads | 0 | 0 | 0 |

Bảng 4b. I/O theo bảng của KB10 Opt, STT 02 (trung bình hai lần)

| Bảng | Scan count | Logical reads | Physical reads | Read-ahead reads |
|---|---|---|---|---|
| HOADON | 0 | 15,5 | 7,5 | 0 |
| HOIVIEN | 0 | 6 | 3 | 0 |

Tệp (Opt): `Opt/KB10_01_01.rpt`, `Opt/KB10_01_02.rpt`, `Opt/KB10_02_01.rpt`, `Opt/KB10_02_02.rpt`, kèm `.sqlplan` cùng tên.

Nhận xét plan (Opt), lấy từ Actual Execution Plan:

- Kế hoạch chỉ còn Clustered Index Seek / Update trên khóa chính `HOADON` và `HOIVIEN`, không còn quét `HOADON` hay `CHITIET_HOADON`: Assert x2; Clustered Index Update [HOADON.PK_HOADON]; Compute Scalar x4; Top; Clustered Index Seek [HOADON.PK_HOADON]; Clustered Index Seek [HOIVIEN.PK_HOIVIEN]; Clustered Index Update [HOIVIEN.PK_HOIVIEN].
- `usp_KB10_CongLoyalty` chỉ cộng gia tăng nên không đọc lịch sử hóa đơn. Ở các STT này mốc `MocCapNhatLoyalty` (30/11/2026) không cũ hơn ngày thanh toán, nên nhánh trừ khoản hết kỳ không chạy.
- I/O theo bảng của Opt chỉ còn `HOADON` và `HOIVIEN`. Hàm `fn_ThanhTienHoaDon` vẫn được gọi và nay dùng được `IX_CHITIET_HOADON_MaHoaDon`, nhưng các lần đọc bên trong hàm không hiện trong `STATISTICS IO`.
- Lần 1 của STT 01 có Elapsed lớn hơn các lần còn lại (xem bảng); đây là số đo thật, không loại bỏ.

## So sánh Trước và Sau

Bảng 7. Tổng hợp trung bình hai lần

| Truy vấn | Chỉ số | Trước (Base) | Sau (Opt) | Mức giảm |
|---|---|---|---|---|
| STT 01: hội viên ít hóa đơn | CPU time (ms) | 49 | 19 | 61,2% |
| STT 01: hội viên ít hóa đơn | Elapsed time (ms) | 73 | 97,5 | -33,6% |
| STT 01: hội viên ít hóa đơn | Logical reads | 1.772,5 | 24,5 | 98,6% |
| STT 01: hội viên ít hóa đơn | Physical reads | 7,5 | 11,5 | -53,3% |
| STT 01: hội viên ít hóa đơn | Read-ahead reads | 910 | 0 | 100,0% |
| STT 02: hội viên nhiều hóa đơn | CPU time (ms) | 45 | 17 | 62,2% |
| STT 02: hội viên nhiều hóa đơn | Elapsed time (ms) | 55,5 | 43,5 | 21,6% |
| STT 02: hội viên nhiều hóa đơn | Logical reads | 1.772 | 21,5 | 98,8% |
| STT 02: hội viên nhiều hóa đơn | Physical reads | 7 | 10,5 | -50,0% |
| STT 02: hội viên nhiều hóa đơn | Read-ahead reads | 911 | 0 | 100,0% |

Mức giảm âm nghĩa là chỉ số của Opt lớn hơn Base. Ở STT 01, Elapsed trung bình của Opt cao hơn Base chỉ vì lần 1 của Opt là 157 ms (lần 2 là 38 ms); Physical reads của Opt cao hơn Base vì Opt chỉ đọc vài trang lẻ từ đĩa và không dùng read-ahead, còn Base đọc khoảng 910 trang bằng read-ahead. Với 2 lần đo mỗi STT, kết luận chắc chỉ rút ra được từ số đọc trang (Logical reads, Read-ahead reads) và CPU time; thời gian Elapsed chưa kết luận được.

## Kiểm tra Opt = Base (P3.19)

Mỗi ca: mở giao dịch; trừ phần của hóa đơn khỏi `HOIVIEN` và đặt hóa đơn về "Chưa thanh toán" (để trạng thái đầu khớp với hóa đơn); chạy `usp_KB10_Base`; `ROLLBACK`; làm lại với `usp_KB10_Opt`. "Tính lại từ hóa đơn" là truy vấn độc lập cộng điểm và chi tiêu 12 tháng từ `HOADON`, `CHITIET_HOADON`.

| Ca | Hội viên, hóa đơn, thời điểm | Trước: điểm / chi tiêu | Base: điểm / chi tiêu | Opt: điểm / chi tiêu | Tính lại từ hóa đơn | Base = Opt = tính lại |
|---|---|---|---|---|---|---|
| A: hoi vien it hoa don, thanh toan ngay 30/11/2026 | HV 1, HD 43, 2026-11-30 12:00:00 | 52 / 5.200.000 | 52 / 5.200.000 | 52 / 5.200.000 | 52 / 5.200.000 | Đạt |
| B: hoi vien nhieu hoa don, thanh toan ngay 30/11/2026 | HV 60001, HD 71476, 2026-11-30 15:45:36 | 109 / 9.999.999 | 109 / 9.999.999 | 109 / 9.999.999 | 109 / 9.999.999 | Đạt |
| C: hoi vien co hoa don o bien cua so 12 thang, thanh toan ngay 01/12/2026 (moc cu hon hom nay) | HV 60017, HD 70763, 2026-12-01 12:00:00 | 60 / 8.200.000 | 60 / 7.200.000 | 60 / 7.200.000 | 60 / 7.200.000 | Đạt |

Ca C (hội viên 60017) kiểm tra nhánh khoản hết kỳ: mốc cập nhật là 30/11/2026 cũ hơn ngày thanh toán 01/12/2026, nên một khoản 1.000.000 đồng thanh toán ngày 01/12/2025 ra khỏi cửa sổ 12 tháng; chi tiêu giảm từ 8.200.000 còn 7.200.000 ở cả Base lẫn Opt.

Ngoài ra đã chạy `sql/tests/KB10_doi_chieu.sql` với `@D = '2026-11-30'` sau mọi lượt đo: `SoHoiVienLech = 0`. Mọi lượt đo và kiểm tra đều `ROLLBACK`; sau đó HOADON vẫn 72.000 dòng, 71.988 hóa đơn thành công, không còn hóa đơn thử.

## Chi phí của giải pháp

Dung lượng chỉ mục (số trang đã dùng, mỗi trang 8 KB, đo trên dữ liệu thật):

| Chỉ mục | Bảng | Số trang | MB |
|---|---|---|---|
| IX_HOADON_MaHoiVien_ThoiDiemThanhToan | HOADON | 273 | 2,13 |
| IX_HOADON_ThoiDiemThanhToan (có lọc, dùng chung KB06, KB08) | HOADON | 390 | 3,05 |
| IX_CHITIET_HOADON_MaHoaDon (dùng chung KB03, KB04, KB06, KB08) | CHITIET_HOADON | 823 | 6,43 |

Bảng gốc để đối chiếu: `PK_HOADON` 915 trang (7,15 MB), `PK_CHITIET_HOADON` 848 trang (6,63 MB). Chi phí ghi thêm của chỉ mục khi thanh toán chưa được đo riêng.

## Ghi chú

- Thời gian (CPU, Elapsed) của Base và Opt chỉ có 2 lần đo mỗi STT nên dao động giữa các lần (ví dụ ở bảng trên); số đọc trang (Logical reads, Scan count) ổn định giữa các lần.
- Số đo thật chỉ đúng với môi trường ghi ở đầu tệp.
