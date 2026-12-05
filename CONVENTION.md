# Quy ước của nhóm

## 1. Đặt tên trong SQL

| Đối tượng | Mẫu | Ví dụ |
|---|---|---|
| Khóa chính / khóa ngoại | `PK_Bang`, `FK_Bang_BangThamChieu` | `FK_CHECKIN_HOIVIEN` |
| Index / unique index | `IX_Bang_Cot`, `UX_Bang_Cot` | `IX_CHECKIN_MaHoiVien_ThoiGianVao` |
| Partition | `pf_Bang_Khoa`, `ps_Bang_Khoa` | `pf_CHECKIN_Tuan` |
| Stored procedure | `usp_KBxx_Base`, `usp_KBxx_Opt` | `usp_KB05_Opt` |
| Function | `fn_MucDich` | `fn_HangHoiVien` |
| Trigger | `trg_Bang_MucDich` | `trg_TONKHO_ChanAm` |

- Script trong `sql/ddl` đánh số theo thứ tự chạy: `01_ddl_chinhanh.sql`, `02_ddl_hoivien.sql`, ... Chạy từ `01` đến hết trên một database trống phải không lỗi.
- Script phải chạy lại được nhiều lần: dùng `CREATE OR ALTER` cho proc/function/trigger/view, và kiểm tra `IF OBJECT_ID(...) IS NOT NULL` trước khi `DROP` bảng hoặc index.

## 2. Quy tắc Git

### 2.1. Không ai push thẳng lên `main`

Mọi thay đổi đi qua Pull Request (PR) và phải có người review duyệt.

### 2.2. Mỗi mã công việc một nhánh

Tên nhánh: `<tên>/<mã CV>-<mô-tả-ngắn>`, viết thường, không dấu.

```
hoang/P2.01-ddl-chinhanh
son/P3.09-kb10-loyalty
thuy/P2.07-sinh-du-lieu
trung/P3.01-kb01-partition-checkin
```

### 2.3. Quy trình cho một công việc

```bash
git switch main
git pull                                   # luôn lấy main mới nhất trước khi bắt đầu
git switch -c hoang/P2.01-ddl-chinhanh     # tạo nhánh cho công việc
# ... làm việc, commit nhiều lần cũng được ...
git push -u origin hoang/P2.01-ddl-chinhanh
```

Sau đó mở PR trên GitHub vào `main`:

- **Tiêu đề PR:** `[P2.01] DDL chi nhánh, dịch vụ, nhân viên`
- **Reviewer:** đúng người review của mã CV đó trong sheet Tasks
- **Mô tả PR:** làm gì, chạy thử ra sao, kết quả đo (nếu có), còn thiếu gì

Cập nhật sheet theo PR:

| Lúc | Trạng thái trên sheet |
|---|---|
| Bắt đầu làm | Đang làm |
| Mở PR | Chờ review (dán link PR vào cột Ghi chú) |
| PR được merge | Hoàn thành |

### 2.4. Commit message

Bắt đầu bằng mã CV, sau đó là nội dung ngắn gọn, tiếng Việt có dấu cũng được:

```
[P2.01] Thêm bảng CHINHANH, NHANVIEN, LICHSU_CONGTAC
[P3.01] Partition CHECKIN theo tuần
[P3.01] Sửa index phủ cho tra cứu quyền
```

Mỗi commit một ý. Không commit chung kiểu "update", "fix".

### 2.5. Review và merge

- Người review đọc code, chạy thử script trên máy mình, ghi nhận xét vào PR **và** cột "Nhận xét của người review" trong sheet.
- Người làm sửa theo nhận xét, push thêm commit lên cùng nhánh.
- Người review bấm **Approve**, sau đó **người làm** bấm **Squash and merge**, rồi xóa nhánh.
- Nếu PR bị conflict với `main`: `git pull origin main` vào nhánh mình, sửa conflict, push lại.

### 2.6. Không commit

- File database và backup (`*.mdf`, `*.ldf`, `*.bak`), đã có trong `.gitignore`
- `node_modules/`, `.env` (mật khẩu kết nối SQL Server); mỗi người tự tạo `.env` trên máy
- File dữ liệu sinh ra quá lớn (> 50 MB): commit **script sinh** dữ liệu, không commit dữ liệu
