# FitLife_Hub

CSC12002 – Đồ án CSDLNC 2627.ADB.01 – FitLife Hub (Nhóm 2627.ADB.CLC.3)

Giai đoạn 2: thiết kế mức vật lý (index, partition, stored procedure, trigger), dữ liệu mô phỏng và ứng dụng demo.

- **CSDL:** SQL Server 2025 (17.0), đo bằng SSMS 22
- **Ứng dụng:** Node.js/Express + React (mức demo, trọng tâm là CSDL)
- **Phân công và tiến độ:** Google Sheet "Phân công GĐ2" (tab Tasks)
- **Kết quả đo** (`.sqlplan`, `.rpt`, `_AVR.md`): nộp vào Drive `CSDLNC/PHASE 2/Measurement_Result` theo file "Quy trình đo chung"
- **Quy ước đặt tên và quy tắc Git:** xem [CONVENTION.md](CONVENTION.md) trước khi bắt đầu làm

## Thành viên

| Thành viên | MSSV | Kịch bản |
|---|---|---|
| Nguyễn Huy Hoàng (nhóm trưởng) | 24127378 | KB05, KB06, KB07 |
| Nguyễn Trường Sơn | 24127233 | KB08, KB10 |
| Mai Phương Thùy | 24127249 | KB03, KB04 |
| Lê Thành Trung | 24127139 | KB01, KB02, KB09 |

## Cấu trúc thư mục

```
sql/
  ddl/         Tạo bảng, khóa, ràng buộc            01_ddl_chinhanh.sql, 02_ddl_hoivien.sql, ...
  data/        Script/công cụ sinh dữ liệu, kiểm tra khóa ngoại
  baseline/    Phiên bản chưa tối ưu                 usp_KBxx_Base
  solutions/   Index, partition, trigger, proc tối ưu usp_KBxx_Opt
  tests/       Script chạy đồng thời (KB02, KB03, KB04, KB08, KB09)
app/           Ứng dụng demo (Node/Express + React)
docs/evidence/ Ảnh minh chứng tiến độ, ảnh chụp kết quả đưa vào báo cáo
```
