USE CSDLNC_FITLIFE_HUB;
GO
/* P2.09 - KB07: hoa hồng PT theo nơi công tác tại thời điểm dạy. Người làm: Hoang. Review: Trung.
   Thứ tự chạy: sau toàn bộ DDL. Gồm usp_KB07_Base (Q01-Q05), usp_KB07_SaiChiNhanhHienTai (Q11, cách tính SAI, chỉ để đối chứng),
   usp_KB07_DieuChuyen (CN21, LG31), fn_NoiCongTacTaiThoiDiem (CN22, Q08). BASELINE: không tạo index/partition. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- fn_NoiCongTacTaiThoiDiem (CN22, Q08): nơi công tác tại thời điểm t, khoảng [bắt đầu, kết thúc); không có dòng = thiếu căn cứ (LG31)
CREATE OR ALTER FUNCTION dbo.fn_NoiCongTacTaiThoiDiem
(
    @MaNhanVien VARCHAR(20),
    @ThoiDiem   DATETIME2(0)
)
RETURNS TABLE
AS
RETURN
(
    SELECT lc.MaCN, lc.ThoiDiemBatDau, lc.ThoiDiemKetThuc
    FROM dbo.LICHSU_CONGTAC lc
    WHERE lc.MaNhanVien = @MaNhanVien
      AND lc.ThoiDiemBatDau <= @ThoiDiem
      AND (lc.ThoiDiemKetThuc IS NULL OR @ThoiDiem < lc.ThoiDiemKetThuc)
);
GO

-- usp_KB07_Base: hoa hồng theo chi nhánh công tác tại lúc BẮT ĐẦU buổi dạy. Result set (1): PT x chi nhánh; (2): buổi có số khoảng khớp <> 1
CREATE OR ALTER PROCEDURE dbo.usp_KB07_Base
    @TuThoiDiem  DATETIME2(0),
    @DenThoiDiem DATETIME2(0),               -- nửa mở: [@TuThoiDiem, @DenThoiDiem)
    @MaPT        VARCHAR(20)   = NULL,       -- NULL = tất cả PT
    @DonGiaBuoi  DECIMAL(19,0) = 100000,     -- GIẢ ĐỊNH: hoa hồng mô phỏng 100.000 VNĐ/buổi (GT12)
    @KetQua      TINYINT       = 0           -- GIẢ ĐỊNH: 0 = cả hai result set, 1 = chỉ (1), 2 = chỉ (2) (để INSERT ... EXEC trong test)
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuThoiDiem IS NULL OR @DenThoiDiem IS NULL OR @TuThoiDiem >= @DenThoiDiem
        THROW 50070, N'KB07: @TuThoiDiem phải nhỏ hơn @DenThoiDiem.', 1;

    -- COLLATE DATABASE_DEFAULT: tránh lệch collation giữa tempdb và CSDL khi JOIN.
    CREATE TABLE #Buoi
    (
        MaLichHen       BIGINT        NOT NULL,
        MaPT            VARCHAR(20)   COLLATE DATABASE_DEFAULT NOT NULL,
        MaCNDay         VARCHAR(20)   COLLATE DATABASE_DEFAULT NOT NULL,
        ThoiGianBatDau  DATETIME2(0)  NOT NULL,
        MaCNCongTac     VARCHAR(20)   COLLATE DATABASE_DEFAULT NULL,
        SoKhoangKhop    INT           NOT NULL
    );

    -- Q01 + Q02: buổi hoàn thành trong kỳ, ghép khoảng công tác chứa ThoiGianBatDau (D8)
    INSERT INTO #Buoi (MaLichHen, MaPT, MaCNDay, ThoiGianBatDau, MaCNCongTac, SoKhoangKhop)
    SELECT l.MaLichHen, l.MaPT, l.MaCN, l.ThoiGianBatDau, lc.MaCN,
           COUNT(lc.MaNhanVien) OVER (PARTITION BY l.MaLichHen)
    FROM dbo.LICHHEN l
    LEFT JOIN dbo.LICHSU_CONGTAC lc
           ON lc.MaNhanVien = l.MaPT
          AND lc.ThoiDiemBatDau <= l.ThoiGianBatDau
          AND (lc.ThoiDiemKetThuc IS NULL OR l.ThoiGianBatDau < lc.ThoiDiemKetThuc)
    WHERE l.TrangThai = N'Đã hoàn thành'
      AND l.ThoiGianBatDau >= @TuThoiDiem
      AND l.ThoiGianBatDau <  @DenThoiDiem
      AND (@MaPT IS NULL OR l.MaPT = @MaPT);

    -- Q03 + Q05: gom theo (PT, chi nhánh công tác); tên PT, chi nhánh
    IF @KetQua IN (0, 1)
        SELECT b.MaPT, nv.HoTen, b.MaCNCongTac, cn.TenCN,
               COUNT(*) AS SoBuoi,
               SUM(CASE WHEN b.MaCNDay <> b.MaCNCongTac THEN 1 ELSE 0 END) AS SoBuoiDayNoiKhac,
               CAST(COUNT(*) * @DonGiaBuoi AS DECIMAL(19,0)) AS TienHoaHong
        FROM #Buoi b
        JOIN dbo.NHANVIEN nv ON nv.MaNhanVien = b.MaPT
        JOIN dbo.CHINHANH cn ON cn.MaCN = b.MaCNCongTac
        WHERE b.SoKhoangKhop = 1
        GROUP BY b.MaPT, nv.HoTen, b.MaCNCongTac, cn.TenCN
        ORDER BY b.MaPT, b.MaCNCongTac;

    -- Q04: buổi chưa đủ căn cứ phân bổ (0 khoảng khớp hoặc chồng lấn > 1)
    IF @KetQua IN (0, 2)
        SELECT DISTINCT b.MaLichHen, b.MaPT, b.MaCNDay, b.ThoiGianBatDau, b.SoKhoangKhop
        FROM #Buoi b
        WHERE b.SoKhoangKhop <> 1
        ORDER BY b.MaPT, b.ThoiGianBatDau, b.MaLichHen;
END
GO

-- usp_KB07_SaiChiNhanhHienTai (Q11): cách tính SAI (chi nhánh hiện tại cho mọi buổi), chỉ để đối chứng (P3.06)
CREATE OR ALTER PROCEDURE dbo.usp_KB07_SaiChiNhanhHienTai
    @TuThoiDiem  DATETIME2(0),
    @DenThoiDiem DATETIME2(0),
    @MaPT        VARCHAR(20)   = NULL,
    @DonGiaBuoi  DECIMAL(19,0) = 100000
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuThoiDiem IS NULL OR @DenThoiDiem IS NULL OR @TuThoiDiem >= @DenThoiDiem
        THROW 50071, N'KB07: @TuThoiDiem phải nhỏ hơn @DenThoiDiem.', 1;

    SELECT l.MaPT, nv.HoTen, lc.MaCN AS MaCNHienTai,
           COUNT(*) AS SoBuoi,
           CAST(COUNT(*) * @DonGiaBuoi AS DECIMAL(19,0)) AS TienHoaHong
    FROM dbo.LICHHEN l
    JOIN dbo.NHANVIEN nv ON nv.MaNhanVien = l.MaPT
    LEFT JOIN dbo.LICHSU_CONGTAC lc ON lc.MaNhanVien = l.MaPT AND lc.ThoiDiemKetThuc IS NULL
    WHERE l.TrangThai = N'Đã hoàn thành'
      AND l.ThoiGianBatDau >= @TuThoiDiem
      AND l.ThoiGianBatDau <  @DenThoiDiem
      AND (@MaPT IS NULL OR l.MaPT = @MaPT)
    GROUP BY l.MaPT, nv.HoTen, lc.MaCN
    ORDER BY l.MaPT, lc.MaCN;
END
GO

/* usp_KB07_DieuChuyen (CN21, LG31): đóng khoảng cũ và mở khoảng mới tại @ThoiDiem trong MỘT giao dịch, không hồi tố.
   Lỗi: 50031 không có khoảng mở; 50032 hồi tố; 50033 trùng chi nhánh cũ; 50034 chi nhánh mới không tồn tại; 50035 tham số NULL
   (chồng lấn khác do trigger LG30, 50030). */
