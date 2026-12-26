USE CSDLNC_FITLIFE_HUB;
GO
/* P3.06 - KB07: bảng kết quả tháng TH_HOAHONG_*, thủ tục tính tháng và Opt. Người làm: Hoang. Review: Trung.
   Chạy sau KB07_01. Chạy lại sẽ xóa kết quả đã tính (nạp lại bằng usp_KB07_TinhThang).
   usp_KB07_Opt trả hai result set giống Base: kỳ đúng một tháng đã tính với cùng đơn giá thì đọc bảng, ngược lại tính trực tiếp.
   Sửa LICHHEN của tháng đã tính thì chạy lại TinhThang. @DungBangTongHop = 0 để luôn tính trực tiếp. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.TH_HOAHONG_THIEUCANCU', N'U') IS NOT NULL DROP TABLE dbo.TH_HOAHONG_THIEUCANCU;
IF OBJECT_ID(N'dbo.TH_HOAHONG_THANG',      N'U') IS NOT NULL DROP TABLE dbo.TH_HOAHONG_THANG;
GO

-- Một dòng cho mỗi (tháng, PT, chi nhánh công tác lúc dạy). Lưu DonGiaBuoi để tái lập kết quả đã chốt.
CREATE TABLE dbo.TH_HOAHONG_THANG (
    Thang             DATE          NOT NULL,
    MaPT              VARCHAR(20)   NOT NULL,
    MaCNCongTac       VARCHAR(20)   NOT NULL,
    SoBuoi            INT           NOT NULL,
    SoBuoiDayNoiKhac  INT           NOT NULL,
    DonGiaBuoi        DECIMAL(19,0) NOT NULL,
    TienHoaHong       DECIMAL(19,0) NOT NULL,
    MocTinh           DATETIME2(0)  NOT NULL,
    CONSTRAINT PK_TH_HOAHONG_THANG PRIMARY KEY (Thang, MaPT, MaCNCongTac),
    CONSTRAINT FK_TH_HOAHONG_THANG_NHANVIEN FOREIGN KEY (MaPT)        REFERENCES dbo.NHANVIEN (MaNhanVien),
    CONSTRAINT FK_TH_HOAHONG_THANG_CHINHANH FOREIGN KEY (MaCNCongTac) REFERENCES dbo.CHINHANH (MaCN),
    CONSTRAINT CK_TH_HOAHONG_THANG_SoBuoi     CHECK (SoBuoi >= 0),
    CONSTRAINT CK_TH_HOAHONG_THANG_NoiKhac    CHECK (SoBuoiDayNoiKhac >= 0 AND SoBuoiDayNoiKhac <= SoBuoi),
    CONSTRAINT CK_TH_HOAHONG_THANG_Tien       CHECK (DonGiaBuoi >= 0 AND TienHoaHong >= 0)
);
GO

-- Buổi chưa đủ căn cứ của tháng (số khoảng khớp = 0 hoặc > 1). Không đặt FK tới LICHHEN vì đây là ảnh chụp lúc tính.
CREATE TABLE dbo.TH_HOAHONG_THIEUCANCU (
    Thang           DATE         NOT NULL,
    MaLichHen       BIGINT       NOT NULL,
    MaPT            VARCHAR(20)  NOT NULL,
    ThoiGianBatDau  DATETIME2(0) NOT NULL,
    SoKhoangKhop    INT          NOT NULL,
    CONSTRAINT PK_TH_HOAHONG_THIEUCANCU PRIMARY KEY (Thang, MaLichHen),
    CONSTRAINT FK_TH_HOAHONG_THIEUCANCU_NHANVIEN FOREIGN KEY (MaPT) REFERENCES dbo.NHANVIEN (MaNhanVien),
    CONSTRAINT CK_TH_HOAHONG_THIEUCANCU_Khop CHECK (SoKhoangKhop <> 1 AND SoKhoangKhop >= 0)
);
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* usp_KB07_TinhThang (Q06): tính và thay thế kết quả một tháng, không cộng dồn; applock theo tháng.
   Lỗi: 50072 @Thang sai; 50073 đơn giá sai; 50074 không lấy được applock. */
