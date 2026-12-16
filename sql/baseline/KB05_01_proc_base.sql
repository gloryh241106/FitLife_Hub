USE CSDLNC_FITLIFE_HUB;
GO
/* P2.09 - usp_KB05_Base: tỷ lệ lấp đầy theo khung giờ, chi nhánh (CN24). Người làm: Hoang. Review: Trung.
   Thứ tự chạy: sau toàn bộ DDL. Bản BASELINE, không index/partition/bảng tổng hợp.
   TyLeLapDay = Σ giây có mặt giao khung 1 giờ / (SucChuaToiDa x 3.600) x 100. Lượt chưa có ThoiGianRa không vào tỷ lệ,
   chỉ đếm ở SoLuotThieuGioRa theo khung của giờ vào (GT01, GT04). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB05_Base
    @TuNgay  DATE,
    @DenNgay DATE,              -- nửa mở: [@TuNgay, @DenNgay)
    @MaCN    VARCHAR(20) = NULL -- NULL = tất cả chi nhánh
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay >= @DenNgay
        THROW 50050, N'KB05: @TuNgay phải nhỏ hơn @DenNgay.', 1;

    DECLARE @Tu  DATETIME2(0) = CAST(@TuNgay  AS DATETIME2(0));
    DECLARE @Den DATETIME2(0) = CAST(@DenNgay AS DATETIME2(0));
    DECLARE @Goc DATETIME2(0) = '1900-01-01';
    -- GIẢ ĐỊNH: một lượt có mặt kéo dài tối đa 24 giờ (cận dưới ThoiGianVao >= @Tu - 24h); lượt dài hơn bị bỏ sót phần giao.
    DECLARE @MaxGioCoMat INT = 24;

    ;WITH
    SoGio AS (   -- độ lệch giờ so với giờ vào: 0..24
        SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),
                              (13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23),(24)) v(n)
    ),
    GioTrongNgay AS (
        SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),
                              (13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)) v(n)
    ),
    SoNgay AS (
        SELECT TOP (DATEDIFF(DAY, @TuNgay, @DenNgay))
               DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1, @TuNgay) AS Ngay
        FROM sys.all_columns a CROSS JOIN sys.all_columns b
    ),
    Luot AS (   -- Q02: lượt có giờ ra giao kỳ
        SELECT c.MaCN, c.ThoiGianVao, c.ThoiGianRa,
               DATEADD(HOUR, DATEDIFF(HOUR, @Goc, c.ThoiGianVao), @Goc) AS DauGioVao
        FROM dbo.CHECKIN c
        WHERE c.ThoiGianRa IS NOT NULL
          AND c.ThoiGianVao >= DATEADD(HOUR, -@MaxGioCoMat, @Tu)
          AND c.ThoiGianVao <  @Den
          AND c.ThoiGianRa  >  @Tu
          AND (@MaCN IS NULL OR c.MaCN = @MaCN)
    ),
    Khung AS (  -- Q03: tách mỗi lượt theo khung giờ nó chạm tới
        SELECT l.MaCN, l.ThoiGianVao, l.ThoiGianRa,
               DATEADD(HOUR, s.n, l.DauGioVao) AS DauKhung
        FROM Luot l
        CROSS APPLY SoGio s
        WHERE DATEADD(HOUR, s.n, l.DauGioVao) < l.ThoiGianRa
    ),
    CoMat AS (  -- Q04: gom theo (MaCN, ngày, giờ), chỉ khung trong kỳ
        SELECT k.MaCN,
               CAST(k.DauKhung AS DATE)       AS Ngay,
               DATEPART(HOUR, k.DauKhung)     AS Gio,
               SUM(DATEDIFF(SECOND,
                            CASE WHEN k.ThoiGianVao > k.DauKhung THEN k.ThoiGianVao ELSE k.DauKhung END,
                            CASE WHEN k.ThoiGianRa  < DATEADD(HOUR, 1, k.DauKhung) THEN k.ThoiGianRa
                                 ELSE DATEADD(HOUR, 1, k.DauKhung) END)) AS TongGiay
        FROM Khung k
        WHERE k.DauKhung >= @Tu AND k.DauKhung < @Den
        GROUP BY k.MaCN, CAST(k.DauKhung AS DATE), DATEPART(HOUR, k.DauKhung)
    ),
    ThieuRa AS ( -- Q05: lượt thiếu giờ ra, theo khung của giờ vào
        SELECT c.MaCN, CAST(c.ThoiGianVao AS DATE) AS Ngay, DATEPART(HOUR, c.ThoiGianVao) AS Gio,
               COUNT(*) AS SoLuot
        FROM dbo.CHECKIN c
        WHERE c.ThoiGianRa IS NULL
          AND c.ThoiGianVao >= @Tu AND c.ThoiGianVao < @Den
          AND (@MaCN IS NULL OR c.MaCN = @MaCN)
        GROUP BY c.MaCN, CAST(c.ThoiGianVao AS DATE), DATEPART(HOUR, c.ThoiGianVao)
    )
    -- Q01 + lưới (chi nhánh x ngày x giờ mở cửa): khung không có ai vẫn hiện, tỷ lệ 0
    SELECT cn.MaCN,
           cn.TenCN,
           d.Ngay,
           CAST(h.n AS TINYINT)                         AS Gio,
           ISNULL(cm.TongGiay, 0)                       AS TongGiayCoMat,
           cn.SucChuaToiDa,
           CAST(100.0 * ISNULL(cm.TongGiay, 0) / (cn.SucChuaToiDa * 3600.0) AS DECIMAL(6,2)) AS TyLeLapDay,
           ISNULL(tr.SoLuot, 0)                         AS SoLuotThieuGioRa
    FROM dbo.CHINHANH cn
    CROSS JOIN SoNgay d
    CROSS JOIN GioTrongNgay h
    LEFT JOIN CoMat   cm ON cm.MaCN = cn.MaCN AND cm.Ngay = d.Ngay AND cm.Gio = h.n
    LEFT JOIN ThieuRa tr ON tr.MaCN = cn.MaCN AND tr.Ngay = d.Ngay AND tr.Gio = h.n
    WHERE (@MaCN IS NULL OR cn.MaCN = @MaCN)
      -- GIẢ ĐỊNH: khung bắt đầu tại giờ chẵn, hiện nếu giờ bắt đầu nằm trong [GioMoCua, GioDongCua).
      AND TIMEFROMPARTS(h.n, 0, 0, 0, 0) >= cn.GioMoCua
      AND TIMEFROMPARTS(h.n, 0, 0, 0, 0) <  cn.GioDongCua
    ORDER BY cn.MaCN, d.Ngay, h.n;
END
GO
