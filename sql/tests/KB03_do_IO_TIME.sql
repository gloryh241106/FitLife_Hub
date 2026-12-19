USE CSDLNC_FITLIFE_HUB;
GO
/* Mở trong SSMS 22; bật Include Actual Execution Plan (Ctrl+M).
   Chạy từng block trên cùng ảnh dữ liệu Base/Opt; lưu Messages .rpt và plan .sqlplan.
   File này RESET fixture KB03, không chạy khi driver tải đang hoạt động.
   @DoTreMs=0: không dùng WAITFOR để suy ra lợi ích đường SQL thuần.
   Đo 2 lần/cấu hình; thử lạnh/ấm trên instance test riêng theo quy trình nhóm.
   Không tự DBCC DROPCLEANBUFFERS vì lệnh đó ảnh hưởng cả instance.
   ALLOW_SNAPSHOT_ISOLATION phải ON giống cấu hình báo cáo KB08 ở cả Base và Opt. */
SELECT name, snapshot_isolation_state_desc, is_read_committed_snapshot_on
FROM sys.databases WHERE database_id=DB_ID();
GO

-- Chuẩn bị KHÔNG tính vào phép đo. Tạm bỏ đúng đơn demo cuối để đo việc lập lại đơn đó.
EXEC dbo.usp_KB0304_ChuanBi 'KB03';
SET XACT_ABORT ON;
BEGIN TRANSACTION;
DELETE dbo.CHITIET_HOADON WHERE MaHoaDon=930030040;
DELETE dbo.HOADON WHERE MaHoaDon=930030040;
COMMIT TRANSACTION;
GO

-- Chi phí Q01-Q07: lập một hóa đơn + dòng bán, gồm duy trì index (không gồm reset fixture).
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
EXEC dbo.usp_KB0304_LapHoaDonSanPham 930030040,930030040,930030040,
     'KBTEST_NV','KBTEST_CN','KB03_TEST_SP',1,200000,20,'2026-12-01T09:00:00';
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- Q09/Q10 chỉ đọc: trước và sau khi tạo KB03_02_index.sql.
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT MaHoaDon, KetQuaThanhToan FROM dbo.HOADON
WHERE PhuongThucThanhToan=N'VNPay' AND ThamChieuNguon='DEMO-KB03-1';
SELECT MaSP, MaGoi, SoLuong, DonGia, TyLeGiamGia
FROM dbo.CHITIET_HOADON WHERE MaHoaDon=930030001;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- Đo Q08-Q13, bao gồm cập nhật tồn, hóa đơn và Loyalty trong cùng transaction.
-- Đặt cùng phiên bản với cấu hình đang đo. Reset fixture trước MỖI lần gọi này.
DECLARE @Ban VARCHAR(4)='Base';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
IF @Ban='Base'
    EXEC dbo.usp_KB03_Base 930030001,N'VNPay','DEMO-KB03-1',160000,'2026-12-01T10:00:00',0;
ELSE IF @Ban='Opt'
    EXEC dbo.usp_KB03_Opt 930030001,N'VNPay','DEMO-KB03-1',160000,'2026-12-01T10:00:00',0;
ELSE THROW 51100,N'Chọn Base hoặc Opt.',1;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