CREATE OR ALTER PROCEDURE dbo.usp_KB07_TinhThang
    @Thang      DATE,                        -- ngày đầu tháng
    @DonGiaBuoi DECIMAL(19,0) = 100000       -- hoa hồng mô phỏng 100.000 VNĐ/buổi (GT12)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Thang IS NULL OR DAY(@Thang) <> 1
        THROW 50072, N'KB07: @Thang phải là ngày đầu tháng.', 1;
    IF @DonGiaBuoi IS NULL OR @DonGiaBuoi < 0
        THROW 50073, N'KB07: @DonGiaBuoi phải không âm.', 1;

    DECLARE @Tu  DATETIME2(0) = CAST(@Thang AS DATETIME2(0));
    DECLARE @Den DATETIME2(0) = DATEADD(MONTH, 1, @Tu);
    DECLARE @Own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @Res INT, @SoDong INT, @SoThieu INT;
    DECLARE @Tai NVARCHAR(255) = CONCAT(N'KB07_TinhThang_', CONVERT(CHAR(10), @Thang, 23));

    IF @Own = 1 AND EXISTS (SELECT 1 FROM sys.databases WHERE database_id = DB_ID() AND snapshot_isolation_state = 1)
        SET TRANSACTION ISOLATION LEVEL SNAPSHOT;

    CREATE TABLE #Buoi
    (
        MaLichHen       BIGINT        NOT NULL,
        MaPT            VARCHAR(20)   COLLATE DATABASE_DEFAULT NOT NULL,
        MaCNDay         VARCHAR(20)   COLLATE DATABASE_DEFAULT NOT NULL,
        ThoiGianBatDau  DATETIME2(0)  NOT NULL,
        MaCNCongTac     VARCHAR(20)   COLLATE DATABASE_DEFAULT NULL,
        SoKhoangKhop    INT           NOT NULL
    );

    BEGIN TRY
        IF @Own = 1 BEGIN TRAN;

        EXEC @Res = sp_getapplock @Resource = @Tai, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 30000;
        IF @Res < 0
            THROW 50074, N'KB07: không lấy được khóa tổng hợp (đang có đợt khác chạy cho tháng này).', 1;

        -- Q01 + Q02 (D8; hằng N'Đã hoàn thành' để dùng được index có lọc)
        INSERT INTO #Buoi (MaLichHen, MaPT, MaCNDay, ThoiGianBatDau, MaCNCongTac, SoKhoangKhop)
        SELECT l.MaLichHen, l.MaPT, l.MaCN, l.ThoiGianBatDau, lc.MaCN,
               COUNT(lc.MaNhanVien) OVER (PARTITION BY l.MaLichHen)
        FROM dbo.LICHHEN l
        LEFT JOIN dbo.LICHSU_CONGTAC lc
               ON lc.MaNhanVien = l.MaPT
              AND lc.ThoiDiemBatDau <= l.ThoiGianBatDau
              AND (lc.ThoiDiemKetThuc IS NULL OR l.ThoiGianBatDau < lc.ThoiDiemKetThuc)
        WHERE l.TrangThai = N'Đã hoàn thành'
          AND l.ThoiGianBatDau >= @Tu
          AND l.ThoiGianBatDau <  @Den;

        -- Q06: thay thế kết quả của tháng
        DELETE FROM dbo.TH_HOAHONG_THANG      WHERE Thang = @Thang;
        DELETE FROM dbo.TH_HOAHONG_THIEUCANCU WHERE Thang = @Thang;

        INSERT INTO dbo.TH_HOAHONG_THANG
               (Thang, MaPT, MaCNCongTac, SoBuoi, SoBuoiDayNoiKhac, DonGiaBuoi, TienHoaHong, MocTinh)
        SELECT @Thang, b.MaPT, b.MaCNCongTac,
               COUNT(*),
               SUM(CASE WHEN b.MaCNDay <> b.MaCNCongTac THEN 1 ELSE 0 END),
               @DonGiaBuoi,
               CAST(COUNT(*) * @DonGiaBuoi AS DECIMAL(19,0)),
               SYSDATETIME()
        FROM #Buoi b
        WHERE b.SoKhoangKhop = 1
        GROUP BY b.MaPT, b.MaCNCongTac;
        SET @SoDong = @@ROWCOUNT;

        INSERT INTO dbo.TH_HOAHONG_THIEUCANCU (Thang, MaLichHen, MaPT, ThoiGianBatDau, SoKhoangKhop)
        SELECT DISTINCT @Thang, b.MaLichHen, b.MaPT, b.ThoiGianBatDau, b.SoKhoangKhop
        FROM #Buoi b
        WHERE b.SoKhoangKhop <> 1;
        SET @SoThieu = @@ROWCOUNT;

        IF @Own = 1 COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @Own = 1 AND @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH

    SELECT @Thang AS Thang, @DonGiaBuoi AS DonGiaBuoi, @SoDong AS SoDongKetQua, @SoThieu AS SoBuoiThieuCanCu;
