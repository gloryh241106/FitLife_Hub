# P3.05 – KB03: bằng chứng Base dạng văn bản

Người chạy: Mai Phương Thùy. Ngày thực nghiệm: **19/12/2026**. Báo cáo tổng hợp terminal do người thực hiện gửi và CSV do driver tạo trên máy. Không chạy lại SQL hoặc sửa dữ liệu để tạo bằng chứng.

## 1. Nguồn và kiểm tra đối chiếu

- [Terminal nguyên bản](P305_Base_terminal_20261219.txt): giữ nguyên byte nội dung người dùng gửi.
- [CSV gốc của driver](CSV): 5 bộ × 3 file summary/requests/average, được sao chép nguyên bản.
- [Biên bản kiểm tra kết quả](P305_Base_KiemTra.json): 9 lượt có đo, **360 bản ghi yêu cầu**, kiểm tra PASS.
- [Manifest SHA-256](manifest.json): hash/kích thước của terminal và 15 CSV.
- [Bảng tổng hợp tự động](../../../ket_qua_do/KB03/KB03_TONG_HOP.md): lượt thử AsIs được tách khỏi 8 lượt Warm.

Đã đối chiếu BatchId/lượt và các trường trong terminal với summary; kiểm đủ 40 mã yêu cầu/lượt, số phiên, mã hóa đơn, trạng thái, lỗi, phép tính elapsed/thông lượng/p50/p95 và trung bình trong average CSV. Chỉ số chờ khóa và kết quả đối chiếu tồn/doanh thu/Loyalty được ghi nhận theo log của driver, không phải phép truy vấn database độc lập lần nữa.

## 2. Cấu hình được ghi nhận

| Thành phần | Giá trị |
|---|---|
| Máy chủ / CSDL | LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB |
| SQL Server | 17.0.1000.7 |
| Snapshot / RCSI | ON / False |
| Index phủ CHITIET_HOADON | Chưa có, CoveringIndex = 0 |
| Quy mô lúc đo | 72.042 hóa đơn; 129.642 chi tiết |
| Tải mỗi lượt | 40 yêu cầu, tồn 30, một cặp sản phẩm, 200.000 giảm 20% |
| DelayMs | 0, không chèn độ trễ mô phỏng |
| Warm | Một warmup mỗi cấu hình, sau đó 2 lượt có đo; reset fixture giữa các lượt |
| Thời gian ghi nhận | 20:57:33–21:00:42, UTC+07:00 (Asia/Bangkok) |

IndexNames gồm PK_CHITIET_HOADON, hai UNIQUE mặt hàng theo hóa đơn, PK_TONKHO, PK_HOIVIEN, UQ_HOIVIEN_CCCD, PK_HOADON và UX_HOADON_NguonThanhToan. Chưa có thông tin CPU/RAM hoặc optimized locking trong bộ log.

## 3. Từng lượt đo Warm

| Phiên | Lượt | Elapsed ms | TC/giây | p50 ms | p95 ms | Tổng chờ khóa ms | Thành công / hết hàng | Lỗi | Deadlock / retry | Đối chiếu |
|---:|---:|---:|---:|---:|---:|---:|---|---:|---|---|
| 2 | 1 | 510,484 | 58,768 | 21,708 | 38,491 | 25 | 30 / 10 | 0 | 0 / 0 | PASS |
| 2 | 2 | 397,593 | 75,454 | 18,937 | 23,198 | 13 | 30 / 10 | 0 | 0 / 0 | PASS |
| 10 | 1 | 240,713 | 124,630 | 40,109 | 87,901 | 226 | 30 / 10 | 0 | 0 / 0 | PASS |
| 10 | 2 | 204,246 | 146,882 | 35,293 | 48,940 | 331 | 30 / 10 | 0 | 0 / 0 | PASS |
| 20 | 1 | 201,937 | 148,561 | 50,680 | 140,143 | 527 | 30 / 10 | 0 | 0 / 0 | PASS |
| 20 | 2 | 229,903 | 130,490 | 73,786 | 156,804 | 1.291 | 30 / 10 | 0 | 0 / 0 | PASS |
| 40 | 1 | 1.184,365 | 25,330 | 373,865 | 627,620 | 967 | 30 / 10 | 0 | 0 / 0 | PASS |
| 40 | 2 | 283,254 | 105,912 | 255,744 | 271,116 | 6.630 | 30 / 10 | 0 | 0 / 0 | PASS |

