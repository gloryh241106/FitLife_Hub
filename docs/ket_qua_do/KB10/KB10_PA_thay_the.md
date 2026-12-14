# KB10_PA_thay_the: So sánh phương án thay thế cho giải pháp KB10 (P3.18)

Người làm: Sơn. Số đo thật trên CSDL `CSDLNC_FITLIFE_HUB`. Môi trường: SQL Server 2022 (16.0.4305.5) chạy trong Docker trên Linux, 12 CPU logic, SQL Server thấy 6.249 MB RAM (máy cá nhân của Sơn).

Mục tiêu: giải pháp chính của KB10 là lưu sẵn điểm và chi tiêu 12 tháng rồi cộng gia tăng khi thanh toán (PA4). Phần này đo thêm ba phương án chỉ dùng chỉ mục để so sánh: vẫn tính lại 12 tháng (như Base) nhưng có chỉ mục thường (PA1), chỉ mục phủ (PA2) và chỉ mục đảo thứ tự cột (PA3). Cùng hóa đơn, cùng thời điểm thanh toán, cùng cách dựng thử nghiệm và `ROLLBACK` như `KB10_AVR.md`; điểm và chi tiêu sau khi chạy đều khớp giá trị gốc ở mọi phương án.

Cách đo (mỗi lần): `CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`, `SET STATISTICS IO/TIME ON`, Actual Execution Plan qua `SET STATISTICS XML ON`; 2 lần mỗi phương án, trung bình cộng. Scan count, Logical, Physical, Read-ahead cộng trên mọi bảng và worktable của lệnh `EXEC`; CPU và Elapsed lấy từ dòng `SQL Server Execution Times` cuối của lệnh `EXEC`. Mỗi phương án chỉ có đúng bộ chỉ mục ghi trong bảng (ngoài khóa chính và các chỉ mục duy nhất của lược đồ); chỉ mục tạm được xóa sau khi đo và bộ chỉ mục chính được tạo lại.

Tệp thô: `PhuongAnThayThe/KB10_<PA>_<lần>_<STT>.rpt` và `.sqlplan`.

## STT 01: hội viên ít hóa đơn (MaHoiVien = 1, 1 hóa đơn thành công)

Bảng. Trung bình hai lần đo

| Phương án | CPU (ms) | Elapsed (ms) | Scan count | Logical reads | Physical reads | Read-ahead reads | Dung lượng chỉ mục (trang) |
|---|---|---|---|---|---|---|---|
| PA0. Tính lại 12 tháng (Base), chưa có chỉ mục phụ (số đo ở `KB10_AVR.md`) | 49 | 73 | 2 | 1.772,5 | 7,5 | 910 | 0 |
| PA1. Tính lại 12 tháng (Base) + chỉ mục thường `(MaHoiVien, ThoiDiemThanhToan)` và `IX_CHITIET_HOADON_MaHoaDon` | 11,5 | 25,5 | 2 | 24,5 | 7,5 | 0 | MaHoiVien_ThoiDiemThanhToan: 268 + CHITIET: 823 |
| PA2. Tính lại 12 tháng (Base) + chỉ mục phủ `(MaHoiVien, ThoiDiemThanhToan) INCLUDE (KetQuaThanhToan)` và `IX_CHITIET_HOADON_MaHoaDon` | 15 | 24 | 2 | 21,5 | 8 | 0 | MaHV_ThoiDiem_Phu: 491 + CHITIET: 823 |
| PA3. Tính lại 12 tháng (Base) + chỉ mục đảo thứ tự cột `(ThoiDiemThanhToan, MaHoiVien)` và `IX_CHITIET_HOADON_MaHoaDon` | 23 | 38 | 2 | 283,5 | 10 | 305 | ThoiDiem_MaHV: 268 + CHITIET: 823 |
| PA4. Giải pháp chính: lưu sẵn điểm và chi tiêu, cộng gia tăng (`usp_KB10_Opt`), cùng bộ chỉ mục của PA1 | 11,5 | 30 | 0 | 18,5 | 7,5 | 0 | MaHoiVien_ThoiDiemThanhToan: 268 + CHITIET: 823 |

## STT 02: hội viên nhiều hóa đơn (MaHoiVien = 60001, 51 hóa đơn thành công)

Bảng. Trung bình hai lần đo

