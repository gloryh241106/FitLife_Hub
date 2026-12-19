# P4.01 – Biên bản kiểm tra khung ứng dụng

Ngày thực hiện: 19/12/2026. Phạm vi: Express + React trong `app`, **DATA_MODE=mock**, không mở kết nối SQL Server, không chạy import/reset/index hoặc procedure trên database.

## Kết quả

| Kiểm tra | Kết quả thực thi |
|---|---|
| Node / npm trên máy | 26.13.1 / 11.20.0 |
| npm install, lockfile | Cài thành công, có app/package-lock.json |
| npm test | 8 ca đạt; kiểm whitelist/kiểu dữ liệu, chặn ghi thật, đồng thời cùng hóa đơn, result set và lỗi |
| npm run build | Vite tạo bản React production thành công |
| npm run test:ui | 15 ca browser Edge headless đạt, server mock cổng 3099 riêng |
| Desktop 1440 × 1000 | Form KB03 Base/Opt, xuất JSON, nhiều result set KB07, pending KB01, tra cứu tồn kho |
| Mobile 390 × 844 | Form KB04, chạy mock, menu KB05; không tràn ngang toàn trang |
| npm audit --omit=dev --audit-level=high | found 0 vulnerabilities tại thời điểm kiểm tra |

Log kiểm thử giữ trong [P401_KiemThu.txt](P401_KiemThu.txt). Test dùng fake/mock adapter kể cả khi kiểm đường chặn ghi SQL; không chứng minh kết nối SQL thật hoặc tính đúng đắn procedure nghiệp vụ. Nguồn dependency tham khảo trong [tài liệu P4.01](../../app/P4.01_khung_ung_dung.md).

Bổ sung bốn theme hồng/vàng nâu/xanh lam/xanh lục: kiểm giữ nguyên form/kết quả, ghi nhớ màu, bàn phím, mobile 390px và 320px, giảm chuyển động và trường hợp trình duyệt chặn localStorage. Xem [ảnh và kết quả kiểm tra theme](Themes/README.md).

Kiểm tra bổ sung sau chỉnh sửa: menu giữ liền khung khi cuộn vùng nội dung ở 1440 × 700, 1920 × 900, 1024 × 680 và 800 × 700 cho cả bốn màu; thanh công cụ không dịch chuyển. Menu mobile vẫn mở đúng vị trí sau khi cuộn xuống cuối trang. Cánh hoa/sao và mây trong khung tiêu đề chuyển động chậm, không nhận sự kiện chuột và tuân theo giảm chuyển động.

Đã sửa lỗi menu nhấp nháy: trước sửa, hover mục danh mục làm `scrollWidth` tăng từ 211 lên 213px trong khi `clientWidth=211`, do `translateX(2px)` kết hợp overflow tự động. Sau sửa, menu không dịch ngang, khóa overflow ngang và giữ chỗ thanh cuộn dọc. Kiểm thử nhấn/rê chuột nhiều lần ở cạnh dưới không phát sinh overflow hoặc thay đổi kích thước. Nền chọn màu/Base/Opt đã có chuyển động trượt 420ms, kiểm cả vị trí trung gian, đổi nhanh và resize.

## Ảnh giao diện chạy minh họa

Ảnh được browser test chụp trực tiếp từ UI local, không dựng lại bảng kết quả và không chỉnh sửa ảnh. Dữ liệu trong ảnh là mock có nhãn rõ; các trạng thái/thời gian API trong ảnh không phải số đo SQL.

![Khung desktop – KB03, dữ liệu minh họa](P401_Khung_KB03_MinhHoa.png)

![Khung mobile – KB04, dữ liệu minh họa](P401_Mobile_MinhHoa.png)

## Phần chưa kiểm chứng

Windows Authentication với msnodesqlv8/ODBC trên máy chạy, quyền SQL, luồng ghi thật, hiệu năng SQL và tương tác đầy đủ 10 kịch bản. Chưa xác nhận chạy trên máy khác, phân quyền đăng nhập hoặc triển khai qua mạng. Các màn hình KB01/KB02/KB09 đang chờ người phụ trách đăng ký proc; job/chốt kỳ/điều chuyển chưa tự chạy trong khung.
