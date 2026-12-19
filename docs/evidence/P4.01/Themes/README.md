# Giao diện bốn theme – P4.01

Giao diện tham khảo các ảnh Thùy gửi: nền galaxy gradient pastel, lớp nội dung trắng trong suốt, nút bóng như kẹo, sao lấp lánh và viền giấy lượn. Bốn bảng màu **Hồng ngân hà**, **Vàng nâu mật ong**, **Xanh lam mây trời**, **Xanh lục vườn ngọc** dùng chung cấu trúc, chỉ thay biến màu CSS. Lam phối cyan–tím nhạt; lục phối ngọc–kem theo ảnh tham khảo.

Bản chỉnh sửa theo ảnh mới: viền ren tim, nơ, chuỗi ngọc và đường chỉ mảnh; bỏ các dòng tiếng Anh trang trí. Menu desktop liền với khung cố định, nội dung bên phải cuộn riêng. Sau nền có cánh hoa và sao rơi nhẹ, không chặn thao tác.

Khung tiêu đề có ba đám mây SVG chuyển động chậm (22–30 giây), sao trôi nhẹ, trăng lưỡi liềm và nét chòm sao/quỹ đạo. Không tải tài nguyên bên ngoài; giảm chuyển động tắt toàn bộ animation. Các hình trang trí ẩn với công nghệ hỗ trợ và không nhận chuột.

## Cách xem

Chạy `npm.cmd run dev` trong thư mục `app`, mở http://127.0.0.1:5173 rồi chọn một trong bốn màu ở góc trên bên phải. Trình duyệt nhớ lựa chọn khi tải lại trang. Trên điện thoại, nhấn viên ngọc màu để chọn; tên màu đang chọn xuất hiện cạnh viên ngọc.

## Kiểm chứng tự động

Ngày kiểm tra: 19/12/2026. Dùng Edge headless, Express cổng 3099 và **DATA_MODE=mock**. Các ảnh dưới đây chụp trực tiếp từ ứng dụng bằng Playwright, không sửa ảnh. Thời gian và kết quả minh họa trong ảnh không phải số đo SQL.

| Nội dung | Kết quả |
|---|---|
| Build production | PASS |
| Browser test hiện có | 2/2 PASS |
| Kiểm thử bổ sung theme/cuộn/hiệu ứng | 10/10 PASS |
| Kiểm thử chuyển động chọn/nhấp nháy | 3/3 PASS |
| Đổi màu ở desktop | Giữ nguyên tham số, Base/Opt, kết quả; không gọi lại API chạy kịch bản; kích thước form/hero không đổi |
| Tải lại và bàn phím | Nhớ màu đã chọn; chọn được bằng Enter |
| Mobile 390 × 844 và rộng 320px, cả bốn màu | Chạy KB04, mở menu, xem tồn kho; không tràn ngang toàn trang, chọn được cả bốn màu |
| Giảm chuyển động / chặn lưu trữ | Dừng hiệu ứng; vẫn đổi được màu khi localStorage không khả dụng |
| Cuộn ở 1440 × 700, 1920 × 900, 1024 × 680, 800 × 700 | Cả bốn màu: vị trí menu/logo/thanh công cụ không đổi, menu liền cạnh khung, nội dung cuộn được |
| Hiệu ứng rơi | Kiểm transform thay đổi theo thời gian, vòng lặp ít nhất 26 giây, lớp nền không nhận chuột |
| Mây trong khung | Kiểm transform thay đổi theo thời gian; lớp mây không nhận chuột, animation dừng khi giảm chuyển động |
| Menu mobile sau khi cuộn | Vẫn mở tại vị trí cố định và chọn kịch bản được |
| Nền chọn màu/Base–Opt | Trượt 420ms qua vị trí trung gian; đổi nhanh vẫn về đúng nút cuối |
| Resize/giảm chuyển động | Nền chọn khớp nút ở 320/390/800/1440px; tắt transition khi giảm chuyển động |
| Thanh cuộn menu | Nhấn cạnh dưới/rê chuột lặp lại không có overflow ngang hoặc thay đổi chiều cao vùng cuộn |

Nguồn kiểm tra: `app/tests/shell.spec.js`, `app/tests/themes.spec.js`, `app/tests/controls.spec.js`. Log thực thi: [P401_KiemThu.txt](../P401_KiemThu.txt). SHA-256 của ảnh và log nằm trong [manifest.json](../manifest.json).

## Desktop – hồng

![Theme hồng, desktop 1440 × 1100](Pink_Desktop.png)

## Desktop – vàng nâu

![Theme vàng nâu, desktop 1440 × 1100](Honey_Desktop.png)

## Điện thoại

![Theme hồng, mobile 390 × 844](Pink_Mobile.png)

![Theme vàng nâu, mobile 390 × 844](Honey_Mobile.png)

## Xanh lam và xanh lục

![Theme xanh lam, desktop 1440 × 1100](Blue_Desktop.png)

![Theme xanh lục, desktop 1440 × 1100](Green_Desktop.png)

![Theme xanh lam, mobile 390 × 844](Blue_Mobile.png)

![Theme xanh lục, mobile 390 × 844](Green_Mobile.png)

## Trang danh mục

![Danh mục – hồng](Pink_Catalog.png)

![Danh mục – vàng nâu](Honey_Catalog.png)

![Danh mục – xanh lam](Blue_Catalog.png)

![Danh mục – xanh lục](Green_Catalog.png)

Phạm vi kiểm chứng là giao diện trên Edge. Chưa kiểm tra Safari/Firefox hoặc thiết bị điện thoại vật lý. Không kết nối hoặc thay đổi SQL Server trong lần thiết kế này.
