/* P3.09 - KB10: điểm và hạng hội viên (Vấn đề 4)
   Chưa tạo chỉ mục (xem KB10_02_index.sql).
   Ghép với thủ tục thanh toán của Thùy: gọi usp_KB10_CongLoyalty bên trong
   giao dịch thanh toán, ngay sau khi hóa đơn chuyển sang Thành công. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* Tiền thực trả của một hóa đơn (LG10) */
CREATE OR ALTER FUNCTION dbo.fn_ThanhTienHoaDon (@MaHoaDon BIGINT)
RETURNS DECIMAL(19,0)
AS
BEGIN
    RETURN (SELECT ISNULL(SUM(SoLuong * DonGia
                       - ROUND(SoLuong * DonGia * TyLeGiamGia / 100.0, 0)), 0)
            FROM dbo.CHITIET_HOADON WHERE MaHoaDon = @MaHoaDon);
END;
GO

/* Hạng = ngưỡng cao nhất không vượt tổng chi tiêu (LG34) */
CREATE OR ALTER FUNCTION dbo.fn_XepHang (@TongChiTieu DECIMAL(19,0))
RETURNS NVARCHAR(20)
AS
BEGIN
    RETURN (SELECT TOP (1) TenHang FROM dbo.QUYTAC_HANG
            WHERE NguongChiTieu <= @TongChiTieu
            ORDER BY NguongChiTieu DESC);
END;
GO

/* Bản Opt: cộng gia tăng, không quét lại 12 tháng hóa đơn.
   Phải được gọi trong một giao dịch. */
CREATE OR ALTER PROCEDURE dbo.usp_KB10_CongLoyalty
    @MaHoiVien BIGINT,
    @ThanhTien DECIMAL(19,0),
    @ThoiDiem  DATETIME2(0)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @D DATE = @ThoiDiem, @Moc DATE, @HetKy DECIMAL(19,0) = 0;

    /* Khóa dòng hội viên để hai thanh toán đồng thời xử lý lần lượt */
    SELECT @Moc = MocCapNhatLoyalty
    FROM dbo.HOIVIEN WITH (UPDLOCK) WHERE MaHoiVien = @MaHoiVien;

    /* Mốc cũ hơn hôm nay: trừ các khoản đã ra khỏi cửa sổ 12 tháng trước khi cộng */
    IF @Moc < @D
        SELECT @HetKy = ISNULL(SUM(dbo.fn_ThanhTienHoaDon(h.MaHoaDon)), 0)
        FROM dbo.HOADON h
        WHERE h.MaHoiVien = @MaHoiVien AND h.KetQuaThanhToan = N'Thành công'
          AND h.ThoiDiemThanhToan >= DATEADD(DAY, 1, CAST(DATEADD(MONTH, -12, @Moc) AS DATETIME2(0)))
          AND h.ThoiDiemThanhToan <  DATEADD(DAY, 1, CAST(DATEADD(MONTH, -12, @D)   AS DATETIME2(0)));

    UPDATE dbo.HOIVIEN
    SET DiemLoyalty        = DiemLoyalty + CAST(FLOOR(@ThanhTien / 100000) AS BIGINT),
        TongChiTieu12Thang = TongChiTieu12Thang - @HetKy + @ThanhTien,
        MocCapNhatLoyalty  = CASE WHEN @ThoiDiem > MocCapNhatLoyalty THEN @ThoiDiem
                                  ELSE MocCapNhatLoyalty END
    WHERE MaHoiVien = @MaHoiVien;
END;
GO

