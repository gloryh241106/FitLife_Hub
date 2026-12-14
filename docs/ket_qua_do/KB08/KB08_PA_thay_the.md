# KB08_PA_thay_the: So sánh phương án thay thế cho giải pháp KB08 (P3.18)

Người làm: Sơn. Số đo thật trên CSDL `CSDLNC_FITLIFE_HUB`. Môi trường: SQL Server 2022 (16.0.4305.5) chạy trong Docker trên Linux, 12 CPU logic, SQL Server thấy 6.249 MB RAM (máy cá nhân của Sơn).

Mục tiêu: giải pháp chính của KB08 là chạy báo cáo trong giao dịch SNAPSHOT (loại phantom read) kèm hai chỉ mục dùng chung (PA1). Phần này (1) đo `usp_KB08_Opt` với ba cấu hình chỉ mục khác để xem chỉ mục nào phù hợp nhất với truy vấn báo cáo (thứ tự cột, chỉ mục phủ, chỉ mục lọc), và (2) so sánh các mức cô lập khác đã chạy ở P3.14.

Tham số đo giống `KB08_AVR.md`: `@MaCN = 'CN01'`, tháng 11/2026, `@ChoGiay = 0` (giả định của người đo). Kết quả của mọi cấu hình giống Base (1.493 hóa đơn, 5.772.074.000 đồng; Q03 cộng lại bằng Q02).

Cách đo (mỗi lần): `CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`, `SET STATISTICS IO/TIME ON`, Actual Execution Plan qua `SET STATISTICS XML ON`; 2 lần mỗi phương án, trung bình cộng. Scan count, Logical, Physical, Read-ahead cộng trên mọi bảng và worktable của lệnh `EXEC`; CPU và Elapsed lấy từ dòng `SQL Server Execution Times` cuối của lệnh `EXEC`. Mỗi phương án chỉ có đúng bộ chỉ mục ghi trong bảng (ngoài khóa chính và các chỉ mục duy nhất của lược đồ); chỉ mục tạm được xóa sau khi đo và bộ chỉ mục chính được tạo lại.

Tệp thô: `PhuongAnThayThe/KB08_<PA>_<lần>_01.rpt` và `.sqlplan`.

## So sánh cấu hình chỉ mục

Bảng. Trung bình hai lần đo

| Phương án | CPU (ms) | Elapsed (ms) | Scan count | Logical reads | Physical reads | Read-ahead reads | Dung lượng chỉ mục (trang) |
|---|---|---|---|---|---|---|---|
| PA0. Base: READ COMMITTED, chưa có chỉ mục phụ (số đo ở `KB08_AVR.md`) | 82 | 151,5 | 6 | 8.977 | 4 | 1.762 | 0 |
| PA1. Giải pháp chính: SNAPSHOT + `IX_HOADON_ThoiDiemThanhToan` (có lọc, INCLUDE MaCN, MaHoaDon, PhuongThucThanhToan) + `IX_CHITIET_HOADON_MaHoaDon` (INCLUDE) | 61,5 | 76 | 4 | 1.820 | 6 | 965 | IX_HOADON_ThoiDiemThanhToan: 389 + CHITIET: 823 |
| PA2. SNAPSHOT + `HOADON (MaCN, ThoiDiemThanhToan) INCLUDE (PhuongThucThanhToan)` có lọc Thành công + `IX_CHITIET_HOADON_MaHoaDon` | 63 | 77,5 | 4 | 1.646 | 6 | 864 | IX_HOADON_MaCN_ThoiDiem_Loc: 388 + CHITIET: 823 |
| PA3. SNAPSHOT + `HOADON (MaCN, ThoiDiemThanhToan)` thường (không lọc, không INCLUDE) + `IX_CHITIET_HOADON_MaHoaDon` | 78 | 107 | 4 | 3.452 | 4 | 1.767 | IX_HOADON_MaCN_ThoiDiem: 269 + CHITIET: 823 |
| PA4. SNAPSHOT + `IX_HOADON_ThoiDiemThanhToan` chính + `CHITIET_HOADON (MaHoaDon)` không INCLUDE | 63,5 | 83,5 | 4 | 1.894 | 6 | 960 | IX_HOADON_ThoiDiemThanhToan: 389 + IX_CHITIET_MaHD: 377 |

