/* =====================================================================
   KB1_04_proc.sql - KB01 Check-in giờ cao điểm: PROCEDURE
   Check_In v2: cùng chữ ký và nghiệp vụ với bản trong procedures_checkin_datlich.sql, khác ở
   LOCK_TIMEOUT, đổi lỗi unique (2601/2627) thành lỗi nghiệp vụ, tra cứu bằng các index của KB1_04_index.sql.
   Chạy SAU KB1_04_partition.sql và KB1_04_index.sql.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- USE <TenDatabase>;
-- GO

-- ---------------------------------------------------------------------
-- 5. Check_In v2: cùng chữ ký và cùng nghiệp vụ với v1; khác ở
--    - SET LOCK_TIMEOUT: không treo vô hạn khi đông phiên;
--    - lỗi vi phạm unique index (2601/2627) được đổi thành thông báo nghiệp vụ;
--    - mọi tra cứu dùng index ở KB1_04_index.sql; giao dịch giữ ngắn, chỉ một INSERT ghi dữ liệu.
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.Check_In
    @MaCheckIn    BIGINT,
    @MaHoiVien    BIGINT,
    @MaCN         VARCHAR(20),
    @MaDV         VARCHAR(20),
    @MaThietBi    VARCHAR(50),
    @MaSoHuuGoi   BIGINT       = NULL,
    @ThoiGianVao  DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET LOCK_TIMEOUT 5000;

    DECLARE @LoaiDV NVARCHAR(50);
    DECLARE @MaHoiVienCu BIGINT;
    DECLARE @MaSoHuuSpa BIGINT = NULL;

    IF @ThoiGianVao IS NULL SET @ThoiGianVao = CAST(SYSDATETIME() AS DATETIME2(0));

    BEGIN TRY
        IF @MaCheckIn IS NULL OR @MaHoiVien IS NULL OR @MaCN IS NULL
           OR @MaDV IS NULL OR @MaThietBi IS NULL
            THROW 50101, N'Thiếu tham số bắt buộc.', 1;

        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM HOIVIEN WITH (UPDLOCK, HOLDLOCK) WHERE MaHoiVien = @MaHoiVien)
            THROW 50102, N'Hội viên không tồn tại.', 1;

        IF NOT EXISTS (SELECT 1 FROM CHINHANH WHERE MaCN = @MaCN)
            THROW 50103, N'Chi nhánh không tồn tại.', 1;

        SELECT @LoaiDV = LoaiDV FROM DICHVU WHERE MaDV = @MaDV;
        IF @LoaiDV IS NULL
            THROW 50104, N'Dịch vụ không tồn tại.', 1;

        IF NOT EXISTS (SELECT 1 FROM CUNGCAP_DICHVU WHERE MaCN = @MaCN AND MaDV = @MaDV)
            THROW 50105, N'Chi nhánh không cung cấp dịch vụ này.', 1;

        -- LG29: gửi lại cùng sự kiện thì trả kết quả cũ (tra qua PK không phân vùng).
        SELECT @MaHoiVienCu = MaHoiVien
        FROM CHECKIN WITH (UPDLOCK, HOLDLOCK)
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
        IF EXISTS (SELECT 1 FROM CHECKIN WHERE MaHoiVien = @MaHoiVien AND TrangThaiLuot = N'Đang mở')
            THROW 50107, N'Hội viên đang có một lượt check-in chưa đóng.', 1;

        IF @LoaiDV = N'Spa'
        BEGIN
            IF @MaSoHuuGoi IS NULL
                THROW 50108, N'Dịch vụ Spa cần chỉ rõ quyền vé Spa (MaSoHuuGoi).', 1;
            IF NOT EXISTS (SELECT 1 FROM SOHUU_GOI WITH (UPDLOCK, HOLDLOCK) WHERE MaSoHuuGoi = @MaSoHuuGoi)
                THROW 50109, N'Quyền vé Spa không tồn tại.', 1;
            IF EXISTS (SELECT 1 FROM CHECKIN WHERE MaSoHuuSpa = @MaSoHuuGoi)
                THROW 50110, N'Vé Spa này đã được dùng cho một lượt khác.', 1;
            SET @MaSoHuuSpa = @MaSoHuuGoi;
        END;

        -- LG18: chuỗi tra quyền, mỗi bước là một index seek (xem KB1_04_index.sql).
        IF NOT EXISTS (
            SELECT 1
            FROM HOADON          h
            JOIN CHITIET_HOADON  ct ON ct.MaHoaDon   = h.MaHoaDon
            JOIN DIEUKIEN_CAPGOI dk ON dk.MaChiTiet  = ct.MaChiTiet
            JOIN SOHUU_GOI       sg ON sg.MaChiTiet  = ct.MaChiTiet
            JOIN QUYEN_DICHVU    q  ON q.MaSoHuuGoi  = sg.MaSoHuuGoi AND q.MaDV = @MaDV
            JOIN GOIDICHVU       g  ON g.MaGoi       = ct.MaGoi
            WHERE h.MaHoiVien = @MaHoiVien
              AND dk.ThoiDiemBatDau <= @ThoiGianVao
              AND @ThoiGianVao      <  dk.ThoiDiemHetHan
              AND (@MaSoHuuGoi IS NULL OR sg.MaSoHuuGoi = @MaSoHuuGoi)
              AND (@LoaiDV <> N'Spa' OR g.Loai = N'Spa')
        )
            THROW 50111, N'Hội viên không có quyền hợp lệ và còn hiệu lực cho dịch vụ này.', 1;

        INSERT INTO CHECKIN (MaCheckIn, MaHoiVien, MaCN, ThoiGianVao, ThoiGianRa, MaThietBi,
                             TrangThaiLuot, MaNhanVienXuLy, ThoiDiemXuLyThuCong, MaSoHuuSpa)
        VALUES (@MaCheckIn, @MaHoiVien, @MaCN, @ThoiGianVao, NULL, @MaThietBi,
                N'Đang mở', NULL, NULL, @MaSoHuuSpa);

        COMMIT TRANSACTION;
        SELECT @MaCheckIn AS MaCheckIn, @MaCN AS MaCN, N'Đã ghi nhận' AS KetQua;
    END TRY
    BEGIN CATCH
        DECLARE @en INT = ERROR_NUMBER();
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        IF @en IN (2601, 2627)
            THROW 50120, N'Xung đột dữ liệu duy nhất: hội viên đã có lượt đang mở hoặc vé Spa đã dùng.', 1;
        THROW;
    END CATCH;
END;
GO

