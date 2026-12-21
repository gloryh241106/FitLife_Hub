

-- ---------------------------------------------------------------------
-- D. Bản KHÔNG giải pháp (đối chứng): kiểm tra rồi ghi, không giao dịch, không khóa, không thử lại.
--    Chỉ giữ hai kiểm tra liên quan đến tranh chấp (trùng giờ PT, hạn mức) để so sánh công bằng.
--    @TreMs làm giãn khoảng hở giữa kiểm tra và ghi để lỗi lộ ra ổn định khi thử nghiệm.
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.Dat_Lich_KhongGiaiPhap
    @MaLichHen        BIGINT,
    @MaHoiVien        BIGINT,
    @MaSoHuuGoi       BIGINT,
    @MaPT             VARCHAR(20),
    @MaCN             VARCHAR(20),
    @ThoiGianBatDau   DATETIME2(0),
    @ThoiGianKetThuc  DATETIME2(0),
    @TreMs            INT = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF @ThoiGianBatDau >= @ThoiGianKetThuc
        THROW 50202, N'Giờ bắt đầu phải trước giờ kết thúc.', 1;

    IF NOT EXISTS (SELECT 1 FROM NHANVIEN WHERE MaNhanVien = @MaPT AND ChucVu = N'PT')
        THROW 50205, N'Nhân viên được chọn không phải PT.', 1;

    IF EXISTS (
        SELECT 1 FROM LICHHEN
        WHERE MaPT = @MaPT
          AND TrangThai IN (N'Đã đặt', N'Đã hoàn thành')
          AND ThoiGianBatDau < @ThoiGianKetThuc
          AND @ThoiGianBatDau < ThoiGianKetThuc
    )
        THROW 50212, N'PT đã có lịch trùng khung giờ này.', 1;

    DECLARE @SoCap INT, @Dung INT;
    SELECT @SoCap = dk.SoBuoiDuocCap
    FROM SOHUU_GOI sg JOIN DIEUKIEN_CAPGOI dk ON dk.MaChiTiet = sg.MaChiTiet
    WHERE sg.MaSoHuuGoi = @MaSoHuuGoi;
    SELECT @Dung = COUNT(*) FROM LICHHEN
    WHERE MaSoHuuGoi = @MaSoHuuGoi AND TrangThai IN (N'Đã đặt', N'Đã hoàn thành');
    IF @SoCap IS NOT NULL AND @Dung >= @SoCap
        THROW 50213, N'Quyền đã dùng hết hạn mức buổi PT.', 1;

    IF @TreMs > 0
    BEGIN
        DECLARE @Cho CHAR(12) = '00:00:00.' + RIGHT('000' + CAST(@TreMs AS VARCHAR(3)), 3);
        WAITFOR DELAY @Cho;
    END;

    INSERT INTO LICHHEN (MaLichHen, MaPT, MaCN, MaSoHuuGoi, ThoiGianBatDau, ThoiGianKetThuc,
                         TrangThai, MocXacNhanKQ, DiemDanhGia, ThoiDiemDanhGia)
    VALUES (@MaLichHen, @MaPT, @MaCN, @MaSoHuuGoi, @ThoiGianBatDau, @ThoiGianKetThuc,
            N'Đã đặt', NULL, NULL, NULL);

    SELECT @MaLichHen AS MaLichHen, N'Đã đặt lịch' AS KetQua;
END;
GO