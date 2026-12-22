# KB02_AVR: hai hội viên đặt cùng một PT

Người làm: Trung (giải pháp), Hoàng (chỉnh sửa thủ tục, đo lại ngày 21/12/2026).

**Môi trường:** SQL Server 2025 (17.0.1165.4) trên Windows 11, 18 CPU logic, 15.800 MB RAM, máy cá nhân của Hoàng; bản sao CSDL nhóm, dữ liệu mô phỏng 1.304.717 dòng. Base: chưa có chỉ mục và phân vùng của KB01, KB02, KB09, đã gỡ giải pháp KB05 đến KB07. Opt: đã chạy `KB01_02_partition.sql`, `KB01_03_index.sql`, `KB02_02_index.sql`.

**Cách đo:** hai lần, mỗi lần `CHECKPOINT`, `DBCC DROPCLEANBUFFERS`, `DBCC FREEPROCCACHE`. Reads cộng trên mọi bảng của thủ tục. Thời gian đo ở máy khách, gồm biên dịch và đọc đĩa vì bộ đệm trống; không dùng số này để so với mốc 50 ms. Tệp thô `.rpt`, `.sqlplan` trong `Base/`, `Opt/`, tên `<KB>_<lần>_<STT>`.

Bảng 1. Một lượt đặt lịch, bộ đệm trống (trung bình hai lần)

| STT | Ca đo | Logical reads Base → Opt | Read-ahead Base → Opt | Thời gian Base → Opt (ms) |
|---|---|---|---|---|
| 01 | PT NV007, hội viên 42004, 02/12/2026 10:00 đến 11:00 | 1.670 → 51 | 813 → 5 | 62 → 32 |

Bảng 2. Hai phiên cùng lúc, 20 vòng mỗi ca, số vòng có hai lịch chồng nhau (nguồn `../KB01/KB01_02_09_dong_thoi.txt`)

| Ca | Base, chưa có chỉ mục | Base, có chỉ mục duy nhất | Opt |
|---|---|---|---|
| Cùng 10:00 đến 11:00, không trễ | 19/20 | 0/20 | 0/20 |
| Cùng 10:00 đến 11:00, trễ 200 ms | 20/20 | 0/20 | 0/20 |
| Lệch 30 phút, không trễ | 20/20 | 18/20 | 0/20 |
| Lệch 30 phút, trễ 200 ms | 20/20 | 20/20 | 0/20 |
