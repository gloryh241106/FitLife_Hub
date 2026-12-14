/* P3.14 - PHIÊN B (tab SSMS thứ hai): một hóa đơn thanh toán thành công
   chen vào giữa hai lần đọc của phiên A. Hóa đơn thử là bản sao thông tin
   người lập, hội viên của một hóa đơn có sẵn ở cùng chi nhánh. */
SET NOCOUNT ON;
DECLARE @MaCN VARCHAR(20) = (SELECT MIN(MaCN) FROM dbo.HOADON);
DECLARE @Ma BIGINT = (SELECT MAX(MaHoaDon) + 1 FROM dbo.HOADON);
DECLARE @Luc DATETIME2(0) = SYSDATETIME();
DECLARE @BatDau DATETIME2(3) = SYSDATETIME();

SET LOCK_TIMEOUT 30000;
INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN,
                        PhuongThucThanhToan, ThoiDiemThanhToan, KetQuaThanhToan, ThamChieuNguon)
SELECT TOP (1) @Ma, @Luc, MaNhanVienLap, MaHoiVien, MaCN,
       N'Tiền mặt', @Luc, N'Thành công', CONCAT('KB08-TEST-', @Ma)
FROM dbo.HOADON WHERE MaCN = @MaCN;

SELECT @Ma AS MaHoaDonThu, DATEDIFF(MILLISECOND, @BatDau, SYSDATETIME()) AS ThoiGianCho_ms;

/* Xóa hóa đơn thử sau khi chụp ảnh:
   DELETE FROM dbo.HOADON WHERE ThamChieuNguon LIKE 'KB08-TEST-%'; */
