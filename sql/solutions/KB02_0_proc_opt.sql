/* =====================================================================
   KB2_04_proc.sql - KB02 Hai hội viên đặt cùng PT cùng khung giờ: PROCEDURE
   - Dat_Lich_Core          : giao dịch + khóa tường minh (quyền, rồi PT)
   - Dat_Lich               : vỏ bọc xử lý lỗi và thử lại (1205, 1222, 2601, 2627)
   - Dat_Lich_KhongGiaiPhap : bản đối chứng, không giao dịch, không khóa
   Chạy SAU KB2_04_index.sql.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- USE <TenDatabase>;
-- GO

-- ---------------------------------------------------------------------
-- C1. Dat_Lich_Core: một giao dịch, khóa tường minh.
--     Mức cô lập READ COMMITTED + UPDLOCK/HOLDLOCK trên đúng hai dòng tài nguyên:
--       (1) dòng SOHUU_GOI của quyền  -> tuần tự hóa đặt lịch trên cùng quyền (hạn mức, LG22)
--       (2) dòng NHANVIEN của PT      -> tuần tự hóa đặt lịch trên cùng PT (trùng giờ, LG21)
--     Thứ tự khóa luôn là quyền rồi PT nên không tạo vòng deadlock giữa các lời gọi Dat_Lich.
--     Chọn khóa dòng thay cho SERIALIZABLE toàn giao dịch để không khóa khoảng rộng trên LICHHEN.
--     Giới hạn: chỉ có tác dụng với mã đi qua thủ tục này; mọi lối sửa lịch khác (đổi giờ, đổi PT)
--     phải dùng cùng cơ chế khóa hoặc trigger.
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.Dat_Lich_Core
    @MaLichHen        BIGINT,
    @MaHoiVien        BIGINT,
    @MaSoHuuGoi       BIGINT,
    @MaPT             VARCHAR(20),
    @MaCN             VARCHAR(20),
    @ThoiGianBatDau   DATETIME2(0),
    @ThoiGianKetThuc  DATETIME2(0)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET LOCK_TIMEOUT 5000;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    DECLARE @MaHoiVienSoHuu BIGINT, @BatDauQuyen DATETIME2(0), @HetHanQuyen DATETIME2(0);
    DECLARE @SoBuoiCap INT, @SoBuoiDaDung INT;
    DECLARE @ChucVuPT NVARCHAR(30);
    DECLARE @Cu_MaSoHuuGoi BIGINT, @Cu_MaPT VARCHAR(20), @Cu_MaCN VARCHAR(20);
    DECLARE @Cu_BatDau DATETIME2(0), @Cu_KetThuc DATETIME2(0);

    BEGIN TRY
        IF @MaLichHen IS NULL OR @MaHoiVien IS NULL OR @MaSoHuuGoi IS NULL OR @MaPT IS NULL
           OR @MaCN IS NULL OR @ThoiGianBatDau IS NULL OR @ThoiGianKetThuc IS NULL
            THROW 50201, N'Thiếu tham số bắt buộc.', 1;

        IF @ThoiGianBatDau >= @ThoiGianKetThuc
            THROW 50202, N'Giờ bắt đầu phải trước giờ kết thúc.', 1;

        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM SOHUU_GOI WITH (UPDLOCK, HOLDLOCK) WHERE MaSoHuuGoi = @MaSoHuuGoi)
            THROW 50203, N'Quyền không tồn tại.', 1;

        SELECT @ChucVuPT = ChucVu
        FROM NHANVIEN WITH (UPDLOCK, HOLDLOCK)
        WHERE MaNhanVien = @MaPT;
        IF @ChucVuPT IS NULL
            THROW 50204, N'Nhân viên không tồn tại.', 1;
        IF @ChucVuPT <> N'PT'
            THROW 50205, N'Nhân viên được chọn không phải PT.', 1;

        IF NOT EXISTS (SELECT 1 FROM CHINHANH WHERE MaCN = @MaCN)
            THROW 50206, N'Chi nhánh không tồn tại.', 1;

        SELECT @Cu_MaSoHuuGoi = MaSoHuuGoi, @Cu_MaPT = MaPT, @Cu_MaCN = MaCN,
               @Cu_BatDau = ThoiGianBatDau, @Cu_KetThuc = ThoiGianKetThuc
        FROM LICHHEN WITH (UPDLOCK, HOLDLOCK)
        WHERE MaLichHen = @MaLichHen;
        IF @@ROWCOUNT > 0
        BEGIN
            IF @Cu_MaSoHuuGoi <> @MaSoHuuGoi OR @Cu_MaPT <> @MaPT OR @Cu_MaCN <> @MaCN
               OR @Cu_BatDau <> @ThoiGianBatDau OR @Cu_KetThuc <> @ThoiGianKetThuc
                THROW 50207, N'MaLichHen đã tồn tại với nội dung khác.', 1;
            COMMIT TRANSACTION;
            SELECT @MaLichHen AS MaLichHen, N'Đã xử lý trước đó' AS KetQua;
            RETURN;
        END;

        SELECT @MaHoiVienSoHuu = h.MaHoiVien,
               @BatDauQuyen    = dk.ThoiDiemBatDau,
               @HetHanQuyen    = dk.ThoiDiemHetHan,
               @SoBuoiCap      = dk.SoBuoiDuocCap
        FROM SOHUU_GOI sg
        JOIN DIEUKIEN_CAPGOI dk ON dk.MaChiTiet = sg.MaChiTiet
        JOIN CHITIET_HOADON  ct ON ct.MaChiTiet = sg.MaChiTiet
        JOIN HOADON          h  ON h.MaHoaDon   = ct.MaHoaDon
        WHERE sg.MaSoHuuGoi = @MaSoHuuGoi;
        IF @@ROWCOUNT = 0
            THROW 50208, N'Không truy được hóa đơn nguồn của quyền.', 1;
        IF @MaHoiVienSoHuu <> @MaHoiVien
            THROW 50209, N'Quyền này không thuộc hội viên yêu cầu đặt lịch.', 1;

        IF @ThoiGianBatDau < @BatDauQuyen OR @ThoiGianKetThuc > @HetHanQuyen
            THROW 50210, N'Buổi hẹn nằm ngoài thời gian hiệu lực của quyền.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM QUYEN_DICHVU q
            JOIN DICHVU d          ON d.MaDV = q.MaDV AND d.LoaiDV = N'PT'
            JOIN CUNGCAP_DICHVU cc ON cc.MaDV = d.MaDV AND cc.MaCN = @MaCN
            WHERE q.MaSoHuuGoi = @MaSoHuuGoi
        )
            THROW 50211, N'Quyền không có dịch vụ PT, hoặc chi nhánh không cung cấp dịch vụ PT.', 1;

        -- LG21: điều kiện lọc khớp đúng filter của UX_LICHHEN_PT_KhungGio để optimizer dùng index đó.
        IF EXISTS (
            SELECT 1 FROM LICHHEN
            WHERE MaPT = @MaPT
              AND TrangThai IN (N'Đã đặt', N'Đã hoàn thành')
              AND ThoiGianBatDau < @ThoiGianKetThuc
              AND @ThoiGianBatDau < ThoiGianKetThuc
        )
            THROW 50212, N'PT đã có lịch trùng khung giờ này.', 1;

        SELECT @SoBuoiDaDung = COUNT(*)
        FROM LICHHEN
        WHERE MaSoHuuGoi = @MaSoHuuGoi
          AND TrangThai IN (N'Đã đặt', N'Đã hoàn thành');
        IF @SoBuoiCap IS NOT NULL AND @SoBuoiDaDung >= @SoBuoiCap
            THROW 50213, N'Quyền đã dùng hết hạn mức buổi PT.', 1;

        INSERT INTO LICHHEN (MaLichHen, MaPT, MaCN, MaSoHuuGoi, ThoiGianBatDau, ThoiGianKetThuc,
                             TrangThai, MocXacNhanKQ, DiemDanhGia, ThoiDiemDanhGia)
        VALUES (@MaLichHen, @MaPT, @MaCN, @MaSoHuuGoi, @ThoiGianBatDau, @ThoiGianKetThuc,
                N'Đã đặt', NULL, NULL, NULL);

        COMMIT TRANSACTION;
        SELECT @MaLichHen AS MaLichHen, N'Đã đặt lịch' AS KetQua;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO


