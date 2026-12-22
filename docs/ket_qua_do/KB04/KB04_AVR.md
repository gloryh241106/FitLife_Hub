# P3.04 – KB04: Mua đồng thời khi tồn kho còn 1

**Người thực hiện:** Mai Phương Thùy – MSSV 24127249.

**Loại kết quả:** Kiểm chứng tính đúng đắn trước/sau giải pháp bằng hai phiên SSMS.

**Nguồn bằng chứng:** Sáu ảnh chạy thực tế do Thùy cung cấp; tên ảnh gốc được giữ nguyên trong `docs/evidence/P3.04_KB04`.

**Căn cứ:** Chương 6, đặc biệt Bảng 6.21 và 6.24 của `TongHop_KB01-KB10.docx`; mục 2.3 của `MaTran_ThamChieu_KB01-KB10.docx`; quy tắc LG35.

## 1. Mục tiêu và tiêu chí kiểm chứng

Kịch bản KB04 kiểm tra hai giao dịch cùng mua một sản phẩm tại một chi nhánh khi tồn kho ban đầu chỉ còn 1 đơn vị. Mỗi yêu cầu mua 1 đơn vị, sử dụng hóa đơn và nguồn thanh toán riêng. Khi không có lỗi khác, phiên bản có giải pháp phải chỉ cho phép một hóa đơn thanh toán thành công; yêu cầu còn lại bị từ chối do hết hàng.

Ràng buộc cần đối chiếu trong đợt không có nhập thêm hàng:

```text
Tồn đầu = Tổng số lượng bán thành công + Tồn cuối
Chênh lệch = Tồn đầu − Tổng số lượng bán thành công − Tồn cuối
```

Kết quả hợp lệ cần có chênh lệch bằng 0, tồn không âm, doanh thu và Loyalty chỉ phát sinh từ giao dịch được chấp nhận. CHECK tồn không âm là lớp bảo vệ từng dòng; cần kiểm tra thêm lượng bán để phát hiện bán vượt tồn dù giá trị tồn cuối vẫn bằng 0.

## 2. Môi trường và thiết lập

Thông tin dưới đây lấy từ nội dung truy vấn, Object Explorer và bảng kết quả trong ảnh, không suy ra từ database khác.

| Thành phần | Giá trị trong bằng chứng |
|---|---|
| Máy chủ | `localhost` |
| SQL Server | 17.0.1000.7, thuộc SQL Server 2025 |
| Công cụ | SQL Server Management Studio |
| CSDL | `CSDLNC_FITLIFE_HUB` |
| Chi nhánh / sản phẩm | `KBTEST_CN` / `KB04_TEST_SP` |
| Số yêu cầu / số cặp sản phẩm | 2 / 1 |
| Tồn ban đầu / số lượng mỗi yêu cầu | 1 / 1 |
| Hóa đơn phiên A / B | `930040001` / `930040002` |
| Phương thức | `VNPay` |
| Nguồn thanh toán phiên A / B | `DEMO-KB04-1` / `DEMO-KB04-2` |
| Số tiền mỗi hóa đơn | 200.000 đồng |
| Thời điểm thanh toán truyền vào | `2026-12-01T10:00:00` — mốc mô phỏng, không phải ngày chụp ảnh |
| CHECK tồn kho | `CK_TONKHO_SoLuong` |

Các mã `KBTEST_*` là dữ liệu dành riêng cho ca thử trong CSDL được hiển thị. Ảnh ban đầu xác nhận tồn bằng 1 và hai mã hóa đơn của ca thử (Hình 1). Kết quả không đại diện cho toàn bộ quy mô dữ liệu hệ thống.

## 3. Phương pháp và giải pháp

Hai phiên SSMS sử dụng cùng một phiên bản Base hoặc Opt, với hai hóa đơn và hai nguồn khác nhau. Sau khi cả hai phiên kết thúc, chạy đối chiếu tồn, số đơn thành công, doanh thu, Loyalty và trạng thái CHECK. Dùng cùng điều kiện đầu cho mỗi lượt Base/Opt theo quy trình kiểm thử.

