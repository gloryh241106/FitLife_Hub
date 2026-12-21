USE CSDLNC_FITLIFE_HUB;
GO
/* P3.01, P3.03 - KB01 (check-in giờ cao điểm) và KB09 (một hội viên gửi hai lần check-in). Người làm: Trung. Chỉnh theo quy ước nhóm: Hoàng.
   usp_KB01_Base: kiểm tra rồi ghi, không giao dịch, không khóa.
   usp_KB01_Opt : cùng nghiệp vụ và mã lỗi; một giao dịch, khóa dòng hội viên, chờ khóa tối đa 5 giây, đổi lỗi UNIQUE thành lỗi nghiệp vụ.
   usp_KB09_Base, usp_KB09_Opt gọi lại hai thủ tục trên: cùng một chức năng check-in, chỉ khác tình huống thử.
   Tốc độ của KB01 đến từ KB01_03_index.sql, nên Base phải đo TRƯỚC khi chạy file đó. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB01_Base
    @MaCheckIn    BIGINT,
    @MaHoiVien    BIGINT,
    @MaCN         VARCHAR(20),
    @MaDV         VARCHAR(20),
    @MaThietBi    VARCHAR(50),
    @MaSoHuuGoi   BIGINT       = NULL,
    @ThoiGianVao  DATETIME2(0) = NULL,
    @DoTreMs      INT          = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TenDV NVARCHAR(150);
    DECLARE @MaHoiVienCu BIGINT;
    DECLARE @MaSoHuuSpa BIGINT = NULL;

    IF @ThoiGianVao IS NULL SET @ThoiGianVao = CAST(SYSDATETIME() AS DATETIME2(0));

    IF @MaCheckIn IS NULL OR @MaHoiVien IS NULL OR @MaCN IS NULL
       OR @MaDV IS NULL OR @MaThietBi IS NULL
        THROW 50101, N'Thiếu tham số bắt buộc.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHoiVien = @MaHoiVien)
        THROW 50102, N'Hội viên không tồn tại.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCN)
        THROW 50103, N'Chi nhánh không tồn tại.', 1;

    SELECT @TenDV = TenDV FROM dbo.DICHVU WHERE MaDV = @MaDV;
    IF @TenDV IS NULL
        THROW 50104, N'Dịch vụ không tồn tại.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.CUNGCAP_DICHVU WHERE MaCN = @MaCN AND MaDV = @MaDV)
        THROW 50105, N'Chi nhánh không cung cấp dịch vụ này.', 1;

    -- LG29: gửi lại cùng sự kiện thì trả kết quả cũ (tra qua khóa chính).
    SELECT @MaHoiVienCu = MaHoiVien
    FROM dbo.CHECKIN
    WHERE MaCheckIn = @MaCheckIn AND MaCN = @MaCN;
    IF @@ROWCOUNT > 0
    BEGIN
        IF @MaHoiVienCu <> @MaHoiVien
            THROW 50106, N'MaCheckIn đã được dùng cho hội viên khác tại chi nhánh này.', 1;
        SELECT @MaCheckIn AS MaCheckIn, @MaCN AS MaCN, N'Đã xử lý trước đó' AS KetQua;
        RETURN;
    END;

    -- LG26: kiểm tra rồi mới ghi, giữa hai bước không có gì chặn phiên khác (lỗi của KB09).
    IF EXISTS (SELECT 1 FROM dbo.CHECKIN WHERE MaHoiVien = @MaHoiVien AND TrangThaiLuot = N'Đang mở')
        THROW 50107, N'Hội viên đang có một lượt check-in chưa đóng.', 1;

    IF @TenDV = N'Spa'
    BEGIN
        IF @MaSoHuuGoi IS NULL
            THROW 50108, N'Dịch vụ Spa cần chỉ rõ quyền vé Spa (MaSoHuuGoi).', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.SOHUU_GOI WHERE MaSoHuuGoi = @MaSoHuuGoi)
            THROW 50109, N'Quyền vé Spa không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CHECKIN WHERE MaSoHuuSpa = @MaSoHuuGoi)
            THROW 50110, N'Vé Spa này đã được dùng cho một lượt khác.', 1;
        SET @MaSoHuuSpa = @MaSoHuuGoi;
    END;

    -- LG18: chuỗi tra quyền từ hóa đơn của hội viên tới dịch vụ yêu cầu.
    IF NOT EXISTS (
        SELECT 1
        FROM dbo.HOADON          h
        JOIN dbo.CHITIET_HOADON  ct ON ct.MaHoaDon   = h.MaHoaDon
        JOIN dbo.DIEUKIEN_CAPGOI dk ON dk.MaChiTiet  = ct.MaChiTiet
        JOIN dbo.SOHUU_GOI       sg ON sg.MaChiTiet  = ct.MaChiTiet
        JOIN dbo.QUYEN_DICHVU    q  ON q.MaSoHuuGoi  = sg.MaSoHuuGoi AND q.MaDV = @MaDV
        JOIN dbo.GOIDICHVU       g  ON g.MaGoi       = ct.MaGoi
        WHERE h.MaHoiVien = @MaHoiVien
          AND dk.ThoiDiemBatDau <= @ThoiGianVao
          AND @ThoiGianVao      <  dk.ThoiDiemHetHan
          AND (@MaSoHuuGoi IS NULL OR sg.MaSoHuuGoi = @MaSoHuuGoi)
          AND (@TenDV <> N'Spa' OR g.Loai = N'Spa')
    )
        THROW 50111, N'Hội viên không có quyền hợp lệ và còn hiệu lực cho dịch vụ này.', 1;

    -- Chỉ dùng khi kiểm thử: kéo dài khoảng giữa kiểm tra và ghi.
    IF @DoTreMs > 0
    BEGIN
        DECLARE @Cho VARCHAR(12) = CONVERT(VARCHAR(12), DATEADD(MILLISECOND, @DoTreMs, CAST('00:00:00' AS TIME(3))));
        WAITFOR DELAY @Cho;
    END;

    INSERT INTO dbo.CHECKIN (MaCheckIn, MaHoiVien, MaCN, ThoiGianVao, ThoiGianRa, MaThietBi,
                         TrangThaiLuot, MaNhanVienXuLy, ThoiDiemXuLyThuCong, MaSoHuuSpa)
    VALUES (@MaCheckIn, @MaHoiVien, @MaCN, @ThoiGianVao, NULL, @MaThietBi,
            N'Đang mở', NULL, NULL, @MaSoHuuSpa);

    SELECT @MaCheckIn AS MaCheckIn, @MaCN AS MaCN, N'Đã ghi nhận' AS KetQua;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB01_Opt
    @MaCheckIn    BIGINT,
    @MaHoiVien    BIGINT,
    @MaCN         VARCHAR(20),
    @MaDV         VARCHAR(20),
    @MaThietBi    VARCHAR(50),
    @MaSoHuuGoi   BIGINT       = NULL,
    @ThoiGianVao  DATETIME2(0) = NULL,
    @DoTreMs      INT          = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET LOCK_TIMEOUT 5000;

    DECLARE @TenDV NVARCHAR(150);
    DECLARE @MaHoiVienCu BIGINT;
    DECLARE @MaSoHuuSpa BIGINT = NULL;

    -- Dùng biến cục bộ: máy quét thường không gửi giờ, nếu tra thẳng theo @ThoiGianVao thì kế hoạch
    -- được lập cho giá trị NULL và chậm khi hội viên không có quyền.
    DECLARE @LucVao DATETIME2(0) = ISNULL(@ThoiGianVao, SYSDATETIME());

    BEGIN TRY
        IF @MaCheckIn IS NULL OR @MaHoiVien IS NULL OR @MaCN IS NULL
           OR @MaDV IS NULL OR @MaThietBi IS NULL
            THROW 50101, N'Thiếu tham số bắt buộc.', 1;

        BEGIN TRANSACTION;

        -- KB09: giữ khóa dòng hội viên tới hết giao dịch để hai yêu cầu cùng hội viên xử lý lần lượt.
        IF NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN WITH (UPDLOCK, HOLDLOCK) WHERE MaHoiVien = @MaHoiVien)
            THROW 50102, N'Hội viên không tồn tại.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCN)
            THROW 50103, N'Chi nhánh không tồn tại.', 1;

        SELECT @TenDV = TenDV FROM dbo.DICHVU WHERE MaDV = @MaDV;
        IF @TenDV IS NULL
            THROW 50104, N'Dịch vụ không tồn tại.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.CUNGCAP_DICHVU WHERE MaCN = @MaCN AND MaDV = @MaDV)
            THROW 50105, N'Chi nhánh không cung cấp dịch vụ này.', 1;

        -- LG29: gửi lại cùng sự kiện thì trả kết quả cũ (tra qua khóa chính).
        SELECT @MaHoiVienCu = MaHoiVien
        FROM dbo.CHECKIN
        WHERE MaCheckIn = @MaCheckIn AND MaCN = @MaCN;
        IF @@ROWCOUNT > 0
        BEGIN
            IF @MaHoiVienCu <> @MaHoiVien
                THROW 50106, N'MaCheckIn đã được dùng cho hội viên khác tại chi nhánh này.', 1;
            COMMIT TRANSACTION;
            SELECT @MaCheckIn AS MaCheckIn, @MaCN AS MaCN, N'Đã xử lý trước đó' AS KetQua;
            RETURN;
        END;

        -- LG26: dùng UX_CHECKIN_DangMo (chỉ chứa các lượt đang mở nên rất nhỏ).
        IF EXISTS (SELECT 1 FROM dbo.CHECKIN WHERE MaHoiVien = @MaHoiVien AND TrangThaiLuot = N'Đang mở')
            THROW 50107, N'Hội viên đang có một lượt check-in chưa đóng.', 1;

        IF @TenDV = N'Spa'
        BEGIN
            IF @MaSoHuuGoi IS NULL
                THROW 50108, N'Dịch vụ Spa cần chỉ rõ quyền vé Spa (MaSoHuuGoi).', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.SOHUU_GOI WITH (UPDLOCK, HOLDLOCK) WHERE MaSoHuuGoi = @MaSoHuuGoi)
                THROW 50109, N'Quyền vé Spa không tồn tại.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CHECKIN WHERE MaSoHuuSpa = @MaSoHuuGoi)
                THROW 50110, N'Vé Spa này đã được dùng cho một lượt khác.', 1;
            SET @MaSoHuuSpa = @MaSoHuuGoi;
        END;

        -- LG18: chuỗi tra quyền từ hóa đơn của hội viên tới dịch vụ yêu cầu.
        IF NOT EXISTS (
            SELECT 1
            FROM dbo.HOADON          h
            JOIN dbo.CHITIET_HOADON  ct ON ct.MaHoaDon   = h.MaHoaDon
            JOIN dbo.DIEUKIEN_CAPGOI dk ON dk.MaChiTiet  = ct.MaChiTiet
            JOIN dbo.SOHUU_GOI       sg ON sg.MaChiTiet  = ct.MaChiTiet
            JOIN dbo.QUYEN_DICHVU    q  ON q.MaSoHuuGoi  = sg.MaSoHuuGoi AND q.MaDV = @MaDV
            JOIN dbo.GOIDICHVU       g  ON g.MaGoi       = ct.MaGoi
            WHERE h.MaHoiVien = @MaHoiVien
              AND dk.ThoiDiemBatDau <= @LucVao
              AND @LucVao      <  dk.ThoiDiemHetHan
              AND (@MaSoHuuGoi IS NULL OR sg.MaSoHuuGoi = @MaSoHuuGoi)
              AND (@TenDV <> N'Spa' OR g.Loai = N'Spa')
        )
            THROW 50111, N'Hội viên không có quyền hợp lệ và còn hiệu lực cho dịch vụ này.', 1;

        -- Chỉ dùng khi kiểm thử: kéo dài khoảng giữa kiểm tra và ghi.
        IF @DoTreMs > 0
        BEGIN
            DECLARE @Cho VARCHAR(12) = CONVERT(VARCHAR(12), DATEADD(MILLISECOND, @DoTreMs, CAST('00:00:00' AS TIME(3))));
            WAITFOR DELAY @Cho;
        END;

        INSERT INTO dbo.CHECKIN (MaCheckIn, MaHoiVien, MaCN, ThoiGianVao, ThoiGianRa, MaThietBi,
                             TrangThaiLuot, MaNhanVienXuLy, ThoiDiemXuLyThuCong, MaSoHuuSpa)
        VALUES (@MaCheckIn, @MaHoiVien, @MaCN, @LucVao, NULL, @MaThietBi,
                N'Đang mở', NULL, NULL, @MaSoHuuSpa);

        COMMIT TRANSACTION;
        SELECT @MaCheckIn AS MaCheckIn, @MaCN AS MaCN, N'Đã ghi nhận' AS KetQua;
    END TRY
    BEGIN CATCH
        DECLARE @en INT = ERROR_NUMBER();
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        IF @en = 2627   -- PK_CHECKIN: phiên khác vừa dùng mã này
            THROW 50106, N'MaCheckIn đã được dùng cho hội viên khác tại chi nhánh này.', 1;
        IF @en = 2601   -- UX_CHECKIN_DangMo hoặc UX_CHECKIN_VeSpa
            THROW 50120, N'Xung đột dữ liệu duy nhất: hội viên đã có lượt đang mở hoặc vé Spa đã dùng.', 1;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB09_Base
    @MaCheckIn BIGINT, @MaHoiVien BIGINT, @MaCN VARCHAR(20), @MaDV VARCHAR(20), @MaThietBi VARCHAR(50),
    @MaSoHuuGoi BIGINT = NULL, @ThoiGianVao DATETIME2(0) = NULL, @DoTreMs INT = 0
AS
    EXEC dbo.usp_KB01_Base @MaCheckIn, @MaHoiVien, @MaCN, @MaDV, @MaThietBi, @MaSoHuuGoi, @ThoiGianVao, @DoTreMs;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB09_Opt
    @MaCheckIn BIGINT, @MaHoiVien BIGINT, @MaCN VARCHAR(20), @MaDV VARCHAR(20), @MaThietBi VARCHAR(50),
    @MaSoHuuGoi BIGINT = NULL, @ThoiGianVao DATETIME2(0) = NULL, @DoTreMs INT = 0
AS
    EXEC dbo.usp_KB01_Opt @MaCheckIn, @MaHoiVien, @MaCN, @MaDV, @MaThietBi, @MaSoHuuGoi, @ThoiGianVao, @DoTreMs;
GO
