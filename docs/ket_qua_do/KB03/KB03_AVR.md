# KB03 – Bảng ghi kết quả P3.05

**Đã có kết quả Base do Mai Phương Thùy chạy ngày 19/12/2026; Opt đo ngày 22/12/2026 trên cùng CSDL.** Nguồn yêu cầu: Chương 5 `TongHop_KB01-KB10.docx`, mục 2.3 `MaTran_ThamChieu_KB01-KB10.docx`. Cách chạy: [hướng dẫn P3.05](README.md). [Bảng tổng hợp tự động](KB03_TONG_HOP.md) lấy từ CSV thực tế.

Cấu hình ghi nhận: `LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB`, SQL Server 17.0.1000.7, Snapshot ON, RCSI False, Base chưa có index phủ (`CoveringIndex=0`), 72.042 hóa đơn và 129.642 chi tiết. Opt có thêm IX_CHITIET_HOADON_MaHoaDon. Xem [cấu hình](../../evidence/P3.18_19/config.txt) khi đo Opt. Mỗi cấu hình 40 yêu cầu, tồn 30, giá 200.000 giảm 20%, một cặp sản phẩm, DelayMs=0; đo 2 lần sau warmup, trung bình cộng. Một lượt thử AsIs được giữ riêng.

Bằng chứng thay cho việc chụp từng bảng terminal: [báo cáo Base](../../evidence/P3.05_KB03/Base/P305_Base_BangChung.md), [terminal gốc](../../evidence/P3.05_KB03/Base/P305_Base_terminal_20261219.txt), [CSV nguyên bản](../../evidence/P3.05_KB03/Base/CSV), [kiểm tra 360 yêu cầu](../../evidence/P3.05_KB03/Base/P305_Base_KiemTra.json) và [hash nguồn](../../evidence/P3.05_KB03/Base/manifest.json).

| Cache | Phiên | Bản | Thành công/hết hàng | TC/giây L1 | TC/giây L2 | TB TC/giây | TB p50 ms | TB p95 ms | TB lock wait ms | Deadlock/retry |
|---|---:|---|---|---:|---:|---:|---:|---:|---:|---|
| Ấm | 2 | Base | 30/10 mỗi lượt | 58,768 | 75,454 | 67,111 | 20,3225 | 30,8445 | 19 | 0/0 |
| Ấm | 2 | Opt | 30/10 mỗi lượt | 418,516 | 483,291 | 450,9035 | 1,6475 | 5,151 | 6,5 | 0/0 |
| Ấm | 10 | Base | 30/10 mỗi lượt | 124,630 | 146,882 | 135,756 | 37,701 | 68,4205 | 278,5 | 0/0 |
| Ấm | 10 | Opt | 30/10 mỗi lượt | 262,014 | 554,364 | 408,189 | 8,5515 | 13,2835 | 249 | 0/0 |
| Ấm | 20 | Base | 30/10 mỗi lượt | 148,561 | 130,490 | 139,5255 | 62,233 | 148,4735 | 909 | 0/0 |
| Ấm | 20 | Opt | 30/10 mỗi lượt | 389,377 | 513,777 | 451,577 | 17,56 | 24,255 | 533,5 | 0/0 |
| Ấm | 40 | Base | 30/10 mỗi lượt | 25,330 | 105,912 | 65,621 | 314,8045 | 449,368 | 3.798,5 | 0/0 |
| Ấm | 40 | Opt | 30/10 mỗi lượt | 366,026 | 213,091 | 289,5585 | 30,8505 | 40,7275 | 899,5 | 0/0 |

Tất cả lượt Base và Opt đều Errors=0, FinalStock=0, Revenue=4.800.000, Loyalty=30 và Check=PASS. Các giá trị trung bình trong bảng giữ tới 4 số lẻ khi cần; file tổng hợp tự động làm tròn 3 số. p50/p95 là trung bình percentile từng lượt; chờ khóa là tổng của các session rồi lấy trung bình giữa hai lượt.

[CSV của Opt](../../evidence/P3.05_KB03/Opt/CSV/) · [Log terminal và cấu hình Opt](../../evidence/P3.05_KB03/Opt/) · [CSV cho P3.16](P3.16_KB03.csv)

Ở 40 phiên, thông lượng tăng 4,41 lần và p95 giảm 90,94%. Cả hai lượt Base 25,330 và 105,912 đều được giữ lại. Mỗi cấu hình chỉ có hai lượt đo, khác ngày giữa Base và Opt. Bảng chính chỉ phản ánh cache ấm, một cặp sản phẩm, không có độ trễ mô phỏng. Không suy rộng sang cache lạnh hay hai cặp sản phẩm.

## IO/TIME và Actual Plan

| Bước | Reads Base | Reads Opt | CPU/elapsed Base (ms) | CPU/elapsed Opt (ms) |
|---|---:|---:|---:|---:|
| Q09 kiểm nguồn | 3 | 3 | 0 / 3 | 7,5 / 2,5 |
| Q10 đọc chi tiết | 1.078 | 3 | 8 / 21,5 | 0 / 1 |
| Q01–Q07 gồm INSERT | 32 | 35 | 15,5 / 28 | 0 / 20,5 |
| Q08–Q13 hoàn tất | 1.118,5 | 40,5 | 62,5 / 111,5 | 31 / 81,5 |

Trung bình hai lượt độc lập với đợt tải. [Q10 trước](../../evidence/KB0304_IO/KB03_Base_L1_Q10-1.sqlplan) quét clustered index, [Q10 sau](../../evidence/KB0304_IO/KB03_Opt_L1_Q10-1.sqlplan) seek theo MaHoaDon. Lợi ích đọc đi kèm thêm 3 lượt đọc khi lập đơn. Xem [bảng IO/TIME từng lượt](../../evidence/KB0304_IO/IO_TIME.csv), [phân tích P5.06](../../bao_cao/P5.06_giai_phap_ket_qua_KB03_04.md) và [đối chứng P3.18–19](KB0304_PA_thay_the.md).
