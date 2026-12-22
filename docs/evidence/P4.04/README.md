# Bằng chứng P4.04: màn hình Hội viên & Loyalty, KB08, KB10 chạy với SQL Server thật

Chụp ngày 21/12/2026 từ ứng dụng `app/` chạy `DATA_MODE=sql` (góc phải trên ghi "SQL Server"), SQL Server LocalDB 17.0.1000.7, CSDL tạm `CSDLNC_FITLIFE_HUB` dựng từ `sql/ddl/01..06`, `KB10_01_proc.sql`, `KB08_01_proc.sql`, `KB10_02_index.sql`, `KB08_02_index.sql` và dữ liệu thử `sql/tests/P4.04_du_lieu_thu_ung_dung.sql` (3 hội viên, vài hóa đơn). CSDL đã xóa sau khi chụp.

**Không phải số đo hiệu năng.** Dữ liệu vài dòng, cả Base và Opt cùng thấy chỉ mục; thời gian trên màn hình là thời gian API, không thay STATISTICS IO/TIME. Số đo chính thức: `docs/ket_qua_do/KB08`, `KB10`.

| Tệp | Nội dung |
|---|---|
| `P404_hoivien_SQL_truoc_KB10.png` | Hội viên 990001, 990002: 98 điểm, 9.800.000 đồng, Silver |
| `P404_KB08_Base_SQL.png`, `P404_KB08_Opt_SQL.png` | KB08 kỳ 11/2026, CN01: 3 hóa đơn, 600.000 đồng; hai chế độ cùng kết quả |
| `P404_KB10_Base_SQL.png` | Thanh toán hóa đơn 930040001 bằng Base: `DaApDung = 1` |
| `P404_KB10_Opt_SQL.png` | Thanh toán hóa đơn 930040002 bằng Opt: `DaApDung = 1` |
| `P404_hoivien_SQL_sau_KB10.png` | Cả hai hội viên: 102 điểm, 10.250.000 đồng, Gold (Base = Opt) |
| `P404_api_sql_that_log.txt` | Log 27/27 PASS của `sql/tests/P4.04_chay_api_sql_that.mjs` |

Dữ liệu được dựng lại trước lần chụp (hóa đơn KB10 chỉ thanh toán được một lần); log và ảnh là hai lần chạy riêng trên cùng dữ liệu thử.