/* Thanh toán, bản KHÔNG giải pháp: tính lại toàn bộ 12 tháng mỗi lần */
CREATE OR ALTER PROCEDURE dbo.usp_KB10_Base
    @MaHoaDon       BIGINT,
    @PhuongThuc     NVARCHAR(20),
    @ThamChieuNguon VARCHAR(128),
    @ThoiDiem       DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @ThoiDiem = ISNULL(@ThoiDiem, SYSDATETIME());
    DECLARE @MaHV BIGINT, @ThanhTien DECIMAL(19,0), @Tong DECIMAL(19,0), @D DATE = @ThoiDiem;

    BEGIN TRANSACTION;
        UPDATE dbo.HOADON
        SET KetQuaThanhToan = N'Thành công', PhuongThucThanhToan = @PhuongThuc,
            ThamChieuNguon = @ThamChieuNguon, ThoiDiemThanhToan = @ThoiDiem,
            @MaHV = MaHoiVien
        WHERE MaHoaDon = @MaHoaDon AND KetQuaThanhToan <> N'Thành công';

        IF @@ROWCOUNT = 0            -- đã thanh toán rồi hoặc không có: không cộng lại (LG12)
        BEGIN
            ROLLBACK TRANSACTION;
            SELECT 0 AS DaApDung;
            RETURN;
        END;

        SET @ThanhTien = dbo.fn_ThanhTienHoaDon(@MaHoaDon);

        SELECT @Tong = ISNULL(SUM(c.SoLuong * c.DonGia
                   - ROUND(c.SoLuong * c.DonGia * c.TyLeGiamGia / 100.0, 0)), 0)
        FROM dbo.HOADON h
        JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon
        WHERE h.MaHoiVien = @MaHV AND h.KetQuaThanhToan = N'Thành công'
          AND h.ThoiDiemThanhToan >= DATEADD(DAY, 1, CAST(DATEADD(MONTH, -12, @D) AS DATETIME2(0)))
          AND h.ThoiDiemThanhToan <  DATEADD(DAY, 1, CAST(@D AS DATETIME2(0)));

        UPDATE dbo.HOIVIEN
        SET DiemLoyalty        = DiemLoyalty + CAST(FLOOR(@ThanhTien / 100000) AS BIGINT),
            TongChiTieu12Thang = @Tong,
            MocCapNhatLoyalty  = @ThoiDiem
        WHERE MaHoiVien = @MaHV;
    COMMIT TRANSACTION;
    SELECT 1 AS DaApDung;
END;
GO

/* Thanh toán, bản CÓ giải pháp */
CREATE OR ALTER PROCEDURE dbo.usp_KB10_Opt
    @MaHoaDon       BIGINT,
    @PhuongThuc     NVARCHAR(20),
    @ThamChieuNguon VARCHAR(128),
    @ThoiDiem       DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @ThoiDiem = ISNULL(@ThoiDiem, SYSDATETIME());
    DECLARE @MaHV BIGINT, @ThanhTien DECIMAL(19,0);

    BEGIN TRANSACTION;
        UPDATE dbo.HOADON
        SET KetQuaThanhToan = N'Thành công', PhuongThucThanhToan = @PhuongThuc,
            ThamChieuNguon = @ThamChieuNguon, ThoiDiemThanhToan = @ThoiDiem,
            @MaHV = MaHoiVien
        WHERE MaHoaDon = @MaHoaDon AND KetQuaThanhToan <> N'Thành công';

        IF @@ROWCOUNT = 0
        BEGIN
            ROLLBACK TRANSACTION;
            SELECT 0 AS DaApDung;
            RETURN;
        END;

        SET @ThanhTien = dbo.fn_ThanhTienHoaDon(@MaHoaDon);
        EXEC dbo.usp_KB10_CongLoyalty @MaHV, @ThanhTien, @ThoiDiem;
    COMMIT TRANSACTION;
    SELECT 1 AS DaApDung;
END;
GO

/* Làm mới hằng ngày: trừ khoản hết kỳ, nâng mốc. Chạy lại nhiều lần không trừ trùng.
   SQL Server Agent: tạo job chạy lệnh  EXEC dbo.usp_KB10_LamMoiHangNgay;  mỗi ngày. */
