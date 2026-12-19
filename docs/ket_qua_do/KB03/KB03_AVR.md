# KB03 – Bảng ghi kết quả P3.05

**Đã có kết quả Base do Mai Phương Thùy chạy ngày 19/12/2026; Opt chưa đo trong bộ được cung cấp.** Nguồn yêu cầu: Chương 5 `TongHop_KB01-KB10.docx`, mục 2.3 `MaTran_ThamChieu_KB01-KB10.docx`. Cách chạy: [hướng dẫn P3.05](README.md). [Bảng tổng hợp tự động](KB03_TONG_HOP.md) lấy từ CSV thực tế.

Cấu hình ghi nhận: `LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB`, SQL Server 17.0.1000.7, Snapshot ON, RCSI False, chưa có index phủ (`CoveringIndex=0`), 72.042 hóa đơn và 129.642 chi tiết. Chưa có thông tin CPU/RAM/optimized locking trong log. Mỗi cấu hình 40 yêu cầu, tồn 30, giá 200.000 giảm 20%, một cặp sản phẩm, DelayMs=0; đo 2 lần sau warmup, trung bình cộng. Một lượt thử AsIs được giữ riêng.

Bằng chứng thay cho việc chụp từng bảng terminal: [báo cáo Base](../../evidence/P3.05_KB03/Base/P305_Base_BangChung.md), [terminal gốc](../../evidence/P3.05_KB03/Base/P305_Base_terminal_20261219.txt), [CSV nguyên bản](../../evidence/P3.05_KB03/Base/CSV), [kiểm tra 360 yêu cầu](../../evidence/P3.05_KB03/Base/P305_Base_KiemTra.json) và [hash nguồn](../../evidence/P3.05_KB03/Base/manifest.json).

| Cache | Phiên | Bản | Thành công/hết hàng | TC/giây L1 | TC/giây L2 | TB TC/giây | TB p50 ms | TB p95 ms | TB lock wait ms | Deadlock/retry |
|---|---:|---|---|---:|---:|---:|---:|---:|---:|---|
| Ấm | 2 | Base | 30/10 mỗi lượt | 58,768 | 75,454 | 67,111 | 20,3225 | 30,8445 | 19 | 0/0 |
| Ấm | 2 | Opt | Chưa đo | | | | | | | |
| Ấm | 10 | Base | 30/10 mỗi lượt | 124,630 | 146,882 | 135,756 | 37,701 | 68,4205 | 278,5 | 0/0 |
| Ấm | 10 | Opt | Chưa đo | | | | | | | |
| Ấm | 20 | Base | 30/10 mỗi lượt | 148,561 | 130,490 | 139,5255 | 62,233 | 148,4735 | 909 | 0/0 |
| Ấm | 20 | Opt | Chưa đo | | | | | | | |
| Ấm | 40 | Base | 30/10 mỗi lượt | 25,330 | 105,912 | 65,621 | 314,8045 | 449,368 | 3.798,5 | 0/0 |
| Ấm | 40 | Opt | Chưa đo | | | | | | | |

Tất cả lượt Base đã gửi đều Errors=0, FinalStock=0, Revenue=4.800.000, Loyalty=30 và Check=PASS. Các giá trị trung bình trong bảng giữ tới 4 số lẻ khi cần; file tổng hợp tự động làm tròn 3 số. p50/p95 là trung bình percentile từng lượt; chờ khóa là tổng của các session rồi lấy trung bình giữa hai lượt.

Ở 40 phiên, hai lượt có thông lượng chênh lệch lớn (25,330 và 105,912 TC/giây); giữ nguyên cả hai lượt. Chưa đủ số lần đo để xác định nguyên nhân biến động. Chưa có Opt nên chưa kết luận giải pháp cải thiện tốc độ. Cache lạnh, đối chứng hai sản phẩm và retry chủ động chưa có kết quả trong bộ này.

| Truy vấn/đường ghi | Base logical reads | Opt logical reads | CPU/elapsed Base | CPU/elapsed Opt | Plan / Messages |
|---|---:|---:|---|---|---|
| Q09 kiểm nguồn | | | | | |
| Q10 đọc chi tiết | | | | | |
| Q01–Q07 gồm INSERT | | | | | |
| Q08–Q13 hoàn tất | | | | | |

Các ô IO/TIME/plan chưa có số đo và được để trống. Chỉ kết luận index có lợi sau khi xét cả chi phí INSERT. Bằng chứng Base đang dùng terminal/CSV/Markdown; chưa có file `.rpt`/`.sqlplan` cho phép đo này.
