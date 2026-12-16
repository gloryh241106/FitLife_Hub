# KB06_PA_thay_the: So sánh phương án thay thế cho giải pháp KB06 (P3.18)

Người làm: Hoàng. Review chéo: Trung. Môi trường: SQL Server 2025 RTM-GDR (17.0.1165.4) trên Windows 11, 18 CPU logic, 15.800 MB RAM (máy cá nhân của Hoàng), dữ liệu 1.304.717 dòng như `KB06_AVR.md`.

Mục tiêu: giải pháp chính của KB06 là partition HOADON theo tháng (18 phân vùng theo tháng trên 6 filegroup theo quý) + hai chỉ mục chung + bảng tổng hợp `TH_DOANHTHU_NGAY` (PA B). Phần này đo chỉ index, partition `ALL TO ([PRIMARY])` và partition theo quý, có và không có bảng tổng hợp.

Cách đo: tháng 11/2026, toàn công ty (`@MucGom = 'M'`); 2 lần cold cache (`CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`), `SET STATISTICS IO, TIME ON`, trung bình hai lần. Các phương án A đo trên bản sao `FitLife_Test_P318` (khôi phục từ `CSDLNC_FITLIFE_HUB_baseline.bak`, cùng dữ liệu, cùng máy, đã xóa sau khi đo), mỗi cấu hình chỉ có đúng các đối tượng ghi trong bảng. Chi phí ghi: mỗi phép 5 lần, cache ấm, `ROLLBACK` (600 hóa đơn kèm chi tiết, rồi 600 UPDATE thanh toán). Số của Base và PA B lấy từ `KB06_AVR.md`. Tệp thô: `PhuongAnThayThe/KB06_PA<k>_<lần>_<STT>.rpt` và `.sqlplan` (PA1 = A1, PA2 = A2, PA3 = A3).

## So sánh phương án

Bảng. Trung bình hai lần (Logical reads / Elapsed ms)

| Phương án | `usp_KB06_Base` | `usp_KB06_Opt @DungBangTongHop = 0` | Làm mới 4 tháng | INSERT hóa đơn / UPDATE thanh toán (micro giây); log (KB) |
|---|---|---|---|---|
| Base: không chỉ mục, không partition | 1.851 / 78 | – | – | 83 / 19; 648 |
| A1: chỉ index (`IX_HOADON_ThoiDiemThanhToan` 367 trang, `IX_CHITIET_HOADON_MaHoaDon` 805 trang) | 899 / 143 | 1.792 / 228 | 4.698 / 202 | 121 / 25; 895 |
| A2: partition `ALL TO ([PRIMARY])` + index | 927 / 139,5 | 991 / 228,5 | 4.830 / 185 | 124 / 38; 993 |
| A3: partition theo tháng, 6 filegroup theo quý + index | 937 / 213,5 | 1.001 / 253,5 (trên `CSDLNC_FITLIFE_HUB`: 991 / 209,5) | 3.738 / 222,5 | 170 / 68; 982 (trên `CSDLNC_FITLIFE_HUB`: 114 / 52; 1.011) |
| B (chọn): A3 + `TH_DOANHTHU_NGAY` (`usp_KB06_Opt` đọc bảng) | 375 / 55 | – | một ngày 2.174 / 72,5; 4 tháng 4.831 / 215,5 | như A3 |

Dung lượng (trang): A1 `PK_HOADON` clustered 915; A2 và A3 `CX_HOADON_NgayLapHoaDon` 944 đến 960, `PK_HOADON` nonclustered 181, `IX_HOADON_ThoiDiemThanhToan` 439 đến 459; `TH_DOANHTHU_NGAY` 10 trang (1.460 dòng). Nhiễu giữa các lần đo cùng cấu hình khoảng 1,5 lần.

Nhận xét kế hoạch:

- Chỉ index (A1): `usp_KB06_Opt` đọc `PK_HOADON` clustered nên cần 1.792 trang. Có partition (A2, A3) loại được phân vùng (Actual Partition Count = 2 trên 18): còn 991 đến 1.001 trang, giảm khoảng 45%.
- Với `usp_KB06_Base` (không có cận dưới `NgayLapHoaDon`) partition không loại được gì (899 ở A1 so với 927 đến 937 ở A2, A3): lợi ích partition chỉ có khi truy vấn có điều kiện trên cột phân vùng.
- A2 và A3 cùng số đọc; Elapsed khác nhau trong độ nhiễu (lần 1 của A3 là cold đầu tiên sau khi tạo partition: 282 ms, lần 2: 145 ms). Khác biệt giữa hai phương án nằm ở quản trị, không ở hiệu năng truy vấn trên máy một ổ đĩa.
- Trên 72.000 hóa đơn (khoảng 7 MB) mọi phương án A chạy dưới 0,3 giây và không nhanh hơn Base về Elapsed (78 ms); chỉ bảng tổng hợp cho cả Elapsed lẫn reads. Partition làm UPDATE thanh toán chậm thêm (25 lên 38 đến 68 micro giây) và đổi `PK_HOADON` sang nonclustered không aligned.

## Lý do chọn phương án cuối

- **Partition theo ngày:** báo cáo doanh thu luôn lọc theo khoảng ngày trên bảng tăng theo thời gian, nên range partition giúp loại phân vùng và quản trị theo kỳ (Chap07 T45-46, ưu điểm hiệu quả, khôi phục, cân bằng tải); nhược điểm chấp nhận là phức tạp và PK không aligned (Chap07 T46, nhược điểm 2 và 3).
- **Bảng tổng hợp:** doanh thu ngày đã đóng là dữ liệu dẫn xuất lưu sẵn, tiết kiệm CPU và thời gian truy cập, phải giữ đúng hiện hành bằng làm mới mỗi ngày và tính trực tiếp phần ngày hiện tại (Chap07 T17-18, T41); đo được Elapsed giảm đến 55,5% và reads giảm đến 79,7% so với Base, trong khi A một mình không nhanh hơn Base về thời gian.
- **Filegroup theo quý thay `ALL TO ([PRIMARY])`:** cùng hiệu năng đo được nhưng có sẵn đường sao lưu, khôi phục và đưa quý cũ sang ổ chậm theo filegroup (Chap07 T46, ưu điểm 4 và 5). Nếu chỉ có một ổ đĩa và không cần lưu trữ phân tầng thì `ALL TO ([PRIMARY])` đơn giản hơn.
- **Hai chỉ mục chung** (`IX_HOADON_ThoiDiemThanhToan`, `IX_CHITIET_HOADON_MaHoaDon`) giữ vì chi phí ghi thấp (khoảng 38 ms mỗi ngày cho 600 hóa đơn) so với lợi ích đọc cho KB03, 04, 06, 08, 10 (Chap07 T32, gợi ý 3; seminar-INDEX T39).