END
GO

-- usp_KB07_Opt: cùng chữ ký và kết quả với usp_KB07_Base
CREATE OR ALTER PROCEDURE dbo.usp_KB07_Opt
    @TuThoiDiem      DATETIME2(0),
    @DenThoiDiem     DATETIME2(0),               -- nửa mở: [@TuThoiDiem, @DenThoiDiem)
    @MaPT            VARCHAR(20)   = NULL,       -- NULL = tất cả PT
    @DonGiaBuoi      DECIMAL(19,0) = 100000,     -- như Base (GT12)
    @KetQua          TINYINT       = 0,          -- 0 = cả hai result set, 1 = chỉ (1), 2 = chỉ (2) (như Base)
    @DungBangTongHop BIT           = 1           -- 0 = luôn tính trực tiếp
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuThoiDiem IS NULL OR @DenThoiDiem IS NULL OR @TuThoiDiem >= @DenThoiDiem
        THROW 50070, N'KB07: @TuThoiDiem phải nhỏ hơn @DenThoiDiem.', 1;

    -- Đường 1: kỳ đúng một tháng đã tính bằng usp_KB07_TinhThang với cùng đơn giá
    DECLARE @Thang DATE = CAST(@TuThoiDiem AS DATE);
    IF @DungBangTongHop = 1
       AND DAY(@Thang) = 1
       AND @TuThoiDiem  = CAST(@Thang AS DATETIME2(0))
       AND @DenThoiDiem = DATEADD(MONTH, 1, @TuThoiDiem)
       AND (EXISTS (SELECT 1 FROM dbo.TH_HOAHONG_THANG      WHERE Thang = @Thang)
         OR EXISTS (SELECT 1 FROM dbo.TH_HOAHONG_THIEUCANCU WHERE Thang = @Thang))
       AND NOT EXISTS (SELECT 1 FROM dbo.TH_HOAHONG_THANG WHERE Thang = @Thang AND DonGiaBuoi <> @DonGiaBuoi)
    BEGIN
        IF @KetQua IN (0, 1)
            SELECT h.MaPT, nv.HoTen, h.MaCNCongTac, cn.TenCN,
                   h.SoBuoi, h.SoBuoiDayNoiKhac, h.TienHoaHong
            FROM dbo.TH_HOAHONG_THANG h
            JOIN dbo.NHANVIEN nv ON nv.MaNhanVien = h.MaPT
            JOIN dbo.CHINHANH cn ON cn.MaCN       = h.MaCNCongTac
            WHERE h.Thang = @Thang
              AND (@MaPT IS NULL OR h.MaPT = @MaPT)
            ORDER BY h.MaPT, h.MaCNCongTac;

        IF @KetQua IN (0, 2)
            SELECT t.MaLichHen, t.MaPT, l.MaCN AS MaCNDay, t.ThoiGianBatDau, t.SoKhoangKhop
            FROM dbo.TH_HOAHONG_THIEUCANCU t
            JOIN dbo.LICHHEN l ON l.MaLichHen = t.MaLichHen
            WHERE t.Thang = @Thang
              AND (@MaPT IS NULL OR t.MaPT = @MaPT)
            ORDER BY t.MaPT, t.ThoiGianBatDau, t.MaLichHen;

        RETURN;
    END

    -- Đường 2: tính trực tiếp (D8)
    CREATE TABLE #Buoi
    (
        MaLichHen       BIGINT        NOT NULL,
        MaPT            VARCHAR(20)   COLLATE DATABASE_DEFAULT NOT NULL,
        MaCNDay         VARCHAR(20)   COLLATE DATABASE_DEFAULT NOT NULL,
        ThoiGianBatDau  DATETIME2(0)  NOT NULL,
        MaCNCongTac     VARCHAR(20)   COLLATE DATABASE_DEFAULT NULL,
        SoKhoangKhop    INT           NOT NULL
    );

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

    IF @KetQua IN (0, 2)
        SELECT DISTINCT b.MaLichHen, b.MaPT, b.MaCNDay, b.ThoiGianBatDau, b.SoKhoangKhop
        FROM #Buoi b
        WHERE b.SoKhoangKhop <> 1
        ORDER BY b.MaPT, b.ThoiGianBatDau, b.MaLichHen;
