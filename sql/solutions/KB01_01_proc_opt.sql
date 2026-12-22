/* =====================================================================
   KB01_0_proc_base_opt.sql - KB01 Check-in giờ cao điểm: bản TỐI ƯU
   usp_KB01_Opt = usp_KB01_Base (KB01_0_proc_base.sql) cộng thêm:
     1) SET LOCK_TIMEOUT 5000: chờ khóa tối đa 5 giây rồi báo lỗi 1222, không treo vô hạn khi đông phiên;
     2) bắt lỗi trùng 2601/2627 (vi phạm UX_CHECKIN_DangMo hoặc UX_CHECKIN_VeSpa) và đổi thành lỗi nghiệp vụ 50120.
   Phát huy tối đa khi đã chạy KB1_04_partition.sql và KB1_04_index.sql.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- USE <TenDatabase>;
-- GO

CREATE OR ALTER PROCEDURE dbo.usp_KB01_Opt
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

    DECLARE @TenDV NVARCHAR(150);
    DECLARE @MaHoiVienCu BIGINT;
    DECLARE @MaSoHuuSpa BIGINT = NULL;

    IF @ThoiGianVao IS NULL SET @ThoiGianVao = CAST(SYSDATETIME() AS DATETIME2(0));

    BEGIN TRY
        IF @MaCheckIn IS NULL OR @MaHoiVien IS NULL OR @MaCN IS NULL
           OR @MaDV IS NULL OR @MaThietBi IS NULL
            THROW 50101, N'Thiếu tham số bắt buộc.', 1;

        BEGIN TRANSACTION;

        -- Khóa dòng hội viên: mọi thao tác check-in của cùng hội viên chạy tuần tự (LG26).
        IF NOT EXISTS (SELECT 1 FROM HOIVIEN WITH (UPDLOCK, HOLDLOCK) WHERE MaHoiVien = @MaHoiVien)
            THROW 50102, N'Hội viên không tồn tại.', 1;

        IF NOT EXISTS (SELECT 1 FROM CHINHANH WHERE MaCN = @MaCN)
            THROW 50103, N'Chi nhánh không tồn tại.', 1;

        SELECT @TenDV = TenDV FROM DICHVU WHERE MaDV = @MaDV;
        IF @TenDV IS NULL
            THROW 50104, N'Dịch vụ không tồn tại.', 1;

        -- LG18: (chi nhánh, dịch vụ) phải có trong CUNGCAP_DICHVU.
        IF NOT EXISTS (SELECT 1 FROM CUNGCAP_DICHVU WHERE MaCN = @MaCN AND MaDV = @MaDV)
            THROW 50105, N'Chi nhánh không cung cấp dịch vụ này.', 1;

        -- LG29: gửi lại cùng sự kiện thì trả kết quả cũ, không tác động lần hai.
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

        -- LG26: mỗi hội viên chỉ có một lượt đang mở trên toàn hệ thống
        -- (nhanh hơn khi đã có UX_CHECKIN_DangMo trong KB1_04_index.sql).
        IF EXISTS (SELECT 1 FROM CHECKIN WHERE MaHoiVien = @MaHoiVien AND TrangThaiLuot = N'Đang mở')
            THROW 50107, N'Hội viên đang có một lượt check-in chưa đóng.', 1;

        -- LG28: vé Spa chỉ tiêu thụ một lượt.
        IF @TenDV = N'Spa'
        BEGIN
            IF @MaSoHuuGoi IS NULL
                THROW 50108, N'Dịch vụ Spa cần chỉ rõ quyền vé Spa (MaSoHuuGoi).', 1;
            IF NOT EXISTS (SELECT 1 FROM SOHUU_GOI WITH (UPDLOCK, HOLDLOCK) WHERE MaSoHuuGoi = @MaSoHuuGoi)
                THROW 50109, N'Quyền vé Spa không tồn tại.', 1;
            IF EXISTS (SELECT 1 FROM CHECKIN WHERE MaSoHuuSpa = @MaSoHuuGoi)
                THROW 50110, N'Vé Spa này đã được dùng cho một lượt khác.', 1;
            SET @MaSoHuuSpa = @MaSoHuuGoi;
        END;

        -- LG18: quyền thuộc hội viên, có dịch vụ D, còn hiệu lực tại thời điểm vào
        -- (nhanh hơn khi đã có các index trong KB1_04_index.sql).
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
              AND (@TenDV <> N'Spa' OR g.Loai = N'Spa')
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