Phiên bản Base đọc tồn trước rồi ghi lại giá trị đã tính từ tồn cũ. Khi cả hai giao dịch đều đọc thấy tồn 1, mỗi giao dịch có thể ghi tồn bằng `1 − 1 = 0`. Vì vậy, hai hóa đơn cùng được chấp nhận nhưng giá trị tồn không phản ánh hai đơn vị đã bán; CHECK `SoLuongHienCo >= 0` vẫn không bị vi phạm.

Phiên bản Opt kiểm tra đủ tồn và giảm tồn trong cùng một câu lệnh. Trích phần xử lý trong `sql/solutions/KB04_01_proc.sql`:

```sql
UPDATE dbo.TONKHO
SET SoLuongHienCo = SoLuongHienCo - @SL
WHERE MaCN = @MaCN AND MaSP = @MaSP
  AND SoLuongHienCo >= @SL;
SET @Dong = @@ROWCOUNT;
IF @Dong <> 1
    THROW 51004, N'Không đủ tồn kho hoặc không có dòng tồn.', 1;
```

Thủ tục kiểm số dòng bị ảnh hưởng ngay sau UPDATE. Khi không đủ tồn, nhánh bắt lỗi rollback và trả `HET_HANG`. Việc giảm tồn, chuyển hóa đơn sang Thành công và gọi `usp_KB10_CongLoyalty` nằm trong cùng transaction. Khóa cập nhật trên hóa đơn bảo vệ việc xử lý cùng hóa đơn; chỉ mục UNIQUE nguồn và CHECK tồn được giữ nguyên. Không có trigger tự trừ tồn lần thứ hai.

Mã nguồn sử dụng READ COMMITTED và thứ tự truy cập HOADON → CHITIET_HOADON → TONKHO → HOIVIEN. Đây là mô tả triển khai trong repository; bộ ảnh hiện tại không trực tiếp đo trạng thái khóa hoặc các tùy chọn cô lập của database.

## 4. Kết quả thực nghiệm

### 4.1. Phiên bản Base

Ảnh phiên A trả `DaApDung = 1`, `TrangThai = THANH_CONG`, `SoLanThuLai = 0` (Hình 2). Bảng đối chiếu xác nhận cả hai hóa đơn `930040001` và `930040002` đều có trạng thái Thành công, mỗi hóa đơn mang nguồn thanh toán riêng (Hình 3).

Tổng lượng bán thành công là 2 trong khi tồn ban đầu bằng 1 và tồn cuối bằng 0. Chênh lệch bằng `1 − 2 − 0 = −1`, vì vậy kết quả đối chiếu là **FAIL**. Doanh thu 400.000 đồng, điểm từ nguồn và điểm đã lưu đều bằng 4, chi tiêu đã lưu 400.000 đồng. Các giá trị này khớp hai hóa đơn đã ghi nhận, nhưng hai hóa đơn đó đã vượt khả năng cung ứng của kho.

CHECK `CK_TONKHO_SoLuong` có `is_disabled = 0` và `is_not_trusted = 0`. Kết quả cho thấy việc chỉ duy trì tồn không âm chưa đủ ngăn bán vượt tồn khi hai giao dịch cạnh tranh ghi từ cùng giá trị tồn cũ.

### 4.2. Phiên bản Opt

Phiên A trả `DaApDung = 1`, `TrangThai = THANH_CONG`; phiên B trả `DaApDung = 0`, `TrangThai = HET_HANG`. Cả hai ảnh đều hiển thị `SoLanThuLai = 0` (Hình 4 và Hình 5).

Bảng đối chiếu xác nhận chỉ hóa đơn `930040001` Thành công. Hóa đơn `930040002` vẫn Chưa thanh toán, phương thức và tham chiếu nguồn đều NULL. Tổng lượng bán bằng 1, tồn cuối bằng 0, chênh lệch bằng `1 − 1 − 0 = 0`, kết quả **PASS** (Hình 6).

