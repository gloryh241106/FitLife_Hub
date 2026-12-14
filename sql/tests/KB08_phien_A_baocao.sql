/* P3.14 - PHIÊN A (tab SSMS thứ nhất): đọc báo cáo hai lần trong một giao dịch.
   Cách làm: chọn MỘT mức cô lập, bấm F5, trong 15 giây chạy KB08_phien_B_thanhtoan.sql
   ở tab thứ hai, rồi so hai kết quả. Lặp lại cho từng mức. */
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
-- SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
-- SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
-- SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
-- SET TRANSACTION ISOLATION LEVEL SNAPSHOT;

DECLARE @MaCN VARCHAR(20) = (SELECT MIN(MaCN) FROM dbo.HOADON),
        @TuNgay DATETIME2(0) = '2026-11-01';                       -- đầu tháng có dữ liệu
DECLARE @DenNgay DATETIME2(0) = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE)); -- gồm cả hóa đơn thử

BEGIN TRANSACTION;
    SELECT N'Lần 1' AS Lan, COUNT(*) AS SoHoaDon
    FROM dbo.HOADON
    WHERE MaCN = @MaCN AND KetQuaThanhToan = N'Thành công'
      AND ThoiDiemThanhToan >= @TuNgay AND ThoiDiemThanhToan < @DenNgay;

    WAITFOR DELAY '00:00:15';

    SELECT N'Lần 2' AS Lan, COUNT(*) AS SoHoaDon
    FROM dbo.HOADON
    WHERE MaCN = @MaCN AND KetQuaThanhToan = N'Thành công'
      AND ThoiDiemThanhToan >= @TuNgay AND ThoiDiemThanhToan < @DenNgay;
COMMIT TRANSACTION;

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
