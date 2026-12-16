USE CSDLNC_FITLIFE_HUB;
GO
/* P2.09 - usp_KB06_Base, usp_KB06_BanChay_Base: doanh thu theo tháng và bán chạy (CN25). Người làm: Hoang. Review: Trung.
   Thứ tự chạy: sau toàn bộ DDL. Bản BASELINE, không index/partition/bảng tổng hợp.
   Quy tắc (GĐ1 4.3.7): chỉ hóa đơn Thành công, theo ThoiDiemThanhToan và HOADON.MaCN, mỗi dòng đóng góp một lần:
   ThanhTienDong = SoLuong x DonGia - ROUND(SoLuong x DonGia x TyLeGiamGia / 100, 0) (0,5 làm tròn lên với số dương). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB06_Base
    @TuNgay  DATE,
    @DenNgay DATE,                 -- nửa mở: [@TuNgay, @DenNgay) theo ThoiDiemThanhToan
    @MaCN    VARCHAR(20) = NULL,   -- NULL = tất cả chi nhánh + dòng toàn công ty
    @MucGom  CHAR(1)     = 'M'     -- 'D' = theo ngày, 'M' = theo tháng
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay >= @DenNgay
        THROW 50060, N'KB06: @TuNgay phải nhỏ hơn @DenNgay.', 1;
    IF @MucGom IS NULL OR @MucGom NOT IN ('D', 'M')
        THROW 50061, N'KB06: @MucGom chỉ nhận ''D'' (ngày) hoặc ''M'' (tháng).', 1;

    DECLARE @Tu  DATETIME2(0) = CAST(@TuNgay  AS DATETIME2(0));
    DECLARE @Den DATETIME2(0) = CAST(@DenNgay AS DATETIME2(0));

    ;WITH
    HD AS (   -- Q02: hóa đơn thành công trong kỳ
        SELECT h.MaHoaDon, h.MaCN, h.ThoiDiemThanhToan
        FROM dbo.HOADON h
        WHERE h.KetQuaThanhToan = N'Thành công'
          AND h.ThoiDiemThanhToan >= @Tu
          AND h.ThoiDiemThanhToan <  @Den
          AND (@MaCN IS NULL OR h.MaCN = @MaCN)
    ),
    TienHD AS (   -- Q03: tổng tiền mỗi hóa đơn
        SELECT hd.MaHoaDon, hd.MaCN,
               CASE WHEN @MucGom = 'D' THEN CAST(hd.ThoiDiemThanhToan AS DATE)
                    ELSE DATEFROMPARTS(YEAR(hd.ThoiDiemThanhToan), MONTH(hd.ThoiDiemThanhToan), 1) END AS Ky,
               ISNULL(SUM(ct.SoLuong * ct.DonGia
                          - ROUND(CAST(ct.SoLuong AS DECIMAL(19,2)) * ct.DonGia * ct.TyLeGiamGia / 100.0, 0)), 0) AS TongTien
        FROM HD hd
        LEFT JOIN dbo.CHITIET_HOADON ct ON ct.MaHoaDon = hd.MaHoaDon
        GROUP BY hd.MaHoaDon, hd.MaCN, hd.ThoiDiemThanhToan
    ),
    G AS (   -- Q04: gom theo (kỳ, chi nhánh) và tổng công ty (ROLLUP)
        SELECT Ky, MaCN,
               CAST(SUM(TongTien) AS DECIMAL(19,0)) AS DoanhThu,
               COUNT(*)                             AS SoHoaDon,
               GROUPING(MaCN)                       AS LaTongCongTy
        FROM TienHD
        GROUP BY Ky, ROLLUP (MaCN)
    )
    SELECT g.Ky, g.MaCN,
           CASE WHEN g.LaTongCongTy = 1 THEN N'Toàn công ty' ELSE cn.TenCN END AS TenCN,
           g.DoanhThu, g.SoHoaDon
    FROM G g
    LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = g.MaCN
    WHERE g.LaTongCongTy = 0 OR @MaCN IS NULL      -- lọc 1 chi nhánh thì không cần dòng tổng
    ORDER BY g.Ky, g.LaTongCongTy, g.MaCN;
END
GO

-- Q05: bán chạy theo gói/sản phẩm trong kỳ, xếp theo doanh thu
CREATE OR ALTER PROCEDURE dbo.usp_KB06_BanChay_Base
    @TuNgay  DATE,
    @DenNgay DATE,
    @MaCN    VARCHAR(20) = NULL,
    @Top     INT         = 10
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay >= @DenNgay
        THROW 50062, N'KB06: @TuNgay phải nhỏ hơn @DenNgay.', 1;
    IF @Top IS NULL OR @Top <= 0
        THROW 50063, N'KB06: @Top phải dương.', 1;

    DECLARE @Tu  DATETIME2(0) = CAST(@TuNgay  AS DATETIME2(0));
    DECLARE @Den DATETIME2(0) = CAST(@DenNgay AS DATETIME2(0));

    SELECT TOP (@Top)
           CASE WHEN ct.MaGoi IS NOT NULL THEN N'Gói' ELSE N'Sản phẩm' END AS Loai,
           COALESCE(ct.MaGoi, ct.MaSP)    AS Ma,
           COALESCE(g.TenGoi, sp.TenSP)   AS Ten,
           SUM(ct.SoLuong)                AS SoLuong,
           CAST(SUM(ct.SoLuong * ct.DonGia
                    - ROUND(CAST(ct.SoLuong AS DECIMAL(19,2)) * ct.DonGia * ct.TyLeGiamGia / 100.0, 0))
                AS DECIMAL(19,0))         AS DoanhThu
    FROM dbo.HOADON h
    JOIN dbo.CHITIET_HOADON ct ON ct.MaHoaDon = h.MaHoaDon
    LEFT JOIN dbo.GOIDICHVU g  ON g.MaGoi = ct.MaGoi
    LEFT JOIN dbo.SANPHAM   sp ON sp.MaSP = ct.MaSP
    WHERE h.KetQuaThanhToan = N'Thành công'
      AND h.ThoiDiemThanhToan >= @Tu
      AND h.ThoiDiemThanhToan <  @Den
      AND (@MaCN IS NULL OR h.MaCN = @MaCN)
    GROUP BY CASE WHEN ct.MaGoi IS NOT NULL THEN N'Gói' ELSE N'Sản phẩm' END,
             COALESCE(ct.MaGoi, ct.MaSP), COALESCE(g.TenGoi, sp.TenSP)
    ORDER BY DoanhThu DESC, Ma;
END
GO