Doanh thu và chi tiêu đã lưu đều là 200.000 đồng; điểm từ nguồn và điểm đã lưu đều bằng 2, đúng với một hóa đơn 200.000 đồng. CHECK tồn kho vẫn bật và trusted. Trong lượt được chụp, phiên A thắng; cơ chế xử lý không yêu cầu phiên A luôn thắng ở những lượt chạy khác.

### 4.3. Bảng so sánh trước/sau

| Chỉ tiêu | Base — kết quả thực tế | Opt — kết quả thực tế |
|---|---:|---:|
| Tồn ban đầu | 1 | 1 |
| Số yêu cầu mua | 2 | 2 |
| Hóa đơn Thành công | 2 | 1 |
| Hóa đơn Chưa thanh toán sau xử lý | 0 | 1 |
| Tổng số lượng đã bán thành công | 2 | 1 |
| Tồn cuối | 0 | 0 |
| Chênh lệch đối chiếu | −1 | 0 |
| Doanh thu (đồng) | 400.000 | 200.000 |
| Điểm từ hóa đơn nguồn | 4 | 2 |
| Điểm Loyalty đã lưu | 4 | 2 |
| Chi tiêu đã lưu (đồng) | 400.000 | 200.000 |
| `is_disabled` của CHECK tồn | 0 | 0 |
| `is_not_trusted` của CHECK tồn | 0 | 0 |
| Kết quả đối chiếu | **FAIL** | **PASS** |

## 5. Kết luận và phạm vi bằng chứng

Phiên bản Base tái hiện được hiện tượng bán vượt tồn trong trường hợp hai giao dịch mua đồng thời khi tồn còn 1. Phiên bản Opt sử dụng phép giảm tồn nguyên tử có điều kiện và kiểm tra số dòng bị ảnh hưởng đã chỉ chấp nhận một giao dịch, từ chối giao dịch còn lại bằng `HET_HANG`. Tồn kho, doanh thu và Loyalty sau xử lý khớp giao dịch thành công; CHECK tồn kho tiếp tục được duy trì và trusted. Kết quả **PASS** đáp ứng LG35 trong tình huống kiểm thử KB04 được cung cấp.

Bộ sáu ảnh xác nhận một lượt Base và một lượt Opt được thể hiện bằng kết quả đối chiếu. Không có ảnh riêng phiên B của Base; Hình 3 cung cấp trạng thái Thành công của cả hai hóa đơn. Bộ ảnh không chứa phép đo IO/CPU, p50/p95, thông lượng, số lần lặp độc lập hay trạng thái cache, nên không tính trung bình hoặc kết luận cải thiện tốc độ. Các ca gửi lại cùng nguồn, lỗi Loyalty và retry deadlock không được coi là đã kiểm chứng bằng bộ ảnh này.

Sản phẩm bàn giao của P3.04 gồm các thủ tục `usp_KB04_Base`, `usp_KB04_Opt` trong repository, các script hai phiên/đối chiếu và bằng chứng trước/sau dưới đây. Kiểm chứng tính đúng đắn của P3.04 được tách khỏi phép đo tải nhiều phiên thuộc P3.05–KB03.

## 5.1. Bổ sung IO/TIME và Actual Plan ngày 22/12/2026

Hai lượt mỗi bản, từng lần chuẩn bị lại tồn 1, thanh toán thành công một yêu cầu, trễ 0, cùng cấu hình chưa có chỉ mục phủ. Đây là đợt riêng với sáu ảnh tranh chấp.

| Truy vấn | Reads Base → Opt | CPU ms Base → Opt | Elapsed ms Base → Opt |
|---|---:|---:|---:|
| Q01–Q07 | 32 → 32 | 16 → 7,5 | 20,5 → 18,5 |
| Q09 | 3 → 3 | 0 → 0 | 2,5 → 3,5 |
| Q10 | 1.078 → 1.078 | 8 → 7,5 | 14 → 13,5 |
| Q08–Q13 | 1.124 → 1.119 | 38,5 → 31 | 75 → 49 |