| Phương án | CPU (ms) | Elapsed (ms) | Scan count | Logical reads | Physical reads | Read-ahead reads | Dung lượng chỉ mục (trang) |
|---|---|---|---|---|---|---|---|
| PA0. Tính lại 12 tháng (Base), chưa có chỉ mục phụ (số đo ở `KB10_AVR.md`) | 45 | 55,5 | 2 | 1.772 | 7 | 911 | 0 |
| PA1. Tính lại 12 tháng (Base) + chỉ mục thường `(MaHoiVien, ThoiDiemThanhToan)` và `IX_CHITIET_HOADON_MaHoaDon` | 24 | 68,5 | 51 | 319 | 94,5 | 0 | MaHoiVien_ThoiDiemThanhToan: 268 + CHITIET: 823 |
| PA2. Tính lại 12 tháng (Base) + chỉ mục phủ `(MaHoiVien, ThoiDiemThanhToan) INCLUDE (KetQuaThanhToan)` và `IX_CHITIET_HOADON_MaHoaDon` | 18 | 40 | 51 | 174,5 | 56 | 0 | MaHV_ThoiDiem_Phu: 491 + CHITIET: 823 |
| PA3. Tính lại 12 tháng (Base) + chỉ mục đảo thứ tự cột `(ThoiDiemThanhToan, MaHoiVien)` và `IX_CHITIET_HOADON_MaHoaDon` | 26 | 73 | 51 | 574 | 96 | 309 | ThoiDiem_MaHV: 268 + CHITIET: 823 |
| PA4. Giải pháp chính: lưu sẵn điểm và chi tiêu, cộng gia tăng (`usp_KB10_Opt`), cùng bộ chỉ mục của PA1 | 15,5 | 23 | 0 | 18 | 7,5 | 0 | MaHoiVien_ThoiDiemThanhToan: 268 + CHITIET: 823 |

Nhận xét kế hoạch thực thi (Actual Execution Plan):

- PA0: quét toàn bộ `HOADON` (915 trang) và `CHITIET_HOADON` (848 trang) bằng Clustered Index Scan, nối bằng Hash Match.
- PA1 và PA2: `HOADON` dùng Index Seek theo `MaHoiVien`, `CHITIET_HOADON` dùng Index Seek trên `IX_CHITIET_HOADON_MaHoaDon` qua Nested Loops. Với hội viên 51 hóa đơn, `CHITIET_HOADON` bị Seek 50 lần (Scan count 51 ở tổng); số lần đọc tăng theo số hóa đơn của hội viên. PA2 không phải tra ngược về bảng chính để lấy `KetQuaThanhToan` nên đọc ít hơn PA1 ở hội viên nhiều hóa đơn.
- PA3: chỉ mục có `ThoiDiemThanhToan` đứng đầu nên chỉ Seek theo khoảng thời gian 12 tháng rồi lọc `MaHoiVien` trên từng dòng; đọc nhiều trang `HOADON` của cả khoảng (có read-ahead), kém hơn PA1 và PA2 ở cả hai STT.
- PA4: chỉ còn Clustered Index Seek / Update trên khóa chính `HOADON` và `HOIVIEN`, không đọc lịch sử hóa đơn và không dùng chỉ mục phụ; số đọc gần như không đổi giữa hội viên 1 hóa đơn và 51 hóa đơn.

## Lý do chọn phương án cuối (PA4)

- Chỉ mục một mình đã giảm mạnh số đọc so với không có chỉ mục (PA0 khoảng 1.772 trang xuống vài chục đến vài trăm trang ở PA1 và PA2), nên phần lớn lợi ích là nhờ chỉ mục, không phải nhờ lưu sẵn.
- Ở các phương án chỉ dùng chỉ mục, chi phí vẫn tăng theo số hóa đơn của hội viên (PA1: khoảng 24 trang với 1 hóa đơn, khoảng 319 trang với 51 hóa đơn). PA4 giữ khoảng 18 trang ở cả hai trường hợp, vì không tính lại lịch sử. Đề bài KB10 nhắm tới việc thanh toán không phải quét 12 tháng hóa đơn, nên PA4 đáp ứng đúng mục tiêu hơn.
- Đánh đổi của PA4: phải lưu thêm và giữ đúng ba giá trị `DiemLoyalty`, `TongChiTieu12Thang`, `MocCapNhatLoyalty`; cần thủ tục làm mới hằng ngày cho khoản hết kỳ; phải cộng đúng một lần. Các điều này đã được kiểm tra đúng ở `KB10_AVR.md` (ba ca, kể cả ca hết kỳ). PA1 và PA2 đơn giản hơn về logic nhưng chỉ mục phụ làm tốn dung lượng (PA2 khoảng 491 trang so với 268 trang của PA1) và vẫn đọc nhiều hơn khi số hóa đơn tăng.
- Thời gian Elapsed của các phương án chênh nhau ít và mỗi phương án chỉ có 2 lần đo, nên lựa chọn dựa chủ yếu vào số đọc trang (Logical reads) và CPU.
