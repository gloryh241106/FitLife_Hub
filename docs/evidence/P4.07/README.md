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

Bản Base, chụp ngày 26/12/2026 trên FitLifeHub_Demo_Thuy_P509:

![KB03 Base thanh toán thành công](KB03_Base.png)

![KB04 Base thanh toán thành công](KB04_Base.png)

## Máy thứ hai (Hoàng, 22/12/2026)

SQL Server 17.0.1165.4, Node 24.11.0, bản gộp của `main` và nhánh này. Trình cài chạy với `-DuGiaiPhap`, tức cài thêm mọi chỉ mục và phân vùng `CHECKIN`, `HOADON`. [Nhật ký](may_thu_hai.txt).

| Phần kiểm | Kết quả |
|---|---|
| Cài từ CSDL trống, nạp 1.304.717 dòng | Đạt, 30/30 khóa ngoại được tin cậy |
| Mười kịch bản Base và Opt, lập hóa đơn rồi thanh toán | Đạt |
| API và giao diện với dữ liệu minh họa | 14/14 và 20/20 |
| Đối chiếu khi cài mọi giải pháp cùng lúc | KB01, KB02, KB09 64/64; KB05 85/85; KB06 32/32; KB07 20/20; KB10 lệch 0 hội viên |

KB03 đo lại, 40 yêu cầu, tồn 30, trung bình hai lần ([CSV](may_thu_hai_KB03.csv)):

| Cấu hình | 20 phiên: TC/s, p95 (ms) | 40 phiên: TC/s, p95 (ms) |
|---|---|---|
| Base, chưa có chỉ mục | 268,9; 75,0 | 246,4; 100,5 |
| Base, có chỉ mục | 1.021,3; 8,6 | không đo |
| Opt, có chỉ mục | 821,0; 10,1 | 969,6; 15,2 |

Kết luận giống máy thứ nhất: khi không có độ trễ, phần nhanh hơn đến từ chỉ mục phủ, không phải từ khác biệt giữa hai thủ tục.

## Giới hạn

[14 kiểm thử API](api.txt) và [20 kiểm thử trình duyệt](browser.txt) dùng mock hoặc adapter kiểm thử trên bản giải nén riêng cùng máy. API SQL thật kiểm tra tích hợp cả 10 kịch bản. Trình duyệt SQL thật tập trung vào ba màn hình trên. Chưa kiểm thử toàn bộ thao tác sửa, xóa danh mục bằng SQL thật trong đợt này. Không dùng thời gian API làm benchmark SQL. Xem [hướng dẫn chạy lại](../../bao_cao/P5.12_cai_dat_va_ban_giao.md).