CREATE OR ALTER PROCEDURE dbo.usp_KB07_DieuChuyen
    @MaNhanVien VARCHAR(20),
    @ThoiDiem   DATETIME2(0),
    @MaCNMoi    VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    -- GIẢ ĐỊNH: XACT_ABORT chỉ bật SAU các kiểm tra đầu vào, vì THROW khi đã bật sẽ hủy luôn giao dịch ngoài của người gọi.

    IF @MaNhanVien IS NULL OR @ThoiDiem IS NULL OR @MaCNMoi IS NULL
        THROW 50035, N'KB07: thiếu tham số điều chuyển.', 1;

    DECLARE @Own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;   -- chỉ COMMIT/ROLLBACK khi tự mở giao dịch
    DECLARE @MaCNCu VARCHAR(20), @BatDauCu DATETIME2(0), @Loi INT = 0, @Msg NVARCHAR(200);

    IF @Own = 1 BEGIN TRAN;

    -- Đọc khoảng đang mở và khóa để hai lần điều chuyển đồng thời của cùng nhân viên xếp hàng
    SELECT @MaCNCu = lc.MaCN, @BatDauCu = lc.ThoiDiemBatDau
    FROM dbo.LICHSU_CONGTAC lc WITH (UPDLOCK, HOLDLOCK)
    WHERE lc.MaNhanVien = @MaNhanVien AND lc.ThoiDiemKetThuc IS NULL;

    IF @MaCNCu IS NULL
        SELECT @Loi = 50031, @Msg = N'KB07: nhân viên không có khoảng công tác đang mở.';
    ELSE IF @ThoiDiem <= @BatDauCu
        SELECT @Loi = 50032, @Msg = N'KB07: không điều chỉnh hồi tố; thời điểm phải sau thời điểm bắt đầu khoảng hiện tại.';
    ELSE IF @MaCNMoi = @MaCNCu
        SELECT @Loi = 50033, @Msg = N'KB07: chi nhánh mới trùng chi nhánh hiện tại.';
    ELSE IF NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCNMoi)
        SELECT @Loi = 50034, @Msg = N'KB07: chi nhánh mới không tồn tại.';

    IF @Loi <> 0
    BEGIN
        IF @Own = 1 ROLLBACK TRAN;
        THROW @Loi, @Msg, 1;
    END

    SET XACT_ABORT ON;
    BEGIN TRY
        UPDATE dbo.LICHSU_CONGTAC
        SET ThoiDiemKetThuc = @ThoiDiem
        WHERE MaNhanVien = @MaNhanVien AND ThoiDiemBatDau = @BatDauCu;

        INSERT INTO dbo.LICHSU_CONGTAC (MaNhanVien, ThoiDiemBatDau, ThoiDiemKetThuc, MaCN)
        VALUES (@MaNhanVien, @ThoiDiem, NULL, @MaCNMoi);

        IF @Own = 1 COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @Own = 1 AND @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END
GO
