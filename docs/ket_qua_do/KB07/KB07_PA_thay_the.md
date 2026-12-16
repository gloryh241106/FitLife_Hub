# KB07_PA_thay_the: So sánh phương án thay thế cho giải pháp KB07 (P3.18)

Người làm: Hoàng. Review chéo: Trung. Môi trường: SQL Server 2025 RTM-GDR (17.0.1165.4) trên Windows 11, 18 CPU logic, 15.800 MB RAM (máy cá nhân của Hoàng), dữ liệu 1.304.717 dòng như `KB07_AVR.md`.

Mục tiêu: giải pháp chính của KB07 là chỉ mục có lọc `IX_LICHHEN_ThoiGianBatDau` + bảng kết quả theo tháng `TH_HOAHONG_THANG` (PA C, kèm A). Phần này đo cách viết lại truy vấn (JOIN theo khoảng, OUTER APPLY TOP 1) và hai kiểu chỉ mục trên LICHHEN.

Cách đo: tháng 11/2026, tất cả PT (`@TuThoiDiem = '2026-11-01'`, `@DenThoiDiem = '2026-12-01'`); 2 lần cold cache (`CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`), `SET STATISTICS IO, TIME ON`, trung bình hai lần. Các phương án đo trên bản sao `FitLife_Test_P318` (khôi phục từ `CSDLNC_FITLIFE_HUB_baseline.bak`, cùng dữ liệu, cùng máy, đã xóa sau khi đo), mỗi cấu hình chỉ có đúng chỉ mục ghi trong bảng. Chi phí ghi: mỗi phép 5 lần, cache ấm, `ROLLBACK` (600 INSERT lịch hẹn, 480 UPDATE hoàn thành). Số của Base, PA A và PA C lấy từ `KB07_AVR.md`. Tệp thô: `PhuongAnThayThe/KB07_PA<k>_<lần>_<STT>.rpt` và `.sqlplan` (PA0, PA2); STT 04 và 05 của PA A và PA B ở `Opt/`.

## So sánh phương án

Bảng. Trung bình hai lần

| Phương án | Logical reads | CPU / Elapsed (ms) | Chi phí ghi (INSERT lịch hẹn / UPDATE hoàn thành, micro giây; log KB) |
|---|---|---|---|
| Base: `usp_KB07_Base`, không chỉ mục | 91.947 | 289 / 297,5 | 20 đến 32 / 9 đến 11; 218 |
| A0: JOIN theo khoảng, chưa có chỉ mục mới (`usp_KB07_Opt @DungBangTongHop = 0`) | 91.947 | 366,5 / 310,5 | như Base |
| A: A0 + `IX_LICHHEN_ThoiGianBatDau` có lọc `TrangThai = N'Đã hoàn thành'` (252 trang, 2,0 MB) | 91.198 (LICHHEN 818 xuống 69; Worktable 90.937 còn nguyên) | 257,5 / 270,5 | 24 / 21; 288 |
| A': A0 + `IX_LICHHEN_MaPT_ThoiGianBatDau_P318 (MaPT, ThoiGianBatDau)` INCLUDE `(MaCN, TrangThai)`, không lọc (532 trang) | 114.850 (tệ hơn Base 25%) | 274,5 / 327 | 42 / 21; 525 |
| B: `usp_KB07_Opt_Apply` (OUTER APPLY TOP 1) + chỉ mục A | 182.126 (gấp 2 lần Base) | 320,5 / 371,5 | như A |
| B': OUTER APPLY, không chỉ mục mới | 182.875 | 258 / 383,5 | như Base |
| C (chọn, kèm A): bảng `TH_HOAHONG_THANG` (5 trang), `usp_KB07_Opt` đọc bảng | 422 | 15,5 / 19,5 | như A; chốt tháng 275,5 ms một lần mỗi tháng |

Nhận xét kế hoạch:

- Chi phí lớn nhất là `COUNT(...) OVER (PARTITION BY MaLichHen)` dùng Table Spool (Worktable 90.937 trang), không phải quét LICHHEN (818 trang). Chỉ mục có lọc (A) chỉ giải quyết phần sau nên tổng giảm 0,8% reads, 9,1% Elapsed.
- Chỉ mục không lọc (A') làm plan chuyển sang tra theo PT (81 lượt quét), đọc nhiều hơn Base, gấp đôi dung lượng (532 so với 252 trang) và bắt mọi INSERT lịch hẹn (600 lịch mới/ngày của KB02) duy trì thêm một dòng chỉ mục; chỉ mục có lọc tránh được chi phí đó.
- OUTER APPLY (B) seek `PK_LICHSU_CONGTAC` 15.156 lần (30.312 trang) cộng Worktable để vẫn phát hiện buổi chồng lấn, nên đọc gấp 2 lần Base và chậm hơn dù viết gọn hơn.
- Chỉ bảng kết quả (C) làm biến mất cả Worktable lẫn quét LICHHEN: 91.947 xuống 422 reads.

## Lý do chọn phương án cuối

- **Bảng kết quả theo tháng (C):** hoa hồng PT tháng đã chốt là dữ liệu dẫn xuất dạng tổng hợp; lưu sẵn (mỗi tháng một đợt, 392 dòng) bỏ toàn bộ chi phí quét và tách khoảng, đổi lại phải chốt lại khi LICHHEN hoặc LICHSU_CONGTAC bị sửa sau khi tính (Chap07 T17-18), và là một dạng phi chuẩn hóa vì hiệu năng (Chap07 T41). Số đo cho thấy chỉ mục đơn thuần không đủ (giảm 9,1% Elapsed).
- **Chỉ mục có lọc (A):** giữ làm đường tính trực tiếp cho kỳ lẻ và đợt chốt vì chi phí ghi rất thấp (khoảng 5 ms mỗi ngày cho 480 lượt xác nhận) và không phải bảo trì ở lịch mới (Chap07 T32, gợi ý 3 và 8).
- **Không chọn A', B, B':** đo thấy tệ hơn Base và tốn thêm chi phí ghi hoặc dung lượng; lợi ích đọc phải lớn hơn chi phí ghi và dung lượng (seminar-INDEX T39).
