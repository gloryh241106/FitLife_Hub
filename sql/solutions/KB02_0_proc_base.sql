/* =====================================================================
   KB02_0_proc_base.sql - KB02: bản BASELINE (KHÔNG có cơ chế khóa)
   - Dat_Lich_KhongGiaiPhap: cùng bộ kiểm tra nghiệp vụ LG18-LG23 và cùng mã lỗi với bản tối ưu
     (KB02_0_proc_base_opt.sql), nhưng viết theo cách thông thường "kiểm tra rồi ghi":
       + không BEGIN TRANSACTION, mỗi câu lệnh tự commit;
       + không UPDLOCK/HOLDLOCK, không SET TRANSACTION ISOLATION LEVEL, không LOCK_TIMEOUT;
       + không thử lại khi gặp lỗi tranh chấp, lỗi được ném thẳng cho người gọi;
       + lỗi khi ghi được ném lại, KHÔNG bao giờ trả "Đã đặt lịch" khi INSERT thất bại.
   - @TreMs: chỉ dùng khi thử nghiệm, chờ giữa bước kiểm tra và bước ghi để lộ rõ lỗi tranh chấp.
     Mặc định 0 (không chờ).
   Hậu quả mong đợi khi hai phiên cùng đặt một PT cùng lúc: cả hai cùng qua bước kiểm tra trùng giờ
   và cùng ghi được, tạo ra hai lịch giao nhau (vi phạm LG21).
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- USE <TenDatabase>;
-- GO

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

    IF NOT EXISTS (SELECT 1 FROM SOHUU_GOI WHERE MaSoHuuGoi = @MaSoHuuGoi)
        THROW 50203, N'Quyền không tồn tại.', 1;

    SELECT @ChucVuPT = ChucVu FROM NHANVIEN WHERE MaNhanVien = @MaPT;
    IF @ChucVuPT IS NULL
        THROW 50204, N'Nhân viên không tồn tại.', 1;
    IF @ChucVuPT <> N'PT'
        THROW 50205, N'Nhân viên được chọn không phải PT.', 1;

    IF NOT EXISTS (SELECT 1 FROM CHINHANH WHERE MaCN = @MaCN)
        THROW 50206, N'Chi nhánh không tồn tại.', 1;

    -- Gửi lại cùng yêu cầu thì không đặt thêm.
    SELECT @Cu_MaSoHuuGoi = MaSoHuuGoi, @Cu_MaPT = MaPT, @Cu_MaCN = MaCN,
           @Cu_BatDau = ThoiGianBatDau, @Cu_KetThuc = ThoiGianKetThuc
    FROM LICHHEN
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
    FROM SOHUU_GOI sg
    JOIN DIEUKIEN_CAPGOI dk ON dk.MaChiTiet = sg.MaChiTiet
    JOIN CHITIET_HOADON  ct ON ct.MaChiTiet = sg.MaChiTiet
    JOIN HOADON          h  ON h.MaHoaDon   = ct.MaHoaDon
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
        FROM QUYEN_DICHVU q
        JOIN DICHVU d          ON d.MaDV = q.MaDV AND d.TenDV = N'PT 1-1'
        JOIN CUNGCAP_DICHVU cc ON cc.MaDV = d.MaDV AND cc.MaCN = @MaCN
        WHERE q.MaSoHuuGoi = @MaSoHuuGoi
    )
        THROW 50211, N'Quyền không có dịch vụ PT, hoặc chi nhánh không cung cấp dịch vụ PT.', 1;

    -- LG21: PT không trùng giờ (kiểm tra, rồi ghi ở bước sau: giữa hai bước này không có gì chặn phiên khác).
    IF EXISTS (
        SELECT 1 FROM LICHHEN
        WHERE MaPT = @MaPT
          AND TrangThai IN (N'Đã đặt', N'Đã hoàn thành')
          AND ThoiGianBatDau < @ThoiGianKetThuc
          AND @ThoiGianBatDau < ThoiGianKetThuc
    )
        THROW 50212, N'PT đã có lịch trùng khung giờ này.', 1;

    -- LG22: số buổi chưa vượt hạn mức (cùng kiểu "đếm rồi ghi", không khóa).
    SELECT @SoBuoiDaDung = COUNT(*)
    FROM LICHHEN
    WHERE MaSoHuuGoi = @MaSoHuuGoi
      AND TrangThai IN (N'Đã đặt', N'Đã hoàn thành');
    IF @SoBuoiCap IS NOT NULL AND @SoBuoiDaDung >= @SoBuoiCap
        THROW 50213, N'Quyền đã dùng hết hạn mức buổi PT.', 1;

    -- Chỉ dùng khi thử nghiệm: kéo dài khoảng hở giữa kiểm tra và ghi.
    IF @TreMs > 0
    BEGIN
        DECLARE @Cho CHAR(12) = '00:00:00.' + RIGHT('000' + CAST(@TreMs AS VARCHAR(3)), 3);
        WAITFOR DELAY @Cho;
    END;

    -- LG23: lịch mới luôn ở trạng thái Đã đặt.
    -- Lỗi khi ghi (vd vi phạm unique index, khóa ngoại, CHECK) chỉ hủy câu lệnh INSERT; nếu không bắt,
    -- thủ tục chạy tiếp xuống SELECT và báo "Đã đặt lịch" dù lịch không được ghi.
    -- Bắt lỗi rồi ném lại (không rollback, không khóa) để không bao giờ báo thành công khi ghi thất bại.
    BEGIN TRY
        INSERT INTO LICHHEN (MaLichHen, MaPT, MaCN, MaSoHuuGoi, ThoiGianBatDau, ThoiGianKetThuc,
                             TrangThai, MocXacNhanKQ, DiemDanhGia, ThoiDiemDanhGia)
        VALUES (@MaLichHen, @MaPT, @MaCN, @MaSoHuuGoi, @ThoiGianBatDau, @ThoiGianKetThuc,
                N'Đã đặt', NULL, NULL, NULL);
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH;

    SELECT @MaLichHen AS MaLichHen, N'Đã đặt lịch' AS KetQua;
END;
GO
