USE CSDLNC_FITLIFE_HUB;
GO
/* P3.08 - KB05: bảng tổng hợp TH_LAPDAY_GIO (dẫn xuất, ngoài 18 quan hệ GĐ1). Người làm: Hoang. Review: Thuy.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12
   Lưu TỔNG GIÂY (cộng được), không lưu tỷ lệ; tỷ lệ tính lại từ SucChuaToiDa hiện hành (D4: bảng tổng hợp, D9: khung 1 giờ).
   GIẢ ĐỊNH: mỗi ngày làm mới ghi đủ 24 dòng giờ cho mỗi chi nhánh (8.640 dòng/tháng); lưới giờ mở cửa áp lúc đọc, và sự có mặt
   của dòng (MaCN, Ngay) báo hiệu "ngày đã làm mới" để usp_KB05_Opt tự tính trực tiếp những ngày chưa làm mới.
   Chạy lại được: DROP rồi tạo lại (dựng lại bằng usp_KB05_CapNhatTongHop). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.TH_LAPDAY_GIO', N'U') IS NOT NULL DROP TABLE dbo.TH_LAPDAY_GIO;
GO

CREATE TABLE dbo.TH_LAPDAY_GIO (
    MaCN              VARCHAR(20)  NOT NULL,
    Ngay              DATE         NOT NULL,
    Gio               TINYINT      NOT NULL,
    TongGiayCoMat     BIGINT       NOT NULL,   -- tổng giây có mặt hợp lệ giao khung [Gio:00, Gio+1:00)
    SoLuotThieuGioRa  INT          NOT NULL,   -- lượt thiếu giờ ra, tính theo khung của giờ vào (GT01, GT04)
    MocCapNhat        DATETIME2(0) NOT NULL,
    CONSTRAINT PK_TH_LAPDAY_GIO PRIMARY KEY (MaCN, Ngay, Gio),
    CONSTRAINT CK_TH_LAPDAY_GIO_Gio CHECK (Gio BETWEEN 0 AND 23),
    CONSTRAINT CK_TH_LAPDAY_GIO_TongGiay CHECK (TongGiayCoMat >= 0 AND SoLuotThieuGioRa >= 0),
    CONSTRAINT FK_TH_LAPDAY_GIO_CHINHANH FOREIGN KEY (MaCN) REFERENCES dbo.CHINHANH (MaCN)
);
GO
-- Không thêm index/phân vùng: bảng nhỏ, PK clustered đủ.

/* ======================================================================== */
/* P3.08 - KB05: fn_KB05_TongHopGio, usp_KB05_CapNhatTongHop, usp_KB05_Opt. Người làm: Hoang. Review: Thuy.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12
   TH_LAPDAY_GIO tạo ở phần trên của file này; KB05_01_index là tùy chọn (chỉ khác tốc độ).
   - fn_KB05_TongHopGio: logic Q02-Q05 của Base thành inline TVF, trả dòng thưa cho [@Tu, @Den); dùng chung cho làm mới và tính trực tiếp.
   - usp_KB05_CapNhatTongHop (Q09): làm mới ngày ĐÃ ĐÓNG, DELETE + INSERT một giao dịch, sp_getapplock, idempotent.
   - usp_KB05_Opt (Q10): cùng chữ ký/cột với Base. Ngày đã đóng và đã làm mới đọc từ TH_LAPDAY_GIO; ngày hiện tại và ngày chưa
     làm mới tính trực tiếp, nên Opt luôn đúng kể cả khi quên làm mới (chỉ chậm hơn).
   Sửa tay giờ ra ngày cũ (LG26) hoặc đóng lượt vắt qua nửa đêm sau khi làm mới: gọi lại usp_KB05_CapNhatTongHop cho ngày đó.
   GIẢ ĐỊNH: "hôm nay" theo SYSDATETIME, ngày < hôm nay là đã đóng; lượt kéo dài tối đa 24 giờ và khung bắt đầu giờ chẵn (như Base).
   Không đặt mức cô lập trong proc (SNAPSHOT chỉ có sau khi KB08 bật); báo cáo chỉ đọc nên không chặn check-in. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- fn_KB05_TongHopGio: tổng giây có mặt và số lượt thiếu giờ ra theo (MaCN, Ngay, Gio), khung bắt đầu trong [@Tu, @Den)
CREATE OR ALTER FUNCTION dbo.fn_KB05_TongHopGio
(
    @Tu   DATETIME2(0),
    @Den  DATETIME2(0),
    @MaCN VARCHAR(20)          -- NULL = tất cả chi nhánh
)
RETURNS TABLE
AS
RETURN
(
    WITH
    SoGio AS (   -- độ lệch giờ so với giờ vào: 0..24
        SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),
                              (13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23),(24)) v(n)
    ),
    Luot AS (   -- Q02: lượt có giờ ra giao kỳ (cận dưới 24 giờ để loại partition)
        SELECT c.MaCN, c.ThoiGianVao, c.ThoiGianRa,
               DATEADD(HOUR, DATEDIFF(HOUR, CAST('1900-01-01' AS DATETIME2(0)), c.ThoiGianVao),
                       CAST('1900-01-01' AS DATETIME2(0))) AS DauGioVao
        FROM dbo.CHECKIN c
        WHERE c.ThoiGianRa IS NOT NULL
          AND c.ThoiGianVao >= DATEADD(HOUR, -24, @Tu)
          AND c.ThoiGianVao <  @Den
          AND c.ThoiGianRa  >  @Tu
          AND (@MaCN IS NULL OR c.MaCN = @MaCN)
    ),
    Khung AS (   -- Q03
        SELECT l.MaCN, l.ThoiGianVao, l.ThoiGianRa, DATEADD(HOUR, s.n, l.DauGioVao) AS DauKhung
        FROM Luot l
        CROSS APPLY SoGio s
        WHERE DATEADD(HOUR, s.n, l.DauGioVao) < l.ThoiGianRa
    ),
    CoMat AS (   -- Q04
        SELECT k.MaCN,
               CAST(k.DauKhung AS DATE)   AS Ngay,
               DATEPART(HOUR, k.DauKhung) AS Gio,
               SUM(DATEDIFF(SECOND,
                            CASE WHEN k.ThoiGianVao > k.DauKhung THEN k.ThoiGianVao ELSE k.DauKhung END,
                            CASE WHEN k.ThoiGianRa  < DATEADD(HOUR, 1, k.DauKhung) THEN k.ThoiGianRa
                                 ELSE DATEADD(HOUR, 1, k.DauKhung) END)) AS TongGiay
        FROM Khung k
        WHERE k.DauKhung >= @Tu AND k.DauKhung < @Den
        GROUP BY k.MaCN, CAST(k.DauKhung AS DATE), DATEPART(HOUR, k.DauKhung)
    ),
    ThieuRa AS ( -- Q05
        SELECT c.MaCN, CAST(c.ThoiGianVao AS DATE) AS Ngay, DATEPART(HOUR, c.ThoiGianVao) AS Gio, COUNT(*) AS SoLuot
        FROM dbo.CHECKIN c
        WHERE c.ThoiGianRa IS NULL
          AND c.ThoiGianVao >= @Tu AND c.ThoiGianVao < @Den
          AND (@MaCN IS NULL OR c.MaCN = @MaCN)
        GROUP BY c.MaCN, CAST(c.ThoiGianVao AS DATE), DATEPART(HOUR, c.ThoiGianVao)
    )
    SELECT COALESCE(cm.MaCN, tr.MaCN) AS MaCN,
           COALESCE(cm.Ngay, tr.Ngay) AS Ngay,
           COALESCE(cm.Gio,  tr.Gio)  AS Gio,
           ISNULL(cm.TongGiay, 0)     AS TongGiay,
           ISNULL(tr.SoLuot,  0)      AS SoLuotThieuGioRa
    FROM CoMat cm
    FULL OUTER JOIN ThieuRa tr ON tr.MaCN = cm.MaCN AND tr.Ngay = cm.Ngay AND tr.Gio = cm.Gio
);
GO

-- usp_KB05_CapNhatTongHop (Q09): làm mới TH_LAPDAY_GIO cho [@TuNgay, @DenNgay), chỉ ngày đã đóng
CREATE OR ALTER PROCEDURE dbo.usp_KB05_CapNhatTongHop
    @TuNgay  DATE,
    @DenNgay DATE               -- nửa mở: [@TuNgay, @DenNgay); @DenNgay <= hôm nay
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tham số TRƯỚC khi bật XACT_ABORT (để lỗi đầu vào không hủy giao dịch của người gọi).
    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay >= @DenNgay
        THROW 50050, N'KB05: @TuNgay phải nhỏ hơn @DenNgay.', 1;
    IF @DenNgay > CAST(SYSDATETIME() AS DATE)
        THROW 50052, N'KB05: chỉ làm mới ngày đã đóng (@DenNgay không được vượt ngày hiện tại).', 1;
    SET XACT_ABORT ON;

    DECLARE @Tu  DATETIME2(0) = CAST(@TuNgay  AS DATETIME2(0));
    DECLARE @Den DATETIME2(0) = CAST(@DenNgay AS DATETIME2(0));
    DECLARE @Now DATETIME2(0) = SYSDATETIME();

    -- Tính ngoài giao dịch để giữ khóa ngắn
    CREATE TABLE #F (MaCN VARCHAR(20) COLLATE DATABASE_DEFAULT NOT NULL, Ngay DATE NOT NULL, Gio INT NOT NULL,
                     TongGiay INT NOT NULL, SoLuotThieuGioRa INT NOT NULL,
                     PRIMARY KEY (MaCN, Ngay, Gio));
    INSERT #F (MaCN, Ngay, Gio, TongGiay, SoLuotThieuGioRa)
    SELECT MaCN, Ngay, Gio, TongGiay, SoLuotThieuGioRa
    FROM dbo.fn_KB05_TongHopGio(@Tu, @Den, NULL);

    BEGIN TRAN;

    DECLARE @Rc INT;
    EXEC @Rc = sys.sp_getapplock @Resource = N'KB05_TH_LAPDAY_GIO', @LockMode = N'Exclusive',
                                 @LockOwner = N'Transaction', @LockTimeout = 30000;
    IF @Rc < 0
        THROW 50053, N'KB05: không lấy được khóa làm mới (đang có đợt làm mới khác).', 1;

    DELETE FROM dbo.TH_LAPDAY_GIO WHERE Ngay >= @TuNgay AND Ngay < @DenNgay;

    ;WITH SoNgay AS (
        SELECT TOP (DATEDIFF(DAY, @TuNgay, @DenNgay))
               DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1, @TuNgay) AS Ngay
        FROM sys.all_columns a CROSS JOIN sys.all_columns b
    ),
    GioTrongNgay AS (
        SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),
                              (13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)) v(n)
    )
    INSERT dbo.TH_LAPDAY_GIO (MaCN, Ngay, Gio, TongGiayCoMat, SoLuotThieuGioRa, MocCapNhat)
    SELECT cn.MaCN, d.Ngay, CAST(h.n AS TINYINT), ISNULL(f.TongGiay, 0), ISNULL(f.SoLuotThieuGioRa, 0), @Now
    FROM dbo.CHINHANH cn
    CROSS JOIN SoNgay d
    CROSS JOIN GioTrongNgay h
    LEFT JOIN #F f ON f.MaCN = cn.MaCN AND f.Ngay = d.Ngay AND f.Gio = h.n;

    COMMIT TRAN;
END
GO

-- usp_KB05_Opt (Q10): cùng chữ ký và cột kết quả với usp_KB05_Base
CREATE OR ALTER PROCEDURE dbo.usp_KB05_Opt
    @TuNgay  DATE,
    @DenNgay DATE,              -- nửa mở: [@TuNgay, @DenNgay)
    @MaCN    VARCHAR(20) = NULL -- NULL = tất cả chi nhánh
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay >= @DenNgay
        THROW 50050, N'KB05: @TuNgay phải nhỏ hơn @DenNgay.', 1;

    DECLARE @Hom DATE = CAST(SYSDATETIME() AS DATE);

    -- Q01: chi nhánh trong phạm vi
    CREATE TABLE #CN (MaCN VARCHAR(20) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY, TenCN NVARCHAR(150) COLLATE DATABASE_DEFAULT NOT NULL, SucChuaToiDa INT NOT NULL,
                      GioMoCua TIME(0) NOT NULL, GioDongCua TIME(0) NOT NULL);
    INSERT #CN (MaCN, TenCN, SucChuaToiDa, GioMoCua, GioDongCua)
    SELECT MaCN, TenCN, SucChuaToiDa, GioMoCua, GioDongCua
    FROM dbo.CHINHANH WHERE (@MaCN IS NULL OR MaCN = @MaCN);
    DECLARE @SoCN INT = @@ROWCOUNT;

    -- Ngày đã được làm mới đủ cho mọi chi nhánh trong phạm vi
    CREATE TABLE #DaCo (Ngay DATE NOT NULL PRIMARY KEY, SoCN INT NOT NULL);
    INSERT #DaCo (Ngay, SoCN)
    SELECT t.Ngay, COUNT(DISTINCT t.MaCN)
    FROM dbo.TH_LAPDAY_GIO t
    WHERE t.Ngay >= @TuNgay AND t.Ngay < @DenNgay
      AND EXISTS (SELECT 1 FROM #CN c WHERE c.MaCN = t.MaCN)
    GROUP BY t.Ngay;

    -- Mỗi ngày trong kỳ: đọc bảng tổng hợp (TrucTiep = 0) hay tính trực tiếp (TrucTiep = 1)
    CREATE TABLE #Ngay (Ngay DATE NOT NULL PRIMARY KEY, TrucTiep BIT NOT NULL);
    ;WITH SoNgay AS (
        SELECT TOP (DATEDIFF(DAY, @TuNgay, @DenNgay))
               DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1, @TuNgay) AS Ngay
        FROM sys.all_columns a CROSS JOIN sys.all_columns b
    )
    INSERT #Ngay (Ngay, TrucTiep)
    SELECT s.Ngay,
           CASE WHEN s.Ngay >= @Hom THEN 1                       -- ngày hiện tại/tương lai: chưa đóng
                WHEN ISNULL(dc.SoCN, 0) < @SoCN THEN 1           -- chưa làm mới (hoặc thiếu chi nhánh): tính trực tiếp
                ELSE 0 END
    FROM SoNgay s LEFT JOIN #DaCo dc ON dc.Ngay = s.Ngay;

    -- Phần tính trực tiếp
    CREATE TABLE #TT (MaCN VARCHAR(20) COLLATE DATABASE_DEFAULT NOT NULL, Ngay DATE NOT NULL, Gio INT NOT NULL,
                      TongGiay INT NOT NULL, SoLuotThieuGioRa INT NOT NULL, PRIMARY KEY (MaCN, Ngay, Gio));
    DECLARE @TTTu DATE, @TTDen DATE;
    SELECT @TTTu = MIN(Ngay), @TTDen = DATEADD(DAY, 1, MAX(Ngay)) FROM #Ngay WHERE TrucTiep = 1;
    IF @TTTu IS NOT NULL
        INSERT #TT (MaCN, Ngay, Gio, TongGiay, SoLuotThieuGioRa)
        SELECT f.MaCN, f.Ngay, f.Gio, f.TongGiay, f.SoLuotThieuGioRa
        FROM dbo.fn_KB05_TongHopGio(CAST(@TTTu AS DATETIME2(0)), CAST(@TTDen AS DATETIME2(0)), @MaCN) f
        JOIN #Ngay n ON n.Ngay = f.Ngay AND n.TrucTiep = 1;

    ;WITH GioTrongNgay AS (
        SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),
                              (13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)) v(n)
    ),
    Gop AS (
        SELECT cn.MaCN, cn.TenCN, d.Ngay, h.n AS Gio, cn.SucChuaToiDa,
               CAST(CASE WHEN d.TrucTiep = 1 THEN ISNULL(x.TongGiay, 0)
                         ELSE ISNULL(t.TongGiayCoMat, 0) END AS INT) AS TongGiay,
               CASE WHEN d.TrucTiep = 1 THEN ISNULL(x.SoLuotThieuGioRa, 0)
                    ELSE ISNULL(t.SoLuotThieuGioRa, 0) END AS SoLuotThieuGioRa
        FROM #CN cn
        CROSS JOIN #Ngay d
        CROSS JOIN GioTrongNgay h
        LEFT JOIN dbo.TH_LAPDAY_GIO t ON d.TrucTiep = 0 AND t.MaCN = cn.MaCN AND t.Ngay = d.Ngay AND t.Gio = h.n
        LEFT JOIN #TT x               ON d.TrucTiep = 1 AND x.MaCN = cn.MaCN AND x.Ngay = d.Ngay AND x.Gio = h.n
        WHERE TIMEFROMPARTS(h.n, 0, 0, 0, 0) >= cn.GioMoCua
          AND TIMEFROMPARTS(h.n, 0, 0, 0, 0) <  cn.GioDongCua
    )
    SELECT g.MaCN,
           g.TenCN,
           g.Ngay,
           CAST(g.Gio AS TINYINT)                       AS Gio,
           g.TongGiay                                   AS TongGiayCoMat,
           g.SucChuaToiDa,
           CAST(100.0 * g.TongGiay / (g.SucChuaToiDa * 3600.0) AS DECIMAL(6,2)) AS TyLeLapDay,
           g.SoLuotThieuGioRa
    FROM Gop g
    ORDER BY g.MaCN, g.Ngay, g.Gio;
END
GO
