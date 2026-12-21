# Kết quả kiểm thử toàn vẹn và đồng thời, KB08, KB10, HOIVIEN, QUYTAC_HANG

Chạy ngày 19/12/2026 bằng hai script: `sql/tests/KB10_HOIVIEN_kiem_thu_toan_ven.sql` (một phiên, 40 ca) và `sql/tests/chay_kiem_thu_dong_thoi.ps1` (hai kết nối, 15 ca).

**Môi trường:** SQL Server LocalDB 2025 Express (17.0.1000.7) trên Windows, một CSDL tạm tên `CSDLNC_FITLIFE_HUB` dựng từ `sql/ddl/01..06` và `KB08_01_proc.sql`, `KB10_01_proc.sql`, đã xóa sau khi chạy. CSDL **không có dữ liệu mô phỏng** (chỉ dữ liệu thử vài dòng, ba hạng ban đầu của DDL), **chưa tạo chỉ mục tối ưu**. Kết quả chỉ có giá trị về tính đúng đắn và hành vi khóa. Đây **không phải số đo hiệu năng**, không dùng thay các số trong `KB08_AVR.md`, `KB10_AVR.md`, và không phải bằng chứng cho số đo trên SQL Server 2025 với dữ liệu đầy đủ.

## Kết quả

| Nhóm | Số ca | PASS | FAIL |
|---|---|---|---|
| HOIVIEN: CHECK, UNIQUE, PK, FK, NOT NULL, mặc định | 11 | 11 | 0 |
| QUYTAC_HANG: CHECK, PK, UNIQUE, hiện trạng xóa | 6 | 6 | 0 |
| fn_XepHang tại ngưỡng | 5 | 5 | 0 |
| KB10 một phiên (làm tròn, 0 đồng, gửi lại, nguồn trùng, Opt = Base, hạng, mốc, bỏ lỡ nhiều ngày, làm mới, khởi tạo lại) | 18 | 18 | 0 |
| KB08 mức cô lập (RU, RC, RR, SERIALIZABLE, SNAPSHOT) | 7 | 7 | 0 |
| KB08 thủ tục Base và Opt | 2 | 2 | 0 |
| KB10 đồng thời | 6 | 6 | 0 |
| **Cộng** | **55** | **55** | **0** |

## Điểm đáng chú ý

- Phantom read: READ UNCOMMITTED, READ COMMITTED, REPEATABLE READ cho lần đọc 3 rồi 4 hóa đơn; SERIALIZABLE và SNAPSHOT không. SERIALIZABLE chặn phiên ghi 2.515 ms (A chờ 4 giây); SNAPSHOT chờ 0 ms. Cùng kết luận với Bảng 4 của `KB08_AVR.md` trên dữ liệu thật. Thủ tục: Base lệch 1 hóa đơn, 500.000 đồng; Opt lệch 0.
- Hai thanh toán của cùng hội viên: phiên B chờ phiên A (khóa `UPDLOCK` trên dòng `HOIVIEN`), cả hai được cộng (8 điểm, 800.000 đồng), không mất cập nhật.
- Cùng một hóa đơn gửi hai lần đồng thời: phiên thứ hai trả `DaApDung = 0`, điểm chỉ cộng một lần; nguồn thanh toán ghi nhận là của phiên đến trước.
- Hóa đơn 0 đồng (đơn giá 0) và hóa đơn không có dòng bán đều thanh toán được, điểm và chi tiêu không đổi; 99.999 đồng cho 0 điểm, 100.000 đồng cho 1 điểm.
- Làm mới 12 tháng: khoản ngày 01/12/2025 hết kỳ khi xét ngày 01/12/2026; chạy lại cùng ngày không trừ trùng; `usp_KB10_KhoiTao` tính lại từ hóa đơn cho cùng kết quả.
- **Hiện trạng cần nhóm biết:** xóa hạng Gold khỏi `QUYTAC_HANG` **không bị chặn** (không có cơ chế bảo vệ ở mức CSDL). Ca này ghi lại hành vi, không phải yêu cầu đã đáp ứng.

## Chưa kiểm
Hai phiên SSMS đồng thời trên dữ liệu đầy đủ 1,3 triệu dòng; chi phí version store; chi phí ghi của chỉ mục; hành vi trên SQL Server 2022 Docker (môi trường số đo hiện có); ca nhiều phiên tải cao (đo thông lượng thuộc kịch bản khác).

## Chạy lại ngày 21/12/2026 trên DDL hiện hành của `main` (35f5c0a)

Hai script trên chạy lại sau khi `main` có thêm các thay đổi DDL của nhóm: **40/40 và 15/15 PASS (55/55)**, cùng kết quả từng ca với lần ngày 19/12. Môi trường: LocalDB 17.0.1000.7, CSDL tạm dựng từ `sql/ddl/01..06`, `KB10_01_proc.sql`, `KB08_01_proc.sql`; lần này đã chạy thêm `KB10_02_index.sql`, `KB08_02_index.sql` trước khi kiểm (hai chỉ mục này không đổi kết quả đúng/sai; ca ở trên không đo thời gian). CSDL tạm đã xóa sau khi chạy.

## Kiểm thử ứng dụng với SQL Server thật (P4.04)

Màn hình Hội viên & Loyalty, KB08 và KB10 của ứng dụng chạy qua API ở `DATA_MODE=sql` (Windows Authentication, ODBC Driver 18, LocalDB), kiểm bằng `sql/tests/P4.04_chay_api_sql_that.mjs` trên dữ liệu thử `sql/tests/P4.04_du_lieu_thu_ung_dung.sql`: **27/27 PASS**. Nội dung: kết nối; đọc hồ sơ và hạng; KB08 Base = Opt trên cả hai tập kết quả; KB10 Base và Opt cùng đưa hội viên từ 98 điểm, 9.800.000 đồng lên 102 điểm, 10.250.000 đồng, Gold, gửi lại cùng hóa đơn không cộng lại; thêm, sửa, xóa hồ sơ; CCCD trùng, ngày sinh sau ngày đăng ký, xóa hội viên đã có hóa đơn đều bị CSDL chặn và API trả lỗi 409; điểm, chi tiêu không ghi được qua API. Log: `docs/evidence/P4.04/P404_api_sql_that_log.txt`. Ảnh giao diện chạy SQL thật: `docs/evidence/P4.04/`. Dữ liệu thử nhỏ, không phải số đo hiệu năng.