[Plan UPDATE Base](../../evidence/KB0304_IO/KB04_Base_L1_Q08-Q13-11.sqlplan) và [Opt](../../evidence/KB0304_IO/KB04_Opt_L1_Q08-Q13-10.sqlplan) cho thấy thay đổi biểu thức cập nhật. Mức giảm đọc nhỏ. Lý do chọn Opt là ngăn bán vượt tồn. Xem [Messages từng lượt](../../evidence/KB0304_IO/IO_TIME.csv), [đối chứng khóa](../KB03/KB0304_PA_thay_the.md) và [P5.06](../../bao_cao/P5.06_giai_phap_ket_qua_KB03_04.md).

## 6. Tệp liên quan

- Thủ tục: [KB04_01_proc.sql](../../../sql/solutions/KB04_01_proc.sql).
- Kiểm tra CHECK: [KB04_02_index.sql](../../../sql/solutions/KB04_02_index.sql).
- Chuẩn bị và hai phiên: [KB04_chuan_bi.sql](../../../sql/tests/KB04_chuan_bi.sql), [KB04_phien_A.sql](../../../sql/tests/KB04_phien_A.sql), [KB04_phien_B.sql](../../../sql/tests/KB04_phien_B.sql).
- Đối chiếu: [KB04_doi_chieu.sql](../../../sql/tests/KB04_doi_chieu.sql).
- Hướng dẫn chạy riêng P3.04: [README.md](README.md).
- Danh mục bằng chứng và hash: [README.md](../../evidence/P3.04_KB04/README.md).

## 7. Minh chứng

### Hình 1. Dữ liệu ban đầu của KB04

Hai yêu cầu, tồn đầu 1, một cặp sản phẩm; hai hóa đơn từ 930040001 đến 930040002. Bảng tồn xác nhận `KBTEST_CN / KB04_TEST_SP` còn đúng 1 đơn vị.

![Hình 1. Dữ liệu ban đầu: hai yêu cầu, tồn kho bằng 1](../../evidence/P3.04_KB04/P304_01_DuLieuBanDau.png)

### Hình 2. Phiên A của Base được chấp nhận

Phiên A trả `DaApDung = 1`, `THANH_CONG`, không có lần thử lại trong kết quả hiển thị.

![Hình 2. Base phiên A trả THANH_CONG](../../evidence/P3.04_KB04/P304_02_Base_PhienA.png)

### Hình 3. Base bán vượt tồn, đối chiếu FAIL

Hai hóa đơn đều Thành công, lượng bán 2, tồn đầu 1, tồn cuối 0, chênh lệch −1. CHECK vẫn bật và trusted.

![Hình 3. Đối chiếu Base: hai đơn thành công, chênh lệch âm một, FAIL](../../evidence/P3.04_KB04/P304_04_Base_DoiChieu.png)

### Hình 4. Phiên A của Opt thanh toán thành công

Lệnh chọn `Opt`; hóa đơn 930040001 trả `DaApDung = 1`, `THANH_CONG`, `SoLanThuLai = 0`.

![Hình 4. Opt phiên A thanh toán thành công](../../evidence/P3.04_KB04/P304_05_Opt_PhienA.png)

### Hình 5. Phiên B của Opt bị từ chối do hết hàng

Lệnh chọn `Opt`; hóa đơn 930040002 trả `DaApDung = 0`, `HET_HANG`, `SoLanThuLai = 0`.

![Hình 5. Opt phiên B trả HET_HANG](../../evidence/P3.04_KB04/P304_05_Opt_PhienB.png)

### Hình 6. Opt đối chiếu PASS và giữ CHECK trusted

Một hóa đơn Thành công, một hóa đơn Chưa thanh toán; lượng bán 1, tồn cuối 0, chênh lệch 0, doanh thu 200.000 đồng và 2 điểm. CHECK có `is_disabled = 0`, `is_not_trusted = 0`.

![Hình 6. Đối chiếu Opt: tồn và Loyalty khớp, PASS](../../evidence/P3.04_KB04/P304_07_Opt_DoiChieu.png)
