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
  ddl/         Tạo 18 bảng (khóa, CHECK, UNIQUE nghiệp vụ), đánh số theo thứ tự chạy
  data/csv/    Dữ liệu mô phỏng (CSV) và hướng dẫn nạp
  baseline/    Mẫu đo hiệu năng; nơi đặt phiên bản chưa tối ưu của từng KB (nếu tách riêng)
  solutions/   Giải pháp tối ưu của từng KB: thủ tục và chỉ mục
  tests/       Kiểm tra DDL, kiểm tra dữ liệu, đối chiếu kết quả, kịch bản chạy đồng thời
app/           Ứng dụng demo (Node/Express + React); chưa có mã
docs/evidence/ Ảnh minh chứng tiến độ, ảnh chụp kết quả đưa vào báo cáo; chưa có file
docs/ket_qua_do/ Kết quả đo hiệu năng theo từng KB (KBxx_AVR.md, thư mục Base và Opt chứa .rpt, .sqlplan); hiện có KB08, KB10
```

### sql/ddl: tạo bảng

Chạy lần lượt từ `01` đến `06` trên một CSDL trống. Mỗi file chạy lại được nhiều lần (bảng hoặc chỉ mục đã có thì bỏ qua). Chỉ có khóa, CHECK và UNIQUE nghiệp vụ; **chưa có chỉ mục tối ưu** để còn đo mốc ban đầu.

| File | Bảng |
|---|---|
| `01_ddl_danhmuc.sql` | CHINHANH, DICHVU, CUNGCAP_DICHVU, GOIDICHVU, GOI_DICHVU, SANPHAM, TONKHO |
| `02_ddl_nhanvien.sql` | NHANVIEN, LICHSU_CONGTAC |
| `03_ddl_hoivien.sql` | QUYTAC_HANG, HOIVIEN (kèm 3 hạng Silver, Gold, Platinum) |
| `04_ddl_hoadon.sql` | HOADON, CHITIET_HOADON (kèm 3 chỉ mục UNIQUE nghiệp vụ) |
| `05_ddl_quyen_goi.sql` | DIEUKIEN_CAPGOI, SOHUU_GOI, QUYEN_DICHVU |
| `06_ddl_lichhen_checkin.sql` | LICHHEN, CHECKIN |

### sql/data/csv: dữ liệu mô phỏng

CSV của 17 bảng (QUYTAC_HANG đã có sẵn trong `03_ddl_hoivien.sql`), tổng cộng 18 bảng khoảng 1,3 triệu dòng, sinh với seed 2627, mốc dữ liệu 30/11/2026. `CHECKIN.csv` nặng khoảng 60 MB nên chỉ có bản nén `CHECKIN.zip`; giải nén trước khi nạp. Thứ tự nạp và hai cách nạp (SQL Server trên Windows bằng `BULK INSERT`, hoặc SQL Server trong Docker/Linux bằng PowerShell) xem [sql/data/csv/README.md](sql/data/csv/README.md).

Tham số fixture và giải thích hai ca KB01/KB07 sau review nằm ở [FIXTURE_HUONG_DAN.md](sql/data/csv/FIXTURE_HUONG_DAN.md). KB01 kiểm tra đúng dịch vụ yêu cầu tại chi nhánh (CN12/DV03 bị từ chối, CN12/DV01 hoặc DV02 có thể hợp lệ). Ba lịch NV007 khác nơi công tác là ca cố ý; KB07 phân bổ theo lịch sử công tác tại giờ bắt đầu, riêng ba lịch cho CN01/CN02/CN03 là 1/2/0 buổi.

### sql/solutions: giải pháp theo kịch bản

Mỗi kịch bản có hai file:

- `KBxx_01_proc.sql`: hai thủ tục cùng tham số, `usp_KBxx_Base` (không giải pháp) và `usp_KBxx_Opt` (có giải pháp). Chưa tạo chỉ mục.
- `KBxx_02_index.sql`: chỉ mục (và cấu hình khác nếu có) của giải pháp. **Chỉ chạy sau khi đã đo xong Base.**

Hiện có KB08 (cô lập SNAPSHOT chống phantom read khi báo cáo doanh thu) và KB10 (cộng gia tăng điểm Loyalty thay vì tính lại 12 tháng). Các kịch bản khác thêm vào cùng thư mục theo cùng mẫu tên.

### sql/tests: kiểm tra

| File | Mục đích | Khi nào chạy |
|---|---|---|
| `kiem_tra_ddl_rang_buoc.sql` | Thử vi phạm khóa, CHECK, UNIQUE xem có bị chặn đúng không | Sau `ddl/` (bảng còn trống) |
| `kiem_tra_du_lieu_co_ban.sql` | Số dòng từng bảng, ràng buộc không bị tắt, các quy tắc nghiệp vụ trong dữ liệu | Sau khi nạp CSV |
| [`03_P207_DoiChieu_KB01_KB07.sql`](sql/tests/03_P207_DoiChieu_KB01_KB07.sql) | Kiểm chứng 40 ca điều kiện KB01 và 3 lịch cố ý KB07; sai kỳ vọng thì `THROW`. Chỉ đọc dữ liệu, chưa phải benchmark hoặc kiểm thử procedure | Ngay sau khi nạp CSV, trước mọi ca ghi |
| `kiem_tra_du_lieu_tinh_huong.sql` | Dữ liệu có đủ các tình huống cố ý cho KB01, KB02, KB05, KB07, KB10 không | Sau khi nạp CSV và chạy `usp_KB10_KhoiTao` |
| `KB10_doi_chieu.sql` | Điểm và chi tiêu đang lưu phải khớp cách tính lại từ hóa đơn (kết quả đúng: 0 hội viên lệch). Dùng ngày hiện tại; với dữ liệu mốc 30/11/2026 hãy đặt `@D` thành `'2026-11-30'` | Sau khi tạo thủ tục KB10 và khởi tạo điểm |
| `KB08_phien_A_baocao.sql`, `KB08_phien_B_thanhtoan.sql` | Hai phiên SSMS chạy tay để thấy phantom read: mở phiên A, trong 15 giây chạy phiên B ở tab khác | Khi thử mức cô lập KB08 |

### sql/baseline

Có `mau_do_hieu_nang.sql` (mẫu cách đo, xóa bộ đệm, bật thống kê, trên CSDL `TEST`, không thuộc lược đồ thật) và `KB08_KB10_do_baseline.sql` (lệnh đo KB08 và KB10 trên CSDL thật; kết quả đo nằm ở `docs/ket_qua_do/`). Thủ tục `usp_KBxx_Base` của KB08 và KB10 hiện nằm chung với `usp_KBxx_Opt` trong `sql/solutions/KBxx_01_proc.sql`.

## Chạy từ đầu trên máy mình

1. Chạy `sql/ddl/01_...` đến `06_...` theo thứ tự. File 01 tự tạo CSDL `CSDLNC_FITLIFE_HUB` nếu chưa có, và mỗi file DDL tự chuyển sang CSDL đó bằng `USE`, nên không bao giờ tạo nhầm vào `master`. Hoặc chạy một lần bằng `sql/ddl/00_chay_tat_ca.sql` (SSMS: bật Query > SQLCMD Mode, sửa biến `ThuMuc`), file này chạy 01..06, kiểm thử ràng buộc và `99_kiem_tra_schema.sql`, gặp lỗi thì dừng.
2. Giải nén `sql/data/csv/CHECKIN.zip`, nạp 17 file CSV theo `sql/data/csv/README.md`.
   Chạy `sql/tests/03_P207_DoiChieu_KB01_KB07.sql` trên dữ liệu vừa nạp trước mọi ca ghi; kỳ vọng KB01 đạt 40/40, KB07 đạt 3/3 và phân bổ 1/2/0 buổi.
3. Tạo thủ tục của kịch bản (ví dụ `solutions/KB10_01_proc.sql`), rồi `EXEC dbo.usp_KB10_KhoiTao '2026-11-30'`.
4. Chạy `tests/kiem_tra_du_lieu_co_ban.sql` và `tests/kiem_tra_du_lieu_tinh_huong.sql`.
5. Đo Base theo "Quy trình đo chung", sau đó mới chạy `solutions/KBxx_02_index.sql`, kiểm lại bằng các file đối chiếu trong `tests/`, rồi đo Opt.
