# Dữ liệu CSV (P2.07)

Dữ liệu mô phỏng do Thùy sinh (seed 2627, mốc D = 30/11/2026), UTF-8. Số dòng mục tiêu: 18 bảng, tổng 1.304.717 dòng.

- `CHECKIN.csv` nặng khoảng 60 MB nên được nén thành `CHECKIN.zip`. Giải nén ra cùng thư mục trước khi nạp.
- `QUYTAC_HANG` không có file CSV vì đã nạp sẵn trong `ddl/03_ddl_hoivien.sql`.
- Nạp bằng `BULK INSERT ... WITH (FORMAT='CSV', FIRSTROW=2, CODEPAGE='65001', KEEPNULLS, CHECK_CONSTRAINTS)`, theo thứ tự khóa ngoại:
  CHINHANH, DICHVU, CUNGCAP_DICHVU, GOIDICHVU, GOI_DICHVU, SANPHAM, TONKHO, NHANVIEN, LICHSU_CONGTAC, HOIVIEN, HOADON, CHITIET_HOADON, DIEUKIEN_CAPGOI, SOHUU_GOI, QUYEN_DICHVU, LICHHEN, CHECKIN.
- Tạo bảng trước bằng `ddl/01_...` đến `ddl/06_...` (chạy theo số thứ tự).
- Sau khi nạp: chạy `EXEC dbo.usp_KB10_KhoiTao '2026-11-30'`, rồi `tests/kiem_tra_du_lieu_co_ban.sql` và `tests/kiem_tra_du_lieu_tinh_huong.sql`.
