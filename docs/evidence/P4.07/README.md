# P4.05 và P4.07 · Nhật ký tích hợp ngày 22/12/2026

Ứng dụng Express và React chạy cục bộ với SQL Server 17.0.1000.7 trên FitLifeHub_Demo_P407. CSDL mới được tạo bằng [trình cài](../../../sql/tests/P407_cai_demo.ps1) từ DDL 01–06 và CSV. [Log nạp dữ liệu](install.txt) · [Kịch bản Node và Edge](../../../app/tests/sql-demo.mjs) · [Nhật ký API SQL](integration.txt) · [Lượt chụp lại](ui.txt) · [Đối chiếu sau giao dịch](postcheck.txt).

| Chức năng | Kết quả kiểm tra |
|---|---|
| Danh mục | Đọc được sản phẩm, tồn, nhân viên, chi nhánh, hội viên |
| KB01, KB09 | Base và Opt ghi check-in trên bốn mã mới của bốn hội viên |
| KB02 | Base và Opt đặt hai lịch liền kề cho hai hội viên |
| KB03 | Cả hai chế độ trả THANH_CONG, gửi lại cùng nguồn trả DA_THANH_TOAN |
| KB04 | Base thanh toán đơn thứ nhất, Opt trả HET_HANG với đơn thứ hai, chạy tuần tự |
| KB05–KB08 | Hai chế độ trả các tập kết quả có lần lượt 510, 1, 104 + 0 và 1 + 3 dòng. Kiểm tra gọi thủ tục và nhận dữ liệu, chưa so sánh từng giá trị qua API |
| KB10 | Hai đơn riêng 930050011 và 930050012, mỗi đơn giảm 12,25% còn 175.500 đồng. Mỗi bản trả DaApDung = 1 |
| Lập hóa đơn | Edge tạo đơn, chuyển mã, nguồn và số tiền sang KB03 Opt. Phải xác nhận riêng trước khi thanh toán |

Sau thử API, hai đơn KB03 của vùng KBTEST_CN bán hai sản phẩm, tồn 28, 320.000 đồng và 2 điểm. KB04 bán một, tồn 0, 200.000 đồng và 2 điểm. Cả hai PASS. Hai lần chụp UI lập các đơn riêng 930050021 và 930050022 tại CN01. CSDL demo có 30 FK, không có FK bị tắt hoặc không trusted khi kiểm tra.

## Ảnh SQL Server

![Lập hóa đơn 930050022](LapHoaDon.png)

![KB03 Opt thanh toán đơn vừa lập](KB03_Opt.png)

![KB04 Opt hết hàng](KB04_Opt.png)

## Giới hạn

[14 kiểm thử API](api.txt) và [20 kiểm thử trình duyệt](browser.txt) dùng mock hoặc adapter kiểm thử trên bản giải nén riêng cùng máy. API SQL thật kiểm tra tích hợp cả 10 kịch bản. Trình duyệt SQL thật tập trung vào ba màn hình trên. Chưa có xác nhận của máy khác, chưa kiểm thử toàn bộ thao tác sửa, xóa danh mục bằng SQL thật trong đợt này. Không dùng thời gian API làm benchmark SQL. Xem [hướng dẫn chạy lại](../../bao_cao/P5.12_cai_dat_va_ban_giao.md).
