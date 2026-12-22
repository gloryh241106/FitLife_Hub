# Mai Phương Thùy · Bàn giao KB03, KB04 ngày 22/12/2026

**Gửi leader trước** [CSV tổng hợp P3.16](../ket_qua_do/KB03/P3.16_KB03.csv) và [chương giải pháp P5.06](../bao_cao/P5.06_giai_phap_ket_qua_KB03_04.md). Ở 2, 10, 20, 40 phiên, Opt đạt lần lượt 450,9035 / 408,189 / 451,577 / 289,5585 giao dịch thành công mỗi giây. Cả 16 lượt Warm của hai bản đều đúng 30 thành công, 10 hết hàng. Hai lượt mỗi cấu hình, khác ngày giữa Base và Opt.

| Công việc | Bằng chứng và phạm vi |
|---|---|
| P3.05 | [Từng lượt KB03](../ket_qua_do/KB03/KB03_AVR.md), [CSV và terminal](../evidence/P3.05_KB03/README.md) |
| P2.09, P3.13, P3.04 | [32 bộ IO/TIME và 186 Actual Plan](../evidence/KB0304_IO/IO_TIME.csv), [6 ảnh tranh chấp KB04](../ket_qua_do/KB04/KB04_AVR.md) |
| P3.18, P3.19 | [Đối chứng chỉ mục, khóa và tính đúng đắn](../ket_qua_do/KB03/KB0304_PA_thay_the.md), gồm retry chủ động và rollback |
| P2.03, P2.07 | [Kiểu dữ liệu, khóa, CHECK, chi phí chỉ mục và dữ liệu](../thiet_ke/P2.03_P2.07_san_pham_ton_kho_hoa_don.md) |
| P4.05, P4.07 | [Ba ảnh SQL và nhật ký gọi đủ 10 kịch bản Base/Opt](../evidence/P4.07/README.md). Đây là kiểm thử tích hợp trên máy Thùy |
| P5.03 | [Cài CSDL và sinh dữ liệu](../bao_cao/P5.03_cai_dat_sinh_du_lieu.md). Đã dựng lại từ CSV, thiếu mã sinh gốc để tái sinh từ seed |
| P5.06 | [Giải pháp, số đo, kết luận và giới hạn](../bao_cao/P5.06_giai_phap_ket_qua_KB03_04.md) |
| P5.12 | [Cách cài và bàn giao qua Git](../bao_cao/P5.12_cai_dat_va_ban_giao.md). Đã thử trên bản sao sạch cùng máy, chờ máy thứ hai |

## Những bước nhóm cần xác nhận

1. Nhờ một thành viên lấy đúng commit qua Git và chạy theo P5.12 trên máy khác, lưu log và xác nhận chéo. Nếu cần ảnh sơ đồ SSMS, mở bốn file .sqlplan chỉ rõ trong P5.12 rồi chụp. Không đo lại Base trên CSDL đã có chỉ mục.
2. Đối chiếu số liệu với báo cáo tổng. KB04 Base cố ý sai ở hai phiên nên so theo LG35. Khi tuần tự, cả hai bản phải khớp.
3. Chuyển bằng chứng lên Drive của nhóm và gửi mã qua quy trình review khi sẵn sàng. Tài liệu này ghi kết quả cục bộ, chưa xác nhận merge, cập nhật sheet hay nộp bài.