END
GO

/* usp_KB07_Opt_Apply: phương án so sánh, dùng OUTER APPLY TOP 1 thay LEFT JOIN theo khoảng. Kết quả giống Base:
   COUNT(*) OVER () đếm trước khi TOP cắt nên vẫn phát hiện buổi chồng lấn hoặc thiếu căn cứ. */
CREATE OR ALTER PROCEDURE dbo.usp_KB07_Opt_Apply
    @TuThoiDiem  DATETIME2(0),
    @DenThoiDiem DATETIME2(0),
    @MaPT        VARCHAR(20)   = NULL,
    @DonGiaBuoi  DECIMAL(19,0) = 100000,
    @KetQua      TINYINT       = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuThoiDiem IS NULL OR @DenThoiDiem IS NULL OR @TuThoiDiem >= @DenThoiDiem
        THROW 50070, N'KB07: @TuThoiDiem phải nhỏ hơn @DenThoiDiem.', 1;

    CREATE TABLE #Buoi
    (
        MaLichHen       BIGINT        NOT NULL,
        MaPT            VARCHAR(20)   COLLATE DATABASE_DEFAULT NOT NULL,
        MaCNDay         VARCHAR(20)   COLLATE DATABASE_DEFAULT NOT NULL,
        ThoiGianBatDau  DATETIME2(0)  NOT NULL,
        MaCNCongTac     VARCHAR(20)   COLLATE DATABASE_DEFAULT NULL,
        SoKhoangKhop    INT           NOT NULL
    );

    INSERT INTO #Buoi (MaLichHen, MaPT, MaCNDay, ThoiGianBatDau, MaCNCongTac, SoKhoangKhop)
    SELECT l.MaLichHen, l.MaPT, l.MaCN, l.ThoiGianBatDau, ap.MaCN, ISNULL(ap.SoKhop, 0)
    FROM dbo.LICHHEN l
    OUTER APPLY (SELECT TOP (1) lc.MaCN, COUNT(*) OVER () AS SoKhop
                 FROM dbo.LICHSU_CONGTAC lc
                 WHERE lc.MaNhanVien = l.MaPT
                   AND lc.ThoiDiemBatDau <= l.ThoiGianBatDau
                   AND (lc.ThoiDiemKetThuc IS NULL OR l.ThoiGianBatDau < lc.ThoiDiemKetThuc)
                 ORDER BY lc.ThoiDiemBatDau DESC) ap
    WHERE l.TrangThai = N'Đã hoàn thành'
      AND l.ThoiGianBatDau >= @TuThoiDiem
      AND l.ThoiGianBatDau <  @DenThoiDiem
      AND (@MaPT IS NULL OR l.MaPT = @MaPT);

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

    IF @KetQua IN (0, 2)
        SELECT DISTINCT b.MaLichHen, b.MaPT, b.MaCNDay, b.ThoiGianBatDau, b.SoKhoangKhop
        FROM #Buoi b
        WHERE b.SoKhoangKhop <> 1
        ORDER BY b.MaPT, b.ThoiGianBatDau, b.MaLichHen;
END
GO
