USE CSDLNC_FITLIFE_HUB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* P3.04 / LG35. Chỉ thanh toán hóa đơn sản phẩm đã lập, không có dòng gói.
   Các luồng sửa chi tiết phải khóa HOADON trước và chỉ sửa khi chưa thanh toán.
   Không gọi từ transaction ngoài: rollback/retry phải sở hữu toàn bộ transaction.
   Core dùng chung KB03 để không có hai nơi tự trừ tồn. Không có trigger trừ tồn.
   @CheDo: 0 = lỗi read-modify-write KB04; 1 = atomic; 2 = atomic nhưng giữ khóa lâu KB03 Base.
   @DoTreMs mô phỏng xử lý khuyến mãi/độ trễ để demo, không phải thời gian đo thật.
   Q08-Q13 theo Chương 5/6 TongHop_KB01-KB10; gọi chung Loyalty KB10, không cấp gói. */
CREATE OR ALTER PROCEDURE dbo.usp_KB04_ThanhToanSanPham
    @MaHoaDon BIGINT,
    @PhuongThuc NVARCHAR(20),
    @ThamChieuNguon VARCHAR(128),
    @SoTienThanhToan DECIMAL(19,0),
    @ThoiDiem DATETIME2(0) = NULL,
    @CheDo TINYINT = 1,
    @DoTreMs INT = 0,
    @ThuLaiToiDa INT = 0,
    @ThanhToanThanhCong BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    IF @@TRANCOUNT <> 0 THROW 51000, N'Phải gọi ngoài transaction khác.', 1;
    IF OBJECT_ID(N'dbo.usp_KB10_CongLoyalty', N'P') IS NULL
        THROW 51000, N'Cài KB10_01_proc.sql trước khi thanh toán.', 1;
    IF @ThanhToanThanhCong IS NULL OR @ThanhToanThanhCong = 0
        THROW 51006, N'Nguồn thanh toán không xác nhận thành công; giữ nguyên hóa đơn.', 1;
    IF @SoTienThanhToan IS NULL OR @SoTienThanhToan < 0
        THROW 51000, N'Số tiền thanh toán không hợp lệ.', 1;
    IF @CheDo IS NULL OR @CheDo NOT IN (0, 1, 2)
       OR @DoTreMs IS NULL OR @DoTreMs NOT BETWEEN 0 AND 10000
       OR @ThuLaiToiDa IS NULL OR @ThuLaiToiDa NOT BETWEEN 0 AND 5
        THROW 51000, N'Tham số chế độ/độ trễ/số lần thử lại không hợp lệ.', 1;
    IF @PhuongThuc IS NULL OR @PhuongThuc NOT IN (N'Tiền mặt', N'VNPay', N'Thẻ', N'Nội bộ')
       OR NULLIF(LTRIM(RTRIM(@ThamChieuNguon)), '') IS NULL
        THROW 51000, N'Phương thức hoặc tham chiếu thanh toán không hợp lệ.', 1;

    SET @ThoiDiem = ISNULL(@ThoiDiem, SYSDATETIME());
    DECLARE @Lan INT = 0, @MaCN VARCHAR(20), @TrangThai NVARCHAR(30),
            @NguonCu VARCHAR(128), @PhuongThucCu NVARCHAR(20), @NgayLap DATETIME2(0),
            @MaSP VARCHAR(20), @SL INT, @TonCu INT, @Dong INT, @MaHV BIGINT,
            @ThanhTien DECIMAL(19,0),
            @Delay VARCHAR(12) = CONVERT(VARCHAR(12), DATEADD(MILLISECOND, @DoTreMs, CAST('00:00:00' AS TIME(3))));
    DECLARE @Hang TABLE (MaSP VARCHAR(20) PRIMARY KEY, SoLuong INT NOT NULL, TonCu INT NULL);

    /* Opt KB03 xử lý phần việc mô phỏng trước khi lấy khóa. */
    IF @CheDo = 1 AND @DoTreMs > 0 WAITFOR DELAY @Delay;
    WHILE 1 = 1
    BEGIN
        BEGIN TRY
            DELETE FROM @Hang;
            SELECT @MaCN = NULL, @TrangThai = NULL, @MaSP = NULL;

            IF @CheDo = 0
            BEGIN
                /* Cố ý SAI: đọc tồn ngoài transaction, sau đó ghi lại giá trị cũ - SL.
                   CHECK >= 0 vẫn bật: hai đơn có thể cùng thành công khi tồn chỉ có 1. */
                SELECT @MaCN = MaCN FROM dbo.HOADON WHERE MaHoaDon = @MaHoaDon;
                INSERT @Hang (MaSP, SoLuong, TonCu)
                SELECT c.MaSP, c.SoLuong, t.SoLuongHienCo
                FROM dbo.CHITIET_HOADON c
                LEFT JOIN dbo.TONKHO t ON t.MaCN = @MaCN AND t.MaSP = c.MaSP
                WHERE c.MaHoaDon = @MaHoaDon AND c.MaSP IS NOT NULL;
                IF @DoTreMs > 0 WAITFOR DELAY @Delay;
            END;

            BEGIN TRANSACTION;
            /* Thứ tự chung: HOADON -> CHITIET_HOADON -> TONKHO theo MaSP tăng.
               UPDLOCK ngăn hai callback của cùng hóa đơn cùng áp dụng hiệu ứng.
               HOLDLOCK bảo vệ cả trường hợp mã hóa đơn chưa tồn tại. */
            SELECT @MaCN = MaCN, @TrangThai = KetQuaThanhToan,
                   @NguonCu = ThamChieuNguon, @PhuongThucCu = PhuongThucThanhToan,
                   @NgayLap = NgayLapHoaDon, @MaHV = MaHoiVien
            FROM dbo.HOADON WITH (UPDLOCK, HOLDLOCK)
            WHERE MaHoaDon = @MaHoaDon;
            IF @TrangThai IS NULL THROW 51001, N'Không tìm thấy hóa đơn.', 1;
            /* Q10: khóa chi tiết đến hết transaction. Mọi đường sửa dòng phải khóa hóa đơn trước. */
            SELECT @ThanhTien = SUM(SoLuong * DonGia - ROUND(SoLuong * DonGia * TyLeGiamGia / 100.0, 0))
            FROM dbo.CHITIET_HOADON WITH (HOLDLOCK) WHERE MaHoaDon = @MaHoaDon;
            IF @ThanhTien IS NULL THROW 51003, N'Hóa đơn không có chi tiết.', 1;
            IF @ThanhTien <> @SoTienThanhToan THROW 51007, N'Số tiền nguồn thanh toán không khớp hóa đơn.', 1;
            IF @ThanhTien = 0 AND @PhuongThuc <> N'Nội bộ'
                THROW 51007, N'Hóa đơn 0 đồng phải dùng nguồn Nội bộ.', 1;
            IF @TrangThai = N'Thành công'
            BEGIN
                IF @NguonCu <> @ThamChieuNguon OR @PhuongThucCu <> @PhuongThuc
                    THROW 51002, N'Hóa đơn đã thanh toán bằng nguồn khác.', 1;
                COMMIT TRANSACTION;
                SELECT 0 AS DaApDung, 'DA_THANH_TOAN' AS TrangThai, @Lan AS SoLanThuLai;
                RETURN;
            END;
            IF @TrangThai NOT IN (N'Chưa thanh toán', N'Thất bại')
                THROW 51002, N'Trạng thái hóa đơn chưa cho phép thanh toán lại.', 1;
            IF @ThoiDiem < @NgayLap THROW 51000, N'Thanh toán trước ngày lập hóa đơn.', 1;
            /* Q09: kiểm tra sớm, UNIQUE vẫn là lớp bảo vệ quyết định khi có cạnh tranh. */
            IF EXISTS (SELECT 1 FROM dbo.HOADON WHERE PhuongThucThanhToan = @PhuongThuc
                       AND ThamChieuNguon = @ThamChieuNguon AND MaHoaDon <> @MaHoaDon)
                THROW 51005, N'Nguồn thanh toán đã được sử dụng cho hóa đơn khác.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CHITIET_HOADON WITH (HOLDLOCK)
                       WHERE MaHoaDon = @MaHoaDon AND MaGoi IS NOT NULL)
                THROW 51003, N'Kịch bản chỉ xử lý hóa đơn sản phẩm, không có gói.', 1;

            IF @CheDo <> 0
                INSERT @Hang (MaSP, SoLuong)
                SELECT MaSP, SoLuong FROM dbo.CHITIET_HOADON WITH (HOLDLOCK)
                WHERE MaHoaDon = @MaHoaDon AND MaSP IS NOT NULL;
            IF NOT EXISTS (SELECT 1 FROM @Hang) THROW 51003, N'Hóa đơn không có sản phẩm.', 1;

            WHILE 1 = 1
            BEGIN
                SELECT @MaSP = MIN(MaSP) FROM @Hang WHERE @MaSP IS NULL OR MaSP > @MaSP;
                IF @MaSP IS NULL BREAK;
                SELECT @SL = SoLuong, @TonCu = TonCu FROM @Hang WHERE MaSP = @MaSP;
                IF @CheDo = 0
                BEGIN
                    IF @TonCu IS NULL OR @TonCu < @SL THROW 51004, N'Không đủ tồn kho.', 1;
                    UPDATE dbo.TONKHO SET SoLuongHienCo = @TonCu - @SL
                    WHERE MaCN = @MaCN AND MaSP = @MaSP;
                    SET @Dong = @@ROWCOUNT;
                END
                ELSE
                BEGIN
                    /* LG35: điều kiện và phép trừ trong cùng một UPDATE, không SELECT rồi trừ. */
                    UPDATE dbo.TONKHO SET SoLuongHienCo = SoLuongHienCo - @SL
                    WHERE MaCN = @MaCN AND MaSP = @MaSP AND SoLuongHienCo >= @SL;
                    SET @Dong = @@ROWCOUNT;
                END;
                IF @Dong <> 1 THROW 51004, N'Không đủ tồn kho hoặc không có dòng tồn.', 1;
            END;
            IF @CheDo = 2 AND @DoTreMs > 0 WAITFOR DELAY @Delay;

            UPDATE dbo.HOADON
            SET KetQuaThanhToan = N'Thành công', PhuongThucThanhToan = @PhuongThuc,
                ThamChieuNguon = @ThamChieuNguon, ThoiDiemThanhToan = @ThoiDiem
            WHERE MaHoaDon = @MaHoaDon AND KetQuaThanhToan IN (N'Chưa thanh toán', N'Thất bại');
            IF @@ROWCOUNT <> 1 THROW 51002, N'Hóa đơn đã đổi trạng thái.', 1;
            /* Q13: chỉ gọi helper cộng Loyalty, KHÔNG gọi usp_KB10_Opt (sẽ thanh toán lần hai).
               Lỗi Loyalty cũng rollback tồn và trạng thái hóa đơn. */
            EXEC dbo.usp_KB10_CongLoyalty @MaHV, @ThanhTien, @ThoiDiem;
            /* UNIQUE nguồn thanh toán vẫn bảo vệ hai hóa đơn dùng cùng một nguồn.
               Nếu lỗi UNIQUE/CHECK/FK, CATCH rollback cả tồn và hóa đơn. */
            COMMIT TRANSACTION;
            SELECT 1 AS DaApDung, 'THANH_CONG' AS TrangThai, @Lan AS SoLanThuLai;
            RETURN;
        END TRY
        BEGIN CATCH
            IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
            IF ERROR_NUMBER() = 51004
            BEGIN
                SELECT 0 AS DaApDung, 'HET_HANG' AS TrangThai, @Lan AS SoLanThuLai;
                RETURN;
            END;
            IF ERROR_NUMBER() IN (2601, 2627) AND EXISTS
                (SELECT 1 FROM dbo.HOADON WHERE PhuongThucThanhToan = @PhuongThuc
                 AND ThamChieuNguon = @ThamChieuNguon AND MaHoaDon <> @MaHoaDon)
                THROW 51005, N'Nguồn thanh toán đã được sử dụng cho hóa đơn khác.', 1;
            IF ERROR_NUMBER() = 1205 AND @Lan < @ThuLaiToiDa
            BEGIN
                SET @Lan += 1;
                DECLARE @Backoff VARCHAR(12) = CONVERT(VARCHAR(12), DATEADD(MILLISECOND,
                    50 * POWER(2, @Lan - 1) + ABS(CHECKSUM(NEWID()) % 50), CAST('00:00:00' AS TIME(3))));
                WAITFOR DELAY @Backoff; -- sau rollback; retry TOÀN BỘ transaction, chỉ lỗi 1205
            END
            ELSE IF ERROR_NUMBER() = 1205
            BEGIN
                SELECT 0 AS DaApDung, 'DEADLOCK' AS TrangThai, @Lan AS SoLanThuLai;
                RETURN;
            END
            ELSE THROW;
        END CATCH;
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB04_Base
    @MaHoaDon BIGINT, @PhuongThuc NVARCHAR(20), @ThamChieuNguon VARCHAR(128),
    @SoTienThanhToan DECIMAL(19,0), @ThoiDiem DATETIME2(0) = NULL, @DoTreMs INT = 3000,
    @ThanhToanThanhCong BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_KB04_ThanhToanSanPham @MaHoaDon, @PhuongThuc, @ThamChieuNguon,
        @SoTienThanhToan, @ThoiDiem, @CheDo = 0, @DoTreMs = @DoTreMs,
        @ThanhToanThanhCong = @ThanhToanThanhCong;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB04_Opt
    @MaHoaDon BIGINT, @PhuongThuc NVARCHAR(20), @ThamChieuNguon VARCHAR(128),
    @SoTienThanhToan DECIMAL(19,0), @ThoiDiem DATETIME2(0) = NULL, @DoTreMs INT = 3000,
    @ThanhToanThanhCong BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_KB04_ThanhToanSanPham @MaHoaDon, @PhuongThuc, @ThamChieuNguon,
        @SoTienThanhToan, @ThoiDiem, @CheDo = 1, @DoTreMs = @DoTreMs, @ThuLaiToiDa = 3,
        @ThanhToanThanhCong = @ThanhToanThanhCong;
END;
GO
