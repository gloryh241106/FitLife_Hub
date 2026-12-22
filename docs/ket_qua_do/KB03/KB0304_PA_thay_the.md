# P3.18 và P3.19 · Các phương án và kiểm thử KB03, KB04

## KB03 · Tách tác dụng của chỉ mục và thời gian giữ khóa

Thí nghiệm bổ sung ngày 22/12 trên cùng CSDL sau khi thêm chỉ mục, 20 phiên, 40 yêu cầu, tồn 30, một sản phẩm, một lượt làm ấm rồi hai lượt đo. [CSV](../../evidence/P3.18_19/CSV/) ghi riêng với đợt chính.

| Cấu hình | Trễ mô phỏng | TC/s | p95 ms | Tổng chờ khóa TB ms |
|---|---:|---:|---:|---:|
| Base có chỉ mục | 0 | 383,629 | 26,112 | 627 |
| Opt có chỉ mục | 0 | 413,368 | 21,782 | 518,5 |
| Base chờ trong giao dịch | 50 ms | 13,650 | 1.644,998 | 38.219 |
| Opt chờ trước giao dịch | 50 ms | 173,438 | 82,181 | 267 |

Chỉ thêm chỉ mục vào Base đã đưa thông lượng quan sát lên 383,629 TC/s so với 139,5255 ở bộ Base cũ. Khi cùng có chỉ mục và trễ 0, chênh lệch giữa hai thủ tục nhỏ hơn nhiều. Không có deadlock nên không thể suy ra retry làm tăng tốc. Mỗi lượt đối chứng đều đạt 30/10. Việc dời xử lý độc lập ra trước giao dịch có lợi khi công việc đó thực sự tồn tại. Không dùng kết quả 50 ms trong bảng P3.16. Khi tái lập, dùng KB03_chay_tai.ps1 với -Sessions 20 -Runs 2 -Cache Warm, thay -Version Base/Opt và -DelayMs 0/50, chỉ định thư mục riêng.

## KB04 · Khóa khi đọc hay cập nhật có điều kiện

[Thử nghiệm nhỏ](../../../sql/tests/KB04_so_sanh_khoa.ps1) dùng hai kết nối, một dòng bảng tạm có CHECK tồn không âm và khóa chính. Từng lượt bắt đầu với tồn 1. Mỗi phiên có 200 ms chờ chủ động sau đọc hoặc trước UPDATE nguyên tử. Không gọi nghiệp vụ hóa đơn hay Loyalty trong phép thử này. [15 lượt gốc](../../evidence/P3.18_19/KB04_khoa.csv).

| Phương án | Lượt đúng LG35 | Số bán mỗi lượt | Tồn cuối | Thời gian trung bình cả cặp |
|---|---:|---:|---:|---:|
| Đọc rồi ghi từ giá trị cũ | 0/5 | 2 | 0 | 211,8 ms |
| SELECT với UPDLOCK, HOLDLOCK trong giao dịch rồi ghi | 5/5 | 1 | 0 | 416,2 ms |
| UPDATE có điều kiện, kiểm @@ROWCOUNT | 5/5 | 1 | 0 | 214,4 ms |

Khóa lúc đọc phù hợp khi phải dùng trạng thái đã đọc cho nhiều quyết định liên tiếp. Trong mô hình này phiên thứ hai phải chờ qua cả phần xử lý mô phỏng của phiên đầu. Phép trừ đơn giản biểu diễn được trong một UPDATE nên chọn bản nguyên tử. Thời gian trên bao gồm WAITFOR, chỉ dùng để giải thích thời gian giữ khóa.

## Đối chiếu nghiệp vụ

- [Tuần tự](../../evidence/P3.18_19/sequential.txt) dùng [cùng dữ liệu và nguồn](../../../sql/tests/KB0304_doi_chieu_tuan_tu.sql) sau mỗi lần chuẩn bị. Cả hai phiên bản của KB03 cho tồn 0, tiền 160.000 và 1 điểm. KB04 cho tồn 0, tiền 200.000 và 2 điểm. Trạng thái, phương thức, nguồn, thời điểm, doanh thu và chi tiêu khớp.
- [Chức năng KB03](../../evidence/P3.18_19/functional.txt) kiểm cả hai bản khi gửi lại cùng nguồn và hết hàng. Opt từ chối nguồn trùng giữa hai đơn, sai số tiền và hoàn tác tồn cùng hóa đơn sau lỗi tràn BIGINT ở Loyalty.
- [Deadlock chủ động](../../evidence/P3.18_19/deadlock.txt) đảo thứ tự lấy khóa trong phiên đối chứng. Opt thành công sau một lần retry. Không gộp vào tần suất tự nhiên.
- [Hai phiên KB04](../KB04/KB04_AVR.md) đối chiếu theo LG35. Base cố ý sai, Opt chỉ chấp nhận một đơn. Bằng chứng đầy đủ về doanh thu và điểm lấy từ hai phiên nghiệp vụ.
