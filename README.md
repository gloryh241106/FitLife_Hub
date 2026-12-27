# FitLife_Hub

CSC12002 – Đồ án CSDLNC 2627.ADB.01 – FitLife Hub (Nhóm 2627.ADB.CLC.3)

Giai đoạn 2: thiết kế mức vật lý (index, partition, stored procedure, trigger), dữ liệu mô phỏng và ứng dụng demo.

- **CSDL:** SQL Server 2025 (17.0), đo bằng SSMS 22
- **Ứng dụng:** Node.js/Express + React (mức demo, trọng tâm là CSDL)
- **Phân công và tiến độ:** Google Sheet "Phân công GĐ2" (tab Tasks)
- **Kết quả đo** (`.sqlplan`, `.rpt`, `_AVR.md`): nộp vào Drive `CSDLNC/PHASE 2/Measurement_Result` theo file "Quy trình đo chung"
- **Quy ước đặt tên và quy tắc Git:** xem [CONVENTION.md](CONVENTION.md) trước khi bắt đầu làm

## Bàn giao ngày 22/12/2026

- [Mở demo SQL, cài trên máy khác và bàn giao qua Git](docs/bao_cao/P5.12_cai_dat_va_ban_giao.md)
- [CSV so sánh KB03 cho P3.16](docs/ket_qua_do/KB03/P3.16_KB03.csv) và [báo cáo KB03/KB04](docs/bao_cao/P5.06_giai_phap_ket_qua_KB03_04.md)
- [Thiết kế vật lý](docs/thiet_ke/P2.03_P2.07_san_pham_ton_kho_hoa_don.md), [cài và nạp dữ liệu](docs/bao_cao/P5.03_cai_dat_sinh_du_lieu.md), [ảnh ứng dụng và kiểm thử SQL](docs/evidence/P4.07/README.md)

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
app/           Khung Express + React, API/registry Base–Opt, danh mục và component dùng chung; xem app/README.md
docs/evidence/ Bằng chứng KB03/KB04 (TXT/CSV/Markdown/ảnh) và kiểm thử giao diện P4.01
docs/ket_qua_do/ Kết quả KB01–KB10, gồm bảng đối chiếu Base và Opt KB03, KB04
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

Thủ tục cùng tham số: `usp_KBxx_Base` (không giải pháp) và `usp_KBxx_Opt` (có giải pháp). Base của KB05, KB06, KB07 nằm ở `sql/baseline`. Các file chỉ mục và phân vùng **chỉ chạy sau khi đã đo xong Base**.

| Kịch bản | Thủ tục | Chỉ mục, phân vùng |
|---|---|---|
| KB01, KB09 | `KB01_01_proc.sql` | `KB01_02_partition.sql` (`CHECKIN` theo tuần), `KB01_03_index.sql` |
| KB02 | `KB02_01_proc.sql` | `KB02_02_index.sql` |
| KB03, KB04 | `KB03_00_lap_hoa_don.sql`, `KB04_01_proc.sql`, rồi `KB03_01_proc.sql` | `KB03_02_index.sql`, `KB04_02_index.sql` |
| KB05 | `KB05_02_proc_opt.sql` | `KB05_01_index.sql` |
| KB06 | `KB06_03_proc_opt.sql` | `KB06_01_partition_hoadon.sql` (`HOADON` theo tháng), `KB06_02_index.sql` |
| KB07 | `KB07_02_proc_opt.sql` | `KB07_01_index.sql` |
| KB08 | `KB08_01_proc.sql` | `KB08_02_index.sql` |
| KB10 | `KB10_01_proc.sql` | `KB10_02_index.sql` |

`KB05_07_go_giai_phap.sql` gỡ giải pháp KB05 đến KB07 về Base. Cách đo và kết quả từng kịch bản nằm ở `docs/ket_qua_do/KBxx/`.

### app: khung dùng chung P4.01

Chạy từ thư mục dự án trong CMD:

```bat
cd app
npm ci
npm run dev
```