CREATE OR ALTER PROCEDURE dbo.usp_KB10_LamMoiHangNgay
    @D DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @D = ISNULL(@D, SYSDATETIME());

    BEGIN TRANSACTION;
        ;WITH HetKy AS
        (
            SELECT h.MaHoiVien,
                   SUM(c.SoLuong * c.DonGia
                       - ROUND(c.SoLuong * c.DonGia * c.TyLeGiamGia / 100.0, 0)) AS SoTien
            FROM dbo.HOIVIEN v WITH (UPDLOCK)
            JOIN dbo.HOADON h ON h.MaHoiVien = v.MaHoiVien
            JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon
            WHERE CAST(v.MocCapNhatLoyalty AS DATE) < @D
              AND h.KetQuaThanhToan = N'Thành công'
              AND h.ThoiDiemThanhToan >= DATEADD(DAY, 1, CAST(DATEADD(MONTH, -12, CAST(v.MocCapNhatLoyalty AS DATE)) AS DATETIME2(0)))
              AND h.ThoiDiemThanhToan <  DATEADD(DAY, 1, CAST(DATEADD(MONTH, -12, @D) AS DATETIME2(0)))
            GROUP BY h.MaHoiVien
        )
        UPDATE v SET v.TongChiTieu12Thang = v.TongChiTieu12Thang - k.SoTien
        FROM dbo.HOIVIEN v JOIN HetKy k ON k.MaHoiVien = v.MaHoiVien;

        UPDATE dbo.HOIVIEN SET MocCapNhatLoyalty = @D
        WHERE MocCapNhatLoyalty < CAST(@D AS DATETIME2(0));
    COMMIT TRANSACTION;
END;
GO

/* Khởi tạo điểm, chi tiêu từ hóa đơn nguồn. Chạy MỘT LẦN sau khi sinh dữ liệu. */
CREATE OR ALTER PROCEDURE dbo.usp_KB10_KhoiTao
    @D DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @D = ISNULL(@D, SYSDATETIME());

    ;WITH Tien AS
    (
        SELECT h.MaHoiVien, h.ThoiDiemThanhToan,
               SUM(c.SoLuong * c.DonGia
                   - ROUND(c.SoLuong * c.DonGia * c.TyLeGiamGia / 100.0, 0)) AS ThanhTien
        FROM dbo.HOADON h JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon
        WHERE h.KetQuaThanhToan = N'Thành công'
          AND h.ThoiDiemThanhToan < DATEADD(DAY, 1, CAST(@D AS DATETIME2(0)))
        GROUP BY h.MaHoaDon, h.MaHoiVien, h.ThoiDiemThanhToan
    ),
    TongHop AS
    (
        SELECT MaHoiVien,
               SUM(CAST(FLOOR(ThanhTien / 100000) AS BIGINT)) AS Diem,
               SUM(CASE WHEN ThoiDiemThanhToan >= DATEADD(DAY, 1, CAST(DATEADD(MONTH, -12, @D) AS DATETIME2(0)))
                        THEN ThanhTien ELSE 0 END) AS ChiTieu
        FROM Tien GROUP BY MaHoiVien
    )
    UPDATE v
    SET v.DiemLoyalty        = ISNULL(t.Diem, 0),
        v.TongChiTieu12Thang = ISNULL(t.ChiTieu, 0),
        v.MocCapNhatLoyalty  = @D
    FROM dbo.HOIVIEN v LEFT JOIN TongHop t ON t.MaHoiVien = v.MaHoiVien;
END;
GO

/* Tra cứu điểm và hạng */
CREATE OR ALTER PROCEDURE dbo.usp_KB10_TraCuu
    @MaHoiVien BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MaHoiVien, HoTen, DiemLoyalty, TongChiTieu12Thang,
           dbo.fn_XepHang(TongChiTieu12Thang) AS Hang, MocCapNhatLoyalty
    FROM dbo.HOIVIEN WHERE MaHoiVien = @MaHoiVien;
END;
GO
