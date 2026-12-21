USE CSDLNC_FITLIFE_HUB;
GO
/* P3.02 - KB02: hai hội viên đặt cùng một PT, cùng khung giờ. Người làm: Trung. Chỉnh theo quy ước nhóm: Hoàng.
   usp_KB02_Base: kiểm tra rồi ghi, không giao dịch, không khóa, nên hai phiên có thể cùng ghi hai lịch giao nhau (vi phạm LG21).
   usp_KB02_Opt : cùng nghiệp vụ và mã lỗi; một giao dịch, UPDLOCK + HOLDLOCK trên dòng quyền và dòng PT, chờ khóa tối đa 5 giây.
   Khóa chỉ có tác dụng với lịch đi qua thủ tục này. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB02_Base
    @MaLichHen        BIGINT,
    @MaHoiVien        BIGINT,
    @MaSoHuuGoi       BIGINT,
    @MaPT             VARCHAR(20),
    @MaCN             VARCHAR(20),
    @ThoiGianBatDau   DATETIME2(0),
    @ThoiGianKetThuc  DATETIME2(0),
    @DoTreMs          INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;   -- lỗi ghi phải dừng thủ tục, không báo thành công nhầm

    DECLARE @MaHoiVienSoHuu BIGINT, @BatDauQuyen DATETIME2(0), @HetHanQuyen DATETIME2(0);
    DECLARE @SoBuoiCap INT, @SoBuoiDaDung INT;
    DECLARE @ChucVuPT NVARCHAR(30);
    DECLARE @Cu_MaSoHuuGoi BIGINT, @Cu_MaPT VARCHAR(20), @Cu_MaCN VARCHAR(20);
    DECLARE @Cu_BatDau DATETIME2(0), @Cu_KetThuc DATETIME2(0);

    IF @MaLichHen IS NULL OR @MaHoiVien IS NULL OR @MaSoHuuGoi IS NULL OR @MaPT IS NULL
       OR @MaCN IS NULL OR @ThoiGianBatDau IS NULL OR @ThoiGianKetThuc IS NULL
        THROW 50201, N'Thiếu tham số bắt buộc.', 1;

    IF @ThoiGianBatDau >= @ThoiGianKetThuc
        THROW 50202, N'Giờ bắt đầu phải trước giờ kết thúc.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.SOHUU_GOI WHERE MaSoHuuGoi = @MaSoHuuGoi)
        THROW 50203, N'Quyền không tồn tại.', 1;

    SELECT @ChucVuPT = ChucVu FROM dbo.NHANVIEN WHERE MaNhanVien = @MaPT;
    IF @ChucVuPT IS NULL
        THROW 50204, N'Nhân viên không tồn tại.', 1;
    IF @ChucVuPT <> N'PT'
        THROW 50205, N'Nhân viên được chọn không phải PT.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCN)
        THROW 50206, N'Chi nhánh không tồn tại.', 1;

    -- Gửi lại cùng yêu cầu thì không đặt thêm.
    SELECT @Cu_MaSoHuuGoi = MaSoHuuGoi, @Cu_MaPT = MaPT, @Cu_MaCN = MaCN,
           @Cu_BatDau = ThoiGianBatDau, @Cu_KetThuc = ThoiGianKetThuc
    FROM dbo.LICHHEN
    WHERE MaLichHen = @MaLichHen;
    IF @@ROWCOUNT > 0
    BEGIN
        IF @Cu_MaSoHuuGoi <> @MaSoHuuGoi OR @Cu_MaPT <> @MaPT OR @Cu_MaCN <> @MaCN
           OR @Cu_BatDau <> @ThoiGianBatDau OR @Cu_KetThuc <> @ThoiGianKetThuc
            THROW 50207, N'MaLichHen đã tồn tại với nội dung khác.', 1;
        SELECT @MaLichHen AS MaLichHen, N'Đã xử lý trước đó' AS KetQua;
        RETURN;
    END;

    -- LG19: hội viên yêu cầu phải là chủ quyền; lấy hiệu lực và hạn mức của quyền.
    SELECT @MaHoiVienSoHuu = h.MaHoiVien,
           @BatDauQuyen    = dk.ThoiDiemBatDau,
           @HetHanQuyen    = dk.ThoiDiemHetHan,
           @SoBuoiCap      = dk.SoBuoiDuocCap
    FROM dbo.SOHUU_GOI sg
    JOIN dbo.DIEUKIEN_CAPGOI dk ON dk.MaChiTiet = sg.MaChiTiet
    JOIN dbo.CHITIET_HOADON  ct ON ct.MaChiTiet = sg.MaChiTiet
    JOIN dbo.HOADON          h  ON h.MaHoaDon   = ct.MaHoaDon
    WHERE sg.MaSoHuuGoi = @MaSoHuuGoi;
    IF @@ROWCOUNT = 0
        THROW 50208, N'Không truy được hóa đơn nguồn của quyền.', 1;
    IF @MaHoiVienSoHuu <> @MaHoiVien
        THROW 50209, N'Quyền này không thuộc hội viên yêu cầu đặt lịch.', 1;

    -- LG20: toàn bộ buổi nằm trong hiệu lực quyền.
    IF @ThoiGianBatDau < @BatDauQuyen OR @ThoiGianKetThuc > @HetHanQuyen
        THROW 50210, N'Buổi hẹn nằm ngoài thời gian hiệu lực của quyền.', 1;

    -- LG18/LG20: quyền có dịch vụ PT và chi nhánh cung cấp dịch vụ PT đó.
    IF NOT EXISTS (
        SELECT 1
        FROM dbo.QUYEN_DICHVU q
        JOIN dbo.DICHVU d          ON d.MaDV = q.MaDV AND d.TenDV = N'PT 1-1'
        JOIN dbo.CUNGCAP_DICHVU cc ON cc.MaDV = d.MaDV AND cc.MaCN = @MaCN
        WHERE q.MaSoHuuGoi = @MaSoHuuGoi
    )
        THROW 50211, N'Quyền không có dịch vụ PT, hoặc chi nhánh không cung cấp dịch vụ PT.', 1;

    -- LG21: PT không trùng giờ (kiểm tra, rồi ghi ở bước sau: giữa hai bước này không có gì chặn phiên khác).
    IF EXISTS (
        SELECT 1 FROM dbo.LICHHEN
        WHERE MaPT = @MaPT
          AND TrangThai IN (N'Đã đặt', N'Đã hoàn thành')
          AND ThoiGianBatDau < @ThoiGianKetThuc
          AND @ThoiGianBatDau < ThoiGianKetThuc
    )
        THROW 50212, N'PT đã có lịch trùng khung giờ này.', 1;

    -- LG22: số buổi chưa vượt hạn mức (cùng kiểu "đếm rồi ghi", không khóa).
    SELECT @SoBuoiDaDung = COUNT(*)
    FROM dbo.LICHHEN
    WHERE MaSoHuuGoi = @MaSoHuuGoi
      AND TrangThai IN (N'Đã đặt', N'Đã hoàn thành');
    IF @SoBuoiCap IS NOT NULL AND @SoBuoiDaDung >= @SoBuoiCap
        THROW 50213, N'Quyền đã dùng hết hạn mức buổi PT.', 1;

    -- Chỉ dùng khi kiểm thử: kéo dài khoảng giữa kiểm tra và ghi.
    IF @DoTreMs > 0
    BEGIN
        DECLARE @Cho VARCHAR(12) = CONVERT(VARCHAR(12), DATEADD(MILLISECOND, @DoTreMs, CAST('00:00:00' AS TIME(3))));
        WAITFOR DELAY @Cho;
    END;

    -- LG23: lịch mới luôn ở trạng thái Đã đặt.
    INSERT INTO dbo.LICHHEN (MaLichHen, MaPT, MaCN, MaSoHuuGoi, ThoiGianBatDau, ThoiGianKetThuc,
                         TrangThai, MocXacNhanKQ, DiemDanhGia, ThoiDiemDanhGia)
    VALUES (@MaLichHen, @MaPT, @MaCN, @MaSoHuuGoi, @ThoiGianBatDau, @ThoiGianKetThuc,
            N'Đã đặt', NULL, NULL, NULL);

    SELECT @MaLichHen AS MaLichHen, N'Đã đặt lịch' AS KetQua;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB02_Opt
    @MaLichHen        BIGINT,
    @MaHoiVien        BIGINT,
    @MaSoHuuGoi       BIGINT,
    @MaPT             VARCHAR(20),
    @MaCN             VARCHAR(20),
    @ThoiGianBatDau   DATETIME2(0),
    @ThoiGianKetThuc  DATETIME2(0),
    @DoTreMs          INT = 0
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

        -- Khóa quyền rồi khóa PT, luôn theo thứ tự này để tránh khóa chết; mọi lần đặt cùng PT phải chờ nhau.
        IF NOT EXISTS (SELECT 1 FROM dbo.SOHUU_GOI WITH (UPDLOCK, HOLDLOCK) WHERE MaSoHuuGoi = @MaSoHuuGoi)
            THROW 50203, N'Quyền không tồn tại.', 1;

        SELECT @ChucVuPT = ChucVu
        FROM dbo.NHANVIEN WITH (UPDLOCK, HOLDLOCK)
        WHERE MaNhanVien = @MaPT;
        IF @ChucVuPT IS NULL
            THROW 50204, N'Nhân viên không tồn tại.', 1;
        IF @ChucVuPT <> N'PT'
            THROW 50205, N'Nhân viên được chọn không phải PT.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCN)
            THROW 50206, N'Chi nhánh không tồn tại.', 1;

        SELECT @Cu_MaSoHuuGoi = MaSoHuuGoi, @Cu_MaPT = MaPT, @Cu_MaCN = MaCN,
               @Cu_BatDau = ThoiGianBatDau, @Cu_KetThuc = ThoiGianKetThuc
        FROM dbo.LICHHEN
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
        FROM dbo.SOHUU_GOI sg
        JOIN dbo.DIEUKIEN_CAPGOI dk ON dk.MaChiTiet = sg.MaChiTiet
        JOIN dbo.CHITIET_HOADON  ct ON ct.MaChiTiet = sg.MaChiTiet
        JOIN dbo.HOADON          h  ON h.MaHoaDon   = ct.MaHoaDon
        WHERE sg.MaSoHuuGoi = @MaSoHuuGoi;
        IF @@ROWCOUNT = 0
            THROW 50208, N'Không truy được hóa đơn nguồn của quyền.', 1;
        IF @MaHoiVienSoHuu <> @MaHoiVien
            THROW 50209, N'Quyền này không thuộc hội viên yêu cầu đặt lịch.', 1;

        IF @ThoiGianBatDau < @BatDauQuyen OR @ThoiGianKetThuc > @HetHanQuyen
            THROW 50210, N'Buổi hẹn nằm ngoài thời gian hiệu lực của quyền.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.QUYEN_DICHVU q
            JOIN dbo.DICHVU d          ON d.MaDV = q.MaDV AND d.TenDV = N'PT 1-1'
            JOIN dbo.CUNGCAP_DICHVU cc ON cc.MaDV = d.MaDV AND cc.MaCN = @MaCN
            WHERE q.MaSoHuuGoi = @MaSoHuuGoi
        )
            THROW 50211, N'Quyền không có dịch vụ PT, hoặc chi nhánh không cung cấp dịch vụ PT.', 1;

        -- LG21: điều kiện lọc khớp đúng filter của UX_LICHHEN_MaPT_ThoiGianBatDau để optimizer dùng index đó.
        IF EXISTS (
            SELECT 1 FROM dbo.LICHHEN
            WHERE MaPT = @MaPT
              AND TrangThai IN (N'Đã đặt', N'Đã hoàn thành')
              AND ThoiGianBatDau < @ThoiGianKetThuc
              AND @ThoiGianBatDau < ThoiGianKetThuc
        )
            THROW 50212, N'PT đã có lịch trùng khung giờ này.', 1;

        SELECT @SoBuoiDaDung = COUNT(*)
        FROM dbo.LICHHEN
        WHERE MaSoHuuGoi = @MaSoHuuGoi
          AND TrangThai IN (N'Đã đặt', N'Đã hoàn thành');
        IF @SoBuoiCap IS NOT NULL AND @SoBuoiDaDung >= @SoBuoiCap
            THROW 50213, N'Quyền đã dùng hết hạn mức buổi PT.', 1;

        -- Chỉ dùng khi kiểm thử: kéo dài khoảng giữa kiểm tra và ghi.
        IF @DoTreMs > 0
        BEGIN
            DECLARE @Cho VARCHAR(12) = CONVERT(VARCHAR(12), DATEADD(MILLISECOND, @DoTreMs, CAST('00:00:00' AS TIME(3))));
            WAITFOR DELAY @Cho;
        END;

        INSERT INTO dbo.LICHHEN (MaLichHen, MaPT, MaCN, MaSoHuuGoi, ThoiGianBatDau, ThoiGianKetThuc,
                             TrangThai, MocXacNhanKQ, DiemDanhGia, ThoiDiemDanhGia)
        VALUES (@MaLichHen, @MaPT, @MaCN, @MaSoHuuGoi, @ThoiGianBatDau, @ThoiGianKetThuc,
                N'Đã đặt', NULL, NULL, NULL);

        COMMIT TRANSACTION;
        SELECT @MaLichHen AS MaLichHen, N'Đã đặt lịch' AS KetQua;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() = 2601   -- UX_LICHHEN_MaPT_ThoiGianBatDau
            THROW 50212, N'PT đã có lịch trùng khung giờ này.', 1;
        IF ERROR_NUMBER() = 2627   -- PK_LICHHEN: phiên khác vừa dùng mã này
            THROW 50207, N'MaLichHen đã tồn tại với nội dung khác.', 1;
        THROW;
    END CATCH;
END;
GO