Mở `http://127.0.0.1:5173`. Mặc định chạy dữ liệu minh họa, không kết nối SQL Server. Khung có menu 10 kịch bản, Base/Opt, form/thông báo lỗi/bảng nhiều tập kết quả dùng chung, xuất JSON và trang sản phẩm/tồn kho. Có bốn theme hồng/vàng nâu/xanh lam/xanh lục, chuyển lựa chọn mượt, mây/sao chuyển động nhẹ và giao diện mobile. Xem [app/README.md](app/README.md) để cấu hình SQL thật hoặc build; [P4.01](docs/app/P4.01_khung_ung_dung.md) chỉ chỗ thành viên tích hợp, [bảng KB03/KB04](docs/app/P4.02_KB03_KB04.md) và [các bước còn lại của Thùy](docs/app/THUY_TIEN_DO_VA_BUOC_TIEP.md). Các ca SQL và số đo benchmark được nghiệm thu riêng với phần UI mock.

### sql/tests: kiểm tra

| File | Mục đích | Khi nào chạy |
|---|---|---|
| `kiem_tra_ddl_rang_buoc.sql` | Thử vi phạm khóa, CHECK, UNIQUE xem có bị chặn đúng không | Sau `ddl/` (bảng còn trống) |
| `kiem_tra_du_lieu_co_ban.sql` | Số dòng từng bảng, ràng buộc không bị tắt, các quy tắc nghiệp vụ trong dữ liệu | Sau khi nạp CSV |
| [`03_P207_DoiChieu_KB01_KB07.sql`](sql/tests/03_P207_DoiChieu_KB01_KB07.sql) | Kiểm chứng 40 ca điều kiện KB01 và 3 lịch cố ý KB07; sai kỳ vọng thì `THROW`. Chỉ đọc dữ liệu, chưa phải benchmark hoặc kiểm thử procedure | Ngay sau khi nạp CSV, trước mọi ca ghi |
| `kiem_tra_du_lieu_tinh_huong.sql` | Dữ liệu có đủ các tình huống cố ý cho KB01, KB02, KB05, KB07, KB10 không | Sau khi nạp CSV và chạy `usp_KB10_KhoiTao` |
| `KB10_doi_chieu.sql` | Điểm và chi tiêu đang lưu phải khớp cách tính lại từ hóa đơn (kết quả đúng: 0 hội viên lệch). Dùng ngày hiện tại; với dữ liệu mốc 30/11/2026 hãy đặt `@D` thành `'2026-11-30'` | Sau khi tạo thủ tục KB10 và khởi tạo điểm |
| `KB01_02_09_kiem_thu.sql`, `KB01_02_09_dong_thoi.ps1` | 32 ca chức năng trên cả hai bản; đo và tạo tranh chấp nhiều phiên | Trên bản sao, trước mọi ca ghi khác |
| `KB03_kiem_thu.sql`, `KB0304_doi_chieu_tuan_tu.sql`, `KB03_deadlock.ps1` | Chức năng, hoàn tác, so Base với Opt khi chạy tuần tự, deadlock chủ động | Sau khi chạy `KB03_KB04_fixture.sql` |
| `KB03_chay_tai.ps1`, `KB03_tong_hop.ps1`, `KB0304_do_plan.ps1`, `KB04_so_sanh_khoa.ps1` | Tải nhiều phiên, tổng hợp CSV, thu IO/TIME và plan, so phương án khóa | Xem `docs/ket_qua_do/KB03/README.md` |
| `KB04_phien_A.sql`, `KB04_phien_B.sql` | Hai phiên SSMS mua sản phẩm cuối cùng | Sau `KB04_chuan_bi.sql`; đối chiếu bằng `KB04_doi_chieu.sql` |
| `KB05_doi_chieu.sql`, `KB06_doi_chieu.sql`, `KB07_doi_chieu.sql`, `KB05_07_kiem_tay.sql` | Opt phải bằng Base (85, 32, 20 ca); kiểm tay Base | Sau khi cài giải pháp |
| `KB08_phien_A_baocao.sql`, `KB08_phien_B_thanhtoan.sql` | Hai phiên SSMS để thấy phantom read: mở phiên A, trong 15 giây chạy phiên B ở tab khác | Khi thử mức cô lập KB08 |
| `KB10_HOIVIEN_kiem_thu_toan_ven.sql`, `P2.01_kiem_tra_LG30.sql` | Ràng buộc hội viên, Loyalty; khoảng công tác không chồng lấn | Sau khi cài thủ tục |
| `P407_cai_demo.ps1` | Tạo CSDL demo mới: bảng, dữ liệu, thủ tục; thêm `-DuGiaiPhap` để cài mọi chỉ mục và phân vùng | Khi cần chạy ứng dụng với SQL Server |

### sql/baseline

Có `mau_do_hieu_nang.sql` (mẫu cách đo, xóa bộ đệm, bật thống kê, trên CSDL `TEST`, không thuộc lược đồ thật) và `KB08_KB10_do_baseline.sql` (lệnh đo KB08 và KB10 trên CSDL thật; kết quả đo nằm ở `docs/ket_qua_do/`). Thủ tục `usp_KBxx_Base` của KB08 và KB10 hiện nằm chung với `usp_KBxx_Opt` trong `sql/solutions/KBxx_01_proc.sql`.

## Chạy từ đầu trên máy mình

Cách nhanh, khoảng một phút, tạo CSDL demo riêng (chi tiết: [P5.12](docs/bao_cao/P5.12_cai_dat_va_ban_giao.md)):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File sql/tests/P407_cai_demo.ps1 -Database FitLifeHub_Demo_1 -DuGiaiPhap
```

Yêu cầu: Windows, SQL Server 2025 instance mặc định trên `localhost`, đăng nhập bằng tài khoản Windows có quyền tạo CSDL. Trình cài không hỗ trợ trực tiếp Docker, SQLEXPRESS hoặc LocalDB.

Sau khi trình cài báo READY, chạy trong SSMS để nạp bảng tổng hợp cho KB05, KB06, KB07. Nếu bỏ qua, Opt vẫn cho kết quả đúng nhưng chưa thể hiện mức cải thiện thời gian như báo cáo:

```sql
USE FitLifeHub_Demo_1;
EXEC dbo.usp_KB05_CapNhatTongHop '2026-11-01', '2026-12-01';
EXEC dbo.usp_KB06_CapNhatTongHop '2026-08-01', '2026-12-01';
EXEC dbo.usp_KB07_TinhThang '2026-11-01';
```

Cách từng bước, dùng khi cần đo Base trước:

1. Chạy `sql/ddl/01_...` đến `06_...` theo thứ tự. File 01 tự tạo CSDL `CSDLNC_FITLIFE_HUB` nếu chưa có, và mỗi file DDL tự chuyển sang CSDL đó bằng `USE`, nên không bao giờ tạo nhầm vào `master`. Hoặc chạy một lần bằng `sql/ddl/00_chay_tat_ca.sql` (SSMS: bật Query > SQLCMD Mode, sửa biến `ThuMuc`), file này chạy 01..06, kiểm thử ràng buộc và `99_kiem_tra_schema.sql`, gặp lỗi thì dừng.
2. Giải nén `sql/data/csv/CHECKIN.zip`, nạp 17 file CSV theo `sql/data/csv/README.md`.
   Chạy `sql/tests/03_P207_DoiChieu_KB01_KB07.sql` trên dữ liệu vừa nạp trước mọi ca ghi; kỳ vọng KB01 đạt 40/40, KB07 đạt 3/3 và phân bổ 1/2/0 buổi.
3. Tạo thủ tục của kịch bản (ví dụ `solutions/KB10_01_proc.sql`), rồi `EXEC dbo.usp_KB10_KhoiTao '2026-11-30'`.
4. Chạy `tests/kiem_tra_du_lieu_co_ban.sql` và `tests/kiem_tra_du_lieu_tinh_huong.sql`.
5. Đo Base theo "Quy trình đo chung", sau đó mới chạy các file chỉ mục và phân vùng của kịch bản, kiểm lại bằng các file đối chiếu trong `tests/`, rồi đo Opt.
