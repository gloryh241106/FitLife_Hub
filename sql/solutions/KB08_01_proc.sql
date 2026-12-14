/* P3.10 - KB08: báo cáo doanh thu khi có thanh toán đồng thời
   Chạy trước khi đo: tạo hai thủ tục (chưa tạo chỉ mục). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* Cần cho mức cô lập SNAPSHOT. Chạy một lần cho mỗi CSDL. */
ALTER DATABASE CURRENT SET ALLOW_SNAPSHOT_ISOLATION ON;
GO

/* Bản KHÔNG giải pháp: READ COMMITTED.
   @ChoGiay: số giây chờ giữa hai lần đọc, để phiên khác kịp thanh toán. */
CREATE OR ALTER PROCEDURE dbo.usp_KB08_Base
    @MaCN    VARCHAR(20),
    @TuNgay  DATETIME2(0),
    @DenNgay DATETIME2(0),   -- không bao gồm
    @ChoGiay INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    DECLARE @Cho CHAR(8) = CONVERT(CHAR(8), DATEADD(SECOND, @ChoGiay, 0), 108);

    BEGIN TRANSACTION;
        /* Q02 - tổng doanh thu */
        SELECT COUNT(DISTINCT h.MaHoaDon) AS SoHoaDon,
               ISNULL(SUM(c.SoLuong * c.DonGia
                   - ROUND(c.SoLuong * c.DonGia * c.TyLeGiamGia / 100.0, 0)), 0) AS DoanhThu
        FROM dbo.HOADON h
        JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon
        WHERE h.MaCN = @MaCN AND h.KetQuaThanhToan = N'Thành công'
          AND h.ThoiDiemThanhToan >= @TuNgay AND h.ThoiDiemThanhToan < @DenNgay;

        IF @ChoGiay > 0 WAITFOR DELAY @Cho;

        /* Q03 - doanh thu theo phương thức thanh toán */
        SELECT h.PhuongThucThanhToan,
               COUNT(DISTINCT h.MaHoaDon) AS SoHoaDon,
               SUM(c.SoLuong * c.DonGia
                   - ROUND(c.SoLuong * c.DonGia * c.TyLeGiamGia / 100.0, 0)) AS DoanhThu
        FROM dbo.HOADON h
        JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon
        WHERE h.MaCN = @MaCN AND h.KetQuaThanhToan = N'Thành công'
          AND h.ThoiDiemThanhToan >= @TuNgay AND h.ThoiDiemThanhToan < @DenNgay
        GROUP BY h.PhuongThucThanhToan;
    COMMIT TRANSACTION;
END;
GO

/* Bản CÓ giải pháp: SNAPSHOT - cả hai lần đọc cùng nhìn một thời điểm,
   không chặn giao dịch thanh toán. */
CREATE OR ALTER PROCEDURE dbo.usp_KB08_Opt
    @MaCN    VARCHAR(20),
    @TuNgay  DATETIME2(0),
    @DenNgay DATETIME2(0),
    @ChoGiay INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL SNAPSHOT;
    DECLARE @Cho CHAR(8) = CONVERT(CHAR(8), DATEADD(SECOND, @ChoGiay, 0), 108);

    BEGIN TRANSACTION;
        SELECT COUNT(DISTINCT h.MaHoaDon) AS SoHoaDon,
               ISNULL(SUM(c.SoLuong * c.DonGia
                   - ROUND(c.SoLuong * c.DonGia * c.TyLeGiamGia / 100.0, 0)), 0) AS DoanhThu
        FROM dbo.HOADON h
        JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon
        WHERE h.MaCN = @MaCN AND h.KetQuaThanhToan = N'Thành công'
          AND h.ThoiDiemThanhToan >= @TuNgay AND h.ThoiDiemThanhToan < @DenNgay;

        IF @ChoGiay > 0 WAITFOR DELAY @Cho;

        SELECT h.PhuongThucThanhToan,
               COUNT(DISTINCT h.MaHoaDon) AS SoHoaDon,
               SUM(c.SoLuong * c.DonGia
                   - ROUND(c.SoLuong * c.DonGia * c.TyLeGiamGia / 100.0, 0)) AS DoanhThu
        FROM dbo.HOADON h
        JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon
        WHERE h.MaCN = @MaCN AND h.KetQuaThanhToan = N'Thành công'
          AND h.ThoiDiemThanhToan >= @TuNgay AND h.ThoiDiemThanhToan < @DenNgay
        GROUP BY h.PhuongThucThanhToan;
    COMMIT TRANSACTION;
END;
GO