Nhận xét kế hoạch thực thi (Actual Execution Plan):

- PA1: `HOADON` dùng Index Seek trên `IX_HOADON_ThoiDiemThanhToan` (khoảng 99 trang mỗi lần đọc); `CHITIET_HOADON` dùng Index Scan trên `IX_CHITIET_HOADON_MaHoaDon` (811 trang mỗi lần đọc, hai lần đọc cho Q02 và Q03); nối bằng Merge Join.
- PA2: `HOADON` dùng Index Seek trên chỉ mục có `MaCN` đứng đầu, khoảng 12 trang mỗi lần đọc thay vì 99; phần `CHITIET_HOADON` giữ nguyên 811 trang. Tổng giảm nhẹ so với PA1 vì chi phí chính nằm ở `CHITIET_HOADON`.
- PA3: chỉ mục thường không có `KetQuaThanhToan` và `PhuongThucThanhToan`, nên kế hoạch quay lại Clustered Index Scan toàn bộ `HOADON` (915 trang mỗi lần đọc); tổng đọc tăng gần gấp đôi so với PA1.
- PA4: kế hoạch không dùng chỉ mục `(MaHoaDon)` không INCLUDE mà quét khóa chính `CHITIET_HOADON` (848 trang); chỉ mục đó không được dùng nhưng vẫn tốn dung lượng.
- Ở mọi cấu hình, chi phí còn lại tập trung ở `CHITIET_HOADON` (quét hai lần), không phải ở `HOADON`.

## So sánh mức cô lập (kết quả P3.14)

Số liệu lấy từ `KB08_AVR.md` (phiên B chèn một hóa đơn trong lúc phiên A chờ giữa hai lần đọc).

| Mức cô lập | Phantom read | Phiên thanh toán (B) phải chờ |
|---|---|---|
| READ COMMITTED | Có | 16 ms |
| READ UNCOMMITTED | Có | 3 ms |
| REPEATABLE READ | Có | 4 ms |
| SERIALIZABLE | Không | 5.531 ms |
| SNAPSHOT | Không | 4 ms |

Mức READ COMMITTED bật `READ_COMMITTED_SNAPSHOT` (RCSI) chưa được đo ở đây: mô tả KB08 nêu RCSI chỉ nhất quán trong từng câu lệnh, nên không loại được chênh lệch giữa Q02 và Q03 trong cùng một báo cáo.

## Lý do chọn phương án cuối

- **Mức cô lập:** chọn SNAPSHOT vì là mức duy nhất trong các mức đã đo vừa loại được phantom read vừa không chặn phiên thanh toán. SERIALIZABLE cũng loại được phantom read nhưng phiên thanh toán bị chặn đến khi báo cáo xong (khoảng 5,5 giây trong lượt đo); SNAPSHOT đổi lại phải lưu phiên bản dòng trong `tempdb` cho cả CSDL (chi phí này chưa được đo riêng).
- **Chỉ mục:** PA2 giảm thêm khoảng 10% số đọc so với PA1 (1.646 so với 1.820 trang) nhưng phải thêm một chỉ mục riêng `(MaCN, ThoiDiemThanhToan)`. PA1 dùng `IX_HOADON_ThoiDiemThanhToan` mà nhóm đã chốt dùng chung cho KB06, KB08 và KB10, nên không tạo thêm chỉ mục riêng; phần chênh lệch nhỏ vì chi phí chính nằm ở `CHITIET_HOADON`. PA3 và PA4 kém hơn PA1 nên loại.
- Thời gian Elapsed giữa các cấu hình chênh nhau ít, mỗi cấu hình chỉ có 2 lần đo, nên lựa chọn dựa vào số đọc trang và CPU.
