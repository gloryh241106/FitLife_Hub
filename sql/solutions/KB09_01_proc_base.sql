/* =====================================================================
   KB09_0_proc_base.sql - KB09: check-in HAI LẦN LIÊN TIẾP cùng một hội viên: bản BASELINE
   usp_KB09_Base: "kiểm tra rồi ghi", KHÔNG khóa (bỏ UPDLOCK/HOLDLOCK), KHÔNG giao dịch tường minh,
   cùng bộ kiểm tra và mã lỗi với usp_KB01_Base. Thêm @TreMs (như KB02): chờ giữa bước kiểm tra
   và bước ghi để hai lần check-in cùng qua kiểm tra "chưa có lượt đang mở" và cùng ghi được.
   Lỗi khi ghi được ném lại, không bao giờ trả "Đã ghi nhận" khi INSERT thất bại.

   Cách thấy lỗi "hai lượt đang mở":
     1) Bỏ chỉ mục chặn ở tầng CSDL (nếu đã chạy KB1_04_index.sql):
          DROP INDEX UX_CHECKIN_DangMo ON dbo.CHECKIN;
        Nếu giữ chỉ mục, lần ghi thứ hai báo lỗi 2601 thay vì tạo lượt thứ hai.
     2) Mở hai cửa sổ, cùng @MaHoiVien (chưa có lượt đang mở), hai @MaCheckIn khác nhau, @TreMs = 150,
        bấm chạy gần như cùng lúc.
     3) Kiểm tra: hội viên có nhiều hơn một lượt đang mở là vi phạm LG26:
          SELECT MaHoiVien, COUNT(*) AS SoLuotMo FROM dbo.CHECKIN
          WHERE TrangThaiLuot = N'Đang mở' GROUP BY MaHoiVien HAVING COUNT(*) > 1;
     Trước khi dựng lại UX_CHECKIN_DangMo phải đóng hoặc xóa các lượt đang mở dư.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- USE <TenDatabase>;
-- GO

CREATE OR ALTER PROCEDURE dbo.usp_KB09_Base
    @MaCheckIn    BIGINT,
    @MaHoiVien    BIGINT,
    @MaCN         VARCHAR(20),
    @MaDV         VARCHAR(20),
    @MaThietBi    VARCHAR(50),
    @MaSoHuuGoi   BIGINT       = NULL,
    @ThoiGianVao  DATETIME2(0) = NULL,
    @TreMs        INT          = 0      -- chỉ dùng khi thử nghiệm; 0 = không chờ
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @TenDV NVARCHAR(150);
    DECLARE @MaHoiVienCu BIGINT;
    DECLARE @MaSoHuuSpa BIGINT = NULL;

    IF @ThoiGianVao IS NULL SET @ThoiGianVao = CAST(SYSDATETIME() AS DATETIME2(0));

    IF @MaCheckIn IS NULL OR @MaHoiVien IS NULL OR @MaCN IS NULL
       OR @MaDV IS NULL OR @MaThietBi IS NULL
        THROW 50101, N'Thiếu tham số bắt buộc.', 1;

    IF NOT EXISTS (SELECT 1 FROM HOIVIEN WHERE MaHoiVien = @MaHoiVien)
        THROW 50102, N'Hội viên không tồn tại.', 1;

    IF NOT EXISTS (SELECT 1 FROM CHINHANH WHERE MaCN = @MaCN)
        THROW 50103, N'Chi nhánh không tồn tại.', 1;

    SELECT @TenDV = TenDV FROM DICHVU WHERE MaDV = @MaDV;
    IF @TenDV IS NULL
        THROW 50104, N'Dịch vụ không tồn tại.', 1;

    IF NOT EXISTS (SELECT 1 FROM CUNGCAP_DICHVU WHERE MaCN = @MaCN AND MaDV = @MaDV)
        THROW 50105, N'Chi nhánh không cung cấp dịch vụ này.', 1;

    -- LG29: gửi lại cùng sự kiện thì trả kết quả cũ.
    SELECT @MaHoiVienCu = MaHoiVien
    FROM CHECKIN
    WHERE MaCheckIn = @MaCheckIn AND MaCN = @MaCN;
    IF @@ROWCOUNT > 0
    BEGIN
        IF @MaHoiVienCu <> @MaHoiVien
            THROW 50106, N'MaCheckIn đã được dùng cho hội viên khác tại chi nhánh này.', 1;
        SELECT @MaCheckIn AS MaCheckIn, @MaCN AS MaCN, N'Đã xử lý trước đó' AS KetQua;
        RETURN;
    END;

    -- LG26: kiểm tra lượt đang mở (rồi ghi ở bước sau: giữa hai bước không có gì chặn phiên khác).
    IF EXISTS (SELECT 1 FROM CHECKIN WHERE MaHoiVien = @MaHoiVien AND TrangThaiLuot = N'Đang mở')
        THROW 50107, N'Hội viên đang có một lượt check-in chưa đóng.', 1;

    -- LG28: vé Spa chỉ tiêu thụ một lượt.
    IF @TenDV = N'Spa'
    BEGIN
        IF @MaSoHuuGoi IS NULL
            THROW 50108, N'Dịch vụ Spa cần chỉ rõ quyền vé Spa (MaSoHuuGoi).', 1;
        IF NOT EXISTS (SELECT 1 FROM SOHUU_GOI WHERE MaSoHuuGoi = @MaSoHuuGoi)
            THROW 50109, N'Quyền vé Spa không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM CHECKIN WHERE MaSoHuuSpa = @MaSoHuuGoi)
            THROW 50110, N'Vé Spa này đã được dùng cho một lượt khác.', 1;
        SET @MaSoHuuSpa = @MaSoHuuGoi;
    END;

    -- LG18: quyền thuộc hội viên, có dịch vụ D, còn hiệu lực tại thời điểm vào.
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

    -- Chỉ dùng khi thử nghiệm: kéo dài khoảng hở giữa kiểm tra và ghi.
    IF @TreMs > 0
    BEGIN
        DECLARE @Cho CHAR(12) = '00:00:00.' + RIGHT('000' + CAST(@TreMs AS VARCHAR(3)), 3);
        WAITFOR DELAY @Cho;
    END;

    -- Lỗi khi ghi (vd vi phạm unique index) chỉ hủy câu lệnh INSERT; nếu không bắt, thủ tục chạy tiếp
    -- xuống SELECT và báo "Đã ghi nhận" dù lượt không được ghi. Bắt rồi ném lại để không báo thành công.
    BEGIN TRY
        INSERT INTO CHECKIN (MaCheckIn, MaHoiVien, MaCN, ThoiGianVao, ThoiGianRa, MaThietBi,
                             TrangThaiLuot, MaNhanVienXuLy, ThoiDiemXuLyThuCong, MaSoHuuSpa)
        VALUES (@MaCheckIn, @MaHoiVien, @MaCN, @ThoiGianVao, NULL, @MaThietBi,
                N'Đang mở', NULL, NULL, @MaSoHuuSpa);
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH;

    SELECT @MaCheckIn AS MaCheckIn, @MaCN AS MaCN, N'Đã ghi nhận' AS KetQua;
END;
GO
