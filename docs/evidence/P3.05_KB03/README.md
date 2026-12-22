# Bằng chứng P3.05 – KB03

Đã lưu bằng chứng Base ngày **19/12/2026** dưới dạng văn bản theo yêu cầu của Thùy. Đã kiểm tra 9 lượt đo (1 lượt thử AsIs và 8 lượt Warm ở 2/10/20/40 phiên), đối chiếu 360 bản ghi yêu cầu với terminal/summary; tất cả PASS.

## Bằng chứng hiện có

- [Báo cáo Base có bảng từng lượt, trung bình và nhận xét](Base/P305_Base_BangChung.md).
- [Terminal gốc do Thùy gửi](Base/P305_Base_terminal_20261219.txt).
- [15 CSV nguồn sao chép nguyên bản](Base/CSV).
- [Biên bản kiểm tra kết quả](Base/P305_Base_KiemTra.json) và [manifest SHA-256](Base/manifest.json).
- [Báo cáo P3.05 đang cập nhật](../../ket_qua_do/KB03/KB03_AVR.md) và [bảng tổng hợp tự động](../../ket_qua_do/KB03/KB03_TONG_HOP.md).

Phần xử lý Base ngày 19/12 chỉ đọc kết quả có sẵn. Lượt Warm có một warmup mỗi cấu hình, không tính warmup vào 8 lượt đo. Lượt thử AsIs được ghi riêng. Ngày 22/12 đã bổ sung [12 CSV Opt](Opt/CSV/), [terminal từng cấu hình](Opt/), [trạng thái trước](Before.txt), [kết quả tạo index](Opt/Index.txt) và [trạng thái sau](Opt/After.txt). 8 lượt Opt đều PASS. [Bảng P3.16](../../ket_qua_do/KB03/P3.16_KB03.csv) chỉ lấy 16 lượt Warm, không gồm lượt thử AsIs và thí nghiệm bổ sung.

## Thu kết quả tiếp theo bằng văn bản

Driver tự lưu `_requests.csv`, `_summary.csv`, `_average.csv`. Sau khi chạy Opt, giữ các file này và gửi nội dung terminal nếu có; có thể tiếp tục tổng hợp thành Markdown, không cần chụp từng bảng terminal. Để lưu cả terminal từ Command Prompt, có thể chạy:

```bat
powershell -NoProfile -ExecutionPolicy Bypass -Command "& { & .\sql\tests\KB03_chay_tai.ps1 -Version Opt -Sessions 2 -Runs 2 -Cache Warm } *>&1 | Tee-Object -FilePath .\docs\evidence\P3.05_KB03\P305_Opt_2Phien_terminal.txt"
```

Đổi `Sessions` và tên file cho cấu hình 10/20/40 phiên; đặt tên khác nếu đo lại để giữ được các lượt trước. Chỉ chạy Opt sau khi đã tạo/kiểm tra index theo [hướng dẫn](../../ket_qua_do/KB03/README.md). Không thay CSV gốc bằng số nhập tay.

## Ảnh tùy chọn nếu cần bổ sung theo mẫu nhóm

Danh sách sau giữ để tham khảo khi cần ảnh minh họa. Bằng chứng hiện có là TXT/CSV/Markdown, không được mô tả thành ảnh chụp.

| Tên gợi ý | Cần hiển thị |
|---|---|
| P305_01_CauHinhBase.png | CSDL, version, snapshot/RCSI, index trước Base |
| P305_02_Base_KetQua.png | Các lượt Base: số phiên, thành công/hết hàng, TC/giây, p50/p95, lock wait, deadlock/retry |
| P305_03_CauHinhOpt.png | Index phủ sau tối ưu hoặc cấu hình dùng chung thực tế |
| P305_04_Opt_KetQua.png | Các lượt Opt với cùng cấu hình tải và thông số |
| P305_05_Opt_DoiChieu.png | 30 thành công, tồn 0, doanh thu/chi tiêu 4.800.000, 30 điểm, PASS và CHECK trusted |
| P305_06_BangSoSanh.png | Bảng KB03_TONG_HOP.md từ CSV thật, ghi rõ cache/DelayMs/số cặp sản phẩm |
| P305_07_IO_TIME_BaseOpt.png | Messages IO/TIME của cùng truy vấn trước/sau, kèm file .rpt/.sqlplan |
| P305_08_DeadlockRetry.png | Nếu chạy ca riêng: tên ca, THANH_CONG, số retry, PASS |

Có thể chụp nhiều ảnh cho 2/10/20/40 phiên nếu một ảnh không đủ rõ. File CSV từng lượt và từng yêu cầu là số liệu nguồn; ảnh không thay thế CSV. Giữ riêng phép đo có độ trễ mô phỏng và phép đo SQL thuần.

[Hướng dẫn chạy](../../ket_qua_do/KB03/README.md) · [Mẫu báo cáo](../../ket_qua_do/KB03/KB03_AVR.md)
