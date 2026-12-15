USE CSDLNC_FITLIFE_HUB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
/* Q01-Q07 dùng chung KB03/04. Không giữ chỗ/trừ tồn khi lập hóa đơn.
   Tồn đọc ở Q05 chỉ tham khảo; 40 đơn nháp vẫn có thể được lập khi tồn 30.
   Cho phép gọi trong transaction của fixture; lỗi được chuyển lên caller để rollback. */
CREATE OR ALTER PROCEDURE dbo.usp_KB0304_LapHoaDonSanPham
    @MaHoaDon BIGINT, @MaChiTiet BIGINT, @MaHoiVien BIGINT,
    @MaNhanVienLap VARCHAR(20), @MaCN VARCHAR(20), @MaSP VARCHAR(20),
    @SoLuong INT, @DonGia DECIMAL(19,0), @TyLeGiamGia DECIMAL(5,2),
    @NgayLap DATETIME2(0)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @SoLuong IS NULL OR @SoLuong <= 0 OR @DonGia IS NULL OR @DonGia < 0
       OR @TyLeGiamGia IS NULL OR @TyLeGiamGia NOT BETWEEN 0 AND 100 OR @NgayLap IS NULL
        THROW 51000, N'Số lượng/giá/giảm giá/ngày lập không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHoiVien = @MaHoiVien)
        THROW 51008, N'Hội viên không tồn tại.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.NHANVIEN WHERE MaNhanVien = @MaNhanVienLap
                   AND ChucVu IN (N'Lễ tân', N'Bán hàng'))
        THROW 51008, N'Nhân viên phải là lễ tân hoặc nhân viên bán hàng.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCN)
        THROW 51008, N'Chi nhánh không tồn tại.', 1;
    DECLARE @GiaNiemYet DECIMAL(19,0), @TonThamKhao INT, @TuMoTran BIT = 0;
    SELECT @GiaNiemYet = GiaTien FROM dbo.SANPHAM WHERE MaSP = @MaSP;
    IF @GiaNiemYet IS NULL THROW 51008, N'Sản phẩm không tồn tại.', 1;
    SELECT @TonThamKhao = SoLuongHienCo FROM dbo.TONKHO WHERE MaCN = @MaCN AND MaSP = @MaSP;
    IF @TonThamKhao IS NULL THROW 51008, N'Không có cặp chi nhánh - sản phẩm trong kho.', 1;
    BEGIN TRY
        IF @@TRANCOUNT = 0
        BEGIN
            SET @TuMoTran = 1;
            BEGIN TRANSACTION;
        END;
        INSERT dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, KetQuaThanhToan)
        VALUES (@MaHoaDon, @NgayLap, @MaNhanVienLap, @MaHoiVien, @MaCN, N'Chưa thanh toán');
        INSERT dbo.CHITIET_HOADON (MaChiTiet, MaHoaDon, MaSP, SoLuong, DonGia, TyLeGiamGia)
        VALUES (@MaChiTiet, @MaHoaDon, @MaSP, @SoLuong, @DonGia, @TyLeGiamGia);
        IF @TuMoTran = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @TuMoTran = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
