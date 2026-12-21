# KB01_AVR: check-in giờ cao điểm

Người làm: Trung (giải pháp), Hoàng (chỉnh sửa thủ tục, đo lại ngày 21/12/2026).

**Môi trường:** SQL Server 2025 (17.0.1165.4) trên Windows 11, 18 CPU logic, 15.800 MB RAM, máy cá nhân của Hoàng; bản sao CSDL nhóm, dữ liệu mô phỏng 1.304.717 dòng. Base: chưa có chỉ mục và phân vùng của KB01, KB02, KB09, đã gỡ giải pháp KB05 đến KB07. Opt: đã chạy `KB01_02_partition.sql`, `KB01_03_index.sql`, `KB02_02_index.sql`.

**Cách đo:** hai lần, mỗi lần `CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`. Reads cộng trên mọi bảng của thủ tục. Thời gian đo ở máy khách, gồm biên dịch và đọc đĩa vì bộ đệm trống; không dùng số này để so với mốc 50 ms. Tệp thô `.rpt`, `.sqlplan` trong `Base/`, `Opt/`, tên `<KB>_<lần>_<STT>`.

Bảng 1. Một lượt check-in, bộ đệm trống (trung bình hai lần)

| STT | Ca đo | Logical reads Base → Opt | Read-ahead Base → Opt | Thời gian Base → Opt (ms) |
|---|---|---|---|---|
| 01 | Hội viên 1, có quyền | 10.023 → 50 | 9.676 → 0 | 130,5 → 83,5 |
| 02 | Hội viên 42006, không có quyền (bị từ chối, lỗi 50111) | 10.200 → 28 | 9.774 → 0 | 143,5 → 53 |

Bảng 2. Tải liên tục, bộ đệm ấm, mỗi lượt một hội viên khác nhau (trung bình hai lần, nguồn `KB01_02_09_dong_thoi.txt`)

| Trạng thái | P95, 1 luồng (ms) | P95, 4 luồng (ms) | Lượt/giây, 4 luồng |
|---|---|---|---|
| Base, chưa có chỉ mục | 39,7 | 125,8 | 48 |
| Opt, chỉ có chỉ mục | 0,51 | 0,90 | 6.182 |
| Opt, chỉ mục và phân vùng tuần | 0,56 | 1,74 | 4.112 |
| Opt, cùng mọi giải pháp KB05 đến KB07 | 0,72 | 1,11 | 4.799 |

**Ghi chú.** Số lượt lỗi bằng 0 ở mọi lượt đo tải. Base mỗi lượt chỉ có 178 đến 297 mẫu vì chạy chậm. Khi gọi không truyền giờ vào và hội viên không có quyền, Base quá 15 giây nên bị dừng; Opt khoảng 2 ms, riêng lượt đầu 44 ms do biên dịch.