## 4. Trung bình cộng hai lượt Warm

| Phiên | TB elapsed ms | TB TC/giây | TB p50 ms | TB p95 ms | TB tổng chờ khóa ms | Kết quả mỗi lượt |
|---:|---:|---:|---:|---:|---:|---|
| 2 | 454,0385 | 67,111 | 20,3225 | 30,8445 | 19 | 30 thành công / 10 hết hàng; PASS |
| 10 | 222,4795 | 135,756 | 37,701 | 68,4205 | 278,5 | 30 thành công / 10 hết hàng; PASS |
| 20 | 215,920 | 139,5255 | 62,233 | 148,4735 | 909 | 30 thành công / 10 hết hàng; PASS |
| 40 | 733,8095 | 65,621 | 314,8045 | 449,368 | 3.798,5 | 30 thành công / 10 hết hàng; PASS |

Bảng này giữ đến 4 chữ số thập phân khi cần để biểu diễn đúng trung bình hai số đã xuất trong summary. Bảng tự động và average CSV làm tròn đến 3 chữ số. TB TC/giây là trung bình thông lượng hai lượt, không lấy 30 chia TB elapsed. TB p50/p95 là trung bình percentile từng lượt, không phải percentile gộp. Tổng chờ khóa cộng trên các session nên có thể lớn hơn elapsed cả đợt.

## 5. Tính đúng đắn và nhận xét

Cả 8 lượt đo Warm và lượt thử AsIs đều đạt 30 giao dịch thành công, 10 yêu cầu HET_HANG, tồn cuối 0, doanh thu 4.800.000 đồng, 30 điểm, Errors = 0 và Check = PASS. Trong mỗi lượt, bất biến tồn là **30 − 30 − 0 = 0**. Không quan sát deadlock hoặc retry trong các lượt này; chưa kiểm chứng nhánh retry bằng ca deadlock chủ động.

Thông lượng trung bình tăng từ 2 lên 10 phiên, gần nhau giữa 10 và 20 phiên, rồi giảm ở 40 phiên; p50/p95 tăng theo tải trong bộ kết quả này. Riêng 40 phiên dao động lớn: 25,330 và 105,912 giao dịch thành công/giây; elapsed 1.184,365 và 283,254 ms. Giữ nguyên cả hai lượt, không loại lượt chậm. Hai lượt chưa đủ xác định nguyên nhân dao động hoặc kết luận chắc về khả năng mở rộng.

## 6. Lượt thử AsIs giữ riêng

Lượt 2 phiên AsIs: elapsed 640,973 ms; 46,804 TC/giây; p50 19,630 ms; p95 43,375 ms; chờ khóa 81 ms. Chỉ có một lượt thử, không gộp vào trung bình Warm và không gọi đây là phép đo cache lạnh.

## 7. Phạm vi và phần còn lại

Chưa có kết quả Opt nên chưa kết luận lợi ích trước/sau. Chưa có IO/TIME, Actual Plan, cache lạnh, đối chứng hai sản phẩm hoặc ca retry chủ động trong bộ bằng chứng này. Chi tiêu được kiểm trong procedure đối chiếu trả PASS nhưng không có cột chi tiêu riêng trong summary; không tạo giá trị đo độc lập thay thế.

Bằng chứng văn bản được lưu theo yêu cầu người thực hiện thay việc chụp từng bảng terminal. Giữ terminal và CSV gốc đi kèm để có thể kiểm tra lại các bảng Markdown. Quy định nộp ảnh/Actual Plan của nhóm, nếu áp dụng, được thực hiện bằng đúng loại minh chứng đó.
