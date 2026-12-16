/* P2.05 - Chạy toàn bộ DDL 01..06 theo thứ tự khóa ngoại, kiểm thử ràng buộc và kiểm tra schema. Người làm: Hoang. Review: Thuy.
   Cách chạy:
   - SSMS: mở file, bật Query > SQLCMD Mode, sửa ThuMuc bên dưới thành thư mục sql của repo, bấm Execute.
   - sqlcmd: sqlcmd -S localhost -E -C -I -f 65001 -i sql\ddl\00_chay_tat_ca.sql -o docs\evidence\P2.05_log.txt
     (-I bắt buộc: thiếu thì lỗi 1934 với index có lọc; -f 65001 vì file UTF-8).
   File 01 tự tạo CSDL CSDLNC_FITLIFE_HUB nếu chưa có; các file DDL bỏ qua đối tượng đã có nên chạy lại được.
   Không DROP CSDL. Gặp lỗi SQL thì dừng ngay (:on error exit). */
:setvar ThuMuc "C:\FitLife_Hub\sql"
:on error exit

PRINT N'##### 01 Danh mục (CHINHANH, DICHVU, GOI, SANPHAM, TONKHO)';
:r $(ThuMuc)\ddl\01_ddl_danhmuc.sql
GO
PRINT N'##### 02 NHANVIEN, LICHSU_CONGTAC (+LG30)';
:r $(ThuMuc)\ddl\02_ddl_nhanvien.sql
GO
PRINT N'##### 03 QUYTAC_HANG, HOIVIEN';
:r $(ThuMuc)\ddl\03_ddl_hoivien.sql
GO
PRINT N'##### 04 HOADON, CHITIET_HOADON';
:r $(ThuMuc)\ddl\04_ddl_hoadon.sql
GO
PRINT N'##### 05 DIEUKIEN_CAPGOI, SOHUU_GOI, QUYEN_DICHVU';
:r $(ThuMuc)\ddl\05_ddl_quyen_goi.sql
GO
PRINT N'##### 06 LICHHEN, CHECKIN';
:r $(ThuMuc)\ddl\06_ddl_lichhen_checkin.sql
GO
PRINT N'##### Kiểm thử ràng buộc DDL (nhóm)';
:r $(ThuMuc)\tests\kiem_tra_ddl_rang_buoc.sql
GO
PRINT N'##### 99 Kiểm tra schema';
:r $(ThuMuc)\ddl\99_kiem_tra_schema.sql
GO
PRINT N'##### Hoàn tất: không có lỗi.';
