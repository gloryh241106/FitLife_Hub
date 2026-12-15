USE CSDLNC_FITLIFE_HUB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
/* Cài helper một lần. Dữ liệu demo nằm riêng trong KBTEST_CN, không sửa tồn CSV.
   Mỗi lần chuẩn bị sẽ reset CHỈ vùng mã dành cho KB03 hoặc KB04.
   Không chuẩn bị/reset khi các phiên tải còn đang chạy. */
CREATE OR ALTER PROCEDURE dbo.usp_KB0304_ChuanBi
    @KB VARCHAR(4), @SoYeuCau INT = NULL, @TonBanDau INT = NULL, @SoCapSanPham INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @@TRANCOUNT <> 0 THROW 51100, N'Gọi chuẩn bị ngoài transaction.', 1;
    IF @KB IS NULL OR @KB NOT IN ('KB03', 'KB04') THROW 51100, N'Chỉ hỗ trợ KB03/KB04.', 1;
    SET @SoYeuCau = ISNULL(@SoYeuCau, CASE WHEN @KB = 'KB03' THEN 40 ELSE 2 END);
    SET @TonBanDau = ISNULL(@TonBanDau, CASE WHEN @KB = 'KB03' THEN 30 ELSE 1 END);
    IF @SoYeuCau NOT BETWEEN 1 AND 1000 OR @TonBanDau < 0
       OR @SoCapSanPham IS NULL OR @SoCapSanPham NOT IN (1, 2)
        THROW 51100, N'Số yêu cầu 1..1000, tồn ban đầu >= 0.', 1;
    DECLARE @Goc BIGINT = CASE WHEN @KB = 'KB03' THEN 930030000 ELSE 930040000 END,
            @SP VARCHAR(20) = CONCAT(@KB, '_TEST_SP'), @I INT = 1,
            @Ma BIGINT, @SPPhu VARCHAR(20) = CONCAT(@KB, '_TEST_SP_B'), @SPDon VARCHAR(20),
            @TonChinh INT = @TonBanDau, @TonPhu INT = 0,
            @Giam DECIMAL(5,2) = CASE WHEN @KB = 'KB03' THEN 20 ELSE 0 END;
    IF @SoCapSanPham = 2
        SELECT @TonChinh = (@TonBanDau + 1) / 2, @TonPhu = @TonBanDau / 2;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF EXISTS (SELECT 1 FROM dbo.HOADON WHERE MaHoaDon BETWEEN @Goc + 1 AND @Goc + 1000
                   AND (MaCN <> 'KBTEST_CN' OR MaNhanVienLap <> 'KBTEST_NV'
                        OR MaHoiVien <> MaHoaDon))
            THROW 51100, N'Vùng mã demo đã có dữ liệu khác; không được reset.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CHITIET_HOADON
                   WHERE MaChiTiet BETWEEN @Goc + 1 AND @Goc + 1000
                     AND MaHoaDon NOT BETWEEN @Goc + 1 AND @Goc + 1000)
            THROW 51100, N'Vùng mã chi tiết demo đã có dữ liệu khác.', 1;
        DELETE FROM dbo.CHITIET_HOADON WHERE MaHoaDon BETWEEN @Goc + 1 AND @Goc + 1000;
        DELETE FROM dbo.HOADON WHERE MaHoaDon BETWEEN @Goc + 1 AND @Goc + 1000;
        IF EXISTS (SELECT 1 FROM dbo.HOADON WHERE MaHoiVien BETWEEN @Goc + 1 AND @Goc + 1000)
            THROW 51100, N'Hội viên demo có hóa đơn ngoài vùng reset.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHoiVien BETWEEN @Goc + 1 AND @Goc + 1000
                   AND HoTen NOT LIKE CONCAT(N'Hội viên demo ', @KB, ' %'))
            THROW 51100, N'Vùng mã hội viên demo đã có dữ liệu khác; không được reset.', 1;
        UPDATE dbo.HOIVIEN SET DiemLoyalty = 0, TongChiTieu12Thang = 0, MocCapNhatLoyalty = '2026-12-01'
        WHERE MaHoiVien BETWEEN @Goc + 1 AND @Goc + 1000;
        IF NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = 'KBTEST_CN')
            INSERT dbo.CHINHANH VALUES ('KBTEST_CN', N'Chi nhánh kiểm thử KB03/04',
                N'Dữ liệu demo P3.04/P3.05', '0000000000', '06:00', '23:00', 1000);
        IF NOT EXISTS (SELECT 1 FROM dbo.NHANVIEN WHERE MaNhanVien = 'KBTEST_NV')
            INSERT dbo.NHANVIEN VALUES ('KBTEST_NV', N'Nhân viên demo KB03/04', '0000000000', N'Bán hàng', 0);
        IF NOT EXISTS (SELECT 1 FROM dbo.SANPHAM WHERE MaSP = @SP)
            INSERT dbo.SANPHAM VALUES (@SP, CONCAT(N'Sản phẩm demo ', @KB), N'Demo', 200000);
        IF NOT EXISTS (SELECT 1 FROM dbo.SANPHAM WHERE MaSP = @SPPhu)
            INSERT dbo.SANPHAM VALUES (@SPPhu, CONCAT(N'Sản phẩm đối chứng ', @KB), N'Demo', 200000);
        UPDATE dbo.TONKHO SET SoLuongHienCo = @TonChinh WHERE MaCN = 'KBTEST_CN' AND MaSP = @SP;
        IF @@ROWCOUNT = 0 INSERT dbo.TONKHO VALUES ('KBTEST_CN', @SP, @TonChinh);
        UPDATE dbo.TONKHO SET SoLuongHienCo = @TonPhu WHERE MaCN = 'KBTEST_CN' AND MaSP = @SPPhu;
        IF @@ROWCOUNT = 0 INSERT dbo.TONKHO VALUES ('KBTEST_CN', @SPPhu, @TonPhu);
        WHILE @I <= @SoYeuCau
        BEGIN
            SET @Ma = @Goc + @I;
            SET @SPDon = CASE WHEN @SoCapSanPham = 2 AND @I % 2 = 0 THEN @SPPhu ELSE @SP END;
            IF NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHoiVien = @Ma)
                INSERT dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT, MocCapNhatLoyalty)
                VALUES (@Ma, CONCAT(N'Hội viên demo ', @KB, ' ', @I), '2026-11-30', '0000000000', '2026-12-01');
            EXEC dbo.usp_KB0304_LapHoaDonSanPham @Ma, @Ma, @Ma,
                'KBTEST_NV', 'KBTEST_CN', @SPDon, 1, 200000, @Giam, '2026-12-01T09:00:00';
            SET @I += 1;
        END;
        COMMIT TRANSACTION;
        SELECT @KB AS KB, @SoYeuCau AS SoYeuCau, @TonBanDau AS TonBanDau,
               @Goc + 1 AS HoaDonDau, @Goc + @SoYeuCau AS HoaDonCuoi, @SoCapSanPham AS SoCapSanPham;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB0304_DoiChieu
    @KB VARCHAR(4), @TonBanDau INT, @ChoPhepLoi BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF @KB IS NULL OR @KB NOT IN ('KB03', 'KB04') THROW 51100, N'Chỉ hỗ trợ KB03/KB04.', 1;
    DECLARE @Goc BIGINT = CASE WHEN @KB = 'KB03' THEN 930030000 ELSE 930040000 END,
            @Ton INT, @DaBan BIGINT, @SoDon BIGINT,
            @DoanhThu DECIMAL(19,0), @DiemNguon BIGINT, @DiemLuu BIGINT, @ChiTieuLuu DECIMAL(19,0);
    SELECT @Ton = SUM(SoLuongHienCo) FROM dbo.TONKHO
    WHERE MaCN = 'KBTEST_CN' AND MaSP IN (CONCAT(@KB, '_TEST_SP'), CONCAT(@KB, '_TEST_SP_B'));
    SELECT @DaBan = ISNULL(SUM(CONVERT(BIGINT, c.SoLuong)), 0), @SoDon = COUNT_BIG(*)
    FROM dbo.HOADON h JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon
    WHERE h.MaHoaDon BETWEEN @Goc + 1 AND @Goc + 1000
      AND h.MaCN = 'KBTEST_CN' AND h.KetQuaThanhToan = N'Thành công'
      AND c.MaSP IN (CONCAT(@KB, '_TEST_SP'), CONCAT(@KB, '_TEST_SP_B'));
    SELECT @DoanhThu = ISNULL(SUM(dbo.fn_ThanhTienHoaDon(MaHoaDon)), 0),
           @DiemNguon = ISNULL(SUM(CONVERT(BIGINT, FLOOR(dbo.fn_ThanhTienHoaDon(MaHoaDon) / 100000))), 0)
    FROM dbo.HOADON WHERE MaHoaDon BETWEEN @Goc + 1 AND @Goc + 1000
      AND MaCN = 'KBTEST_CN' AND KetQuaThanhToan = N'Thành công';
    SELECT @DiemLuu = ISNULL(SUM(DiemLoyalty), 0), @ChiTieuLuu = ISNULL(SUM(TongChiTieu12Thang), 0)
    FROM dbo.HOIVIEN WHERE MaHoiVien BETWEEN @Goc + 1 AND @Goc + 1000;
    SELECT @KB AS KB, @TonBanDau AS TonBanDau, @SoDon AS DonThanhCong,
           @DaBan AS SoLuongDaBan, @Ton AS TonCuoi,
           @TonBanDau - @DaBan - @Ton AS ChenhLech,
           @DoanhThu AS DoanhThu, @DiemNguon AS DiemTuNguon, @DiemLuu AS DiemDaLuu, @ChiTieuLuu AS ChiTieuDaLuu,
           CASE WHEN @Ton >= 0 AND @DaBan <= @TonBanDau AND @TonBanDau - @DaBan = @Ton
                     AND @DiemNguon = @DiemLuu AND @DoanhThu = @ChiTieuLuu
                THEN 'PASS' ELSE 'FAIL' END AS KetQua;
    IF @ChoPhepLoi = 0 AND (@Ton IS NULL OR @Ton < 0 OR @DaBan > @TonBanDau OR @TonBanDau - @DaBan <> @Ton
                           OR @DiemNguon <> @DiemLuu OR @DoanhThu <> @ChiTieuLuu)
        THROW 51101, N'Sai bất biến tồn kho hoặc doanh thu/Loyalty không khớp nguồn.', 1;
END;
GO
