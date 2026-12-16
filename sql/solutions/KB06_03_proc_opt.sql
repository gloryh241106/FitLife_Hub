USE CSDLNC_FITLIFE_HUB;
GO
/* P3.07 - Bảng tổng hợp TH_DOANHTHU_NGAY (KB06, Bảng 17, Q09/Q10; dẫn xuất, ngoài 18 quan hệ GĐ1). Người làm: Hoang. Review: Son.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12
   Thứ tự: sau KB06_01/02; phần proc ở dưới cùng file. Một dòng cho mỗi (ngày thanh toán, chi nhánh bán) có hóa đơn Thành công; chỉ
   usp_KB06_CapNhatTongHop ghi bảng này (không trigger, không thêm chi phí cho đường ghi nền KB03). Chỉ tạo nếu chưa có.
   GIẢ ĐỊNH: ngày/chi nhánh không có hóa đơn Thành công thì không có dòng (như Base); DoanhThu >= 0 (TyLeGiamGia tối đa 100%). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.CHINHANH', N'U') IS NULL
    THROW 50086, N'KB06_03: chưa có dbo.CHINHANH (chạy DDL trước).', 1;
GO

IF OBJECT_ID(N'dbo.TH_DOANHTHU_NGAY', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TH_DOANHTHU_NGAY (
        Ngay        DATE          NOT NULL,   -- ngày của ThoiDiemThanhToan
        MaCN        VARCHAR(20)   NOT NULL,   -- chi nhánh bán (HOADON.MaCN)
        DoanhThu    DECIMAL(19,0) NOT NULL,
        SoHoaDon    INT           NOT NULL,
        MocCapNhat  DATETIME2(0)  NOT NULL,   -- lần làm mới gần nhất của dòng này
        CONSTRAINT PK_TH_DOANHTHU_NGAY PRIMARY KEY CLUSTERED (Ngay, MaCN),
        CONSTRAINT FK_TH_DOANHTHU_NGAY_CHINHANH FOREIGN KEY (MaCN) REFERENCES dbo.CHINHANH (MaCN),
        CONSTRAINT CK_TH_DOANHTHU_NGAY_DoanhThu CHECK (DoanhThu >= 0),
        CONSTRAINT CK_TH_DOANHTHU_NGAY_SoHoaDon CHECK (SoHoaDon >= 0)
    );
    PRINT N'KB06_03: đã tạo TH_DOANHTHU_NGAY.';
END
ELSE
    PRINT N'KB06_03: TH_DOANHTHU_NGAY đã có, giữ nguyên.';
GO

/* ======================================================================== */
/* P3.07 - fn_KB06_DoanhThuNgay, usp_KB06_CapNhatTongHop, usp_KB06_Opt, usp_KB06_BanChay_Opt (CN25). Người làm: Hoang. Review: Son.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12
   Thứ tự: sau KB06_01/02 và bảng TH_DOANHTHU_NGAY ở trên. Chạy lại được (CREATE OR ALTER). Cùng quy tắc doanh thu với usp_KB06_Base; Opt trả cùng tập kết
   quả, cột, thứ tự như Base.
   - TH_DOANHTHU_NGAY do usp_KB06_CapNhatTongHop làm mới (xóa rồi chèn lại, idempotent, không trigger); proc thanh toán KB03/KB08
     không phải sửa. Khi trạng thái Thành công bị đổi hồi tố, gọi lại cho ngày thanh toán cũ ("Hủy" hiểu là không Thành công).
   - Chỉ ghi ngày < hôm nay (dòng một phần của hôm nay sẽ bị tin là đầy đủ vào ngày mai). Opt đọc bảng cho ngày < hôm nay và tính
     trực tiếp phần còn lại; chỉ tin bảng trong [MIN(Ngay), MAX(Ngay)], nên bảng chưa làm mới tới gần đây vẫn cho kết quả đúng.
     Làm mới theo khoảng LIÊN TỤC.
   - Loại partition: truy vấn trực tiếp thêm NgayLapHoaDon >= DATEADD(DAY, -@CuaSoNgay, @Tu) AND NgayLapHoaDon < @Den.
     GIẢ ĐỊNH: 0 <= ThoiDiemThanhToan - NgayLapHoaDon <= @CuaSoNgay (mặc định 31, kiểm bằng KB06_doi_chieu.sql); NULL tắt điều kiện.
   - Khóa: làm mới dùng sp_getapplock + DELETE/INSERT một giao dịch. Nếu KB08 đã bật ALLOW_SNAPSHOT_ISOLATION thì làm mới và báo cáo
     Opt đọc theo SNAPSHOT (không đổi mức cô lập khi người gọi đã mở giao dịch).
   - Tham số kỹ thuật cuối chữ ký (có mặc định): @CuaSoNgay, @HomNay (NULL = hôm nay, để thử), @DungBangTongHop (0 = chỉ partition + index, P3.18).
   GIẢ ĐỊNH: @MaCN không tồn tại trả tập rỗng như Base (không báo lỗi). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Nguồn dùng chung: doanh thu theo (ngày thanh toán, chi nhánh) của hóa đơn Thành công trong [@TuNgay, @DenNgay)
CREATE OR ALTER FUNCTION dbo.fn_KB06_DoanhThuNgay
(
    @TuNgay    DATE,
    @DenNgay   DATE,
    @MaCN      VARCHAR(20),   -- NULL = tất cả
    @CuaSoNgay INT            -- NULL = không thêm điều kiện NgayLapHoaDon
)
RETURNS TABLE
AS
RETURN
(
    WITH HD AS (
        SELECT h.MaHoaDon, h.MaCN, CAST(h.ThoiDiemThanhToan AS DATE) AS Ngay
        FROM dbo.HOADON h
        WHERE h.KetQuaThanhToan = N'Thành công'
          AND h.ThoiDiemThanhToan >= CAST(@TuNgay  AS DATETIME2(0))
          AND h.ThoiDiemThanhToan <  CAST(@DenNgay AS DATETIME2(0))
          AND (@MaCN IS NULL OR h.MaCN = @MaCN)
          AND (@CuaSoNgay IS NULL
               OR (h.NgayLapHoaDon >= DATEADD(DAY, -@CuaSoNgay, CAST(@TuNgay AS DATETIME2(0)))
                   AND h.NgayLapHoaDon < CAST(@DenNgay AS DATETIME2(0))))
    ),
    TienHD AS (
        SELECT hd.MaHoaDon, hd.MaCN, hd.Ngay,
               ISNULL(SUM(ct.SoLuong * ct.DonGia
                          - ROUND(CAST(ct.SoLuong AS DECIMAL(19,2)) * ct.DonGia * ct.TyLeGiamGia / 100.0, 0)), 0) AS TongTien
        FROM HD hd
        LEFT JOIN dbo.CHITIET_HOADON ct ON ct.MaHoaDon = hd.MaHoaDon
        GROUP BY hd.MaHoaDon, hd.MaCN, hd.Ngay
    )
    SELECT Ngay, MaCN,
           CAST(SUM(TongTien) AS DECIMAL(19,0)) AS DoanhThu,
           COUNT(*)                             AS SoHoaDon
    FROM TienHD
    GROUP BY Ngay, MaCN
);
GO

-- Q09: làm mới TH_DOANHTHU_NGAY cho [@TuNgay, @DenNgay), chỉ ngày < hôm nay; idempotent
CREATE OR ALTER PROCEDURE dbo.usp_KB06_CapNhatTongHop
    @TuNgay    DATE,
    @DenNgay   DATE,                -- nửa mở
    @CuaSoNgay INT  = 31,
    @HomNay    DATE = NULL          -- NULL = hôm nay; chỉ để thử
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay >= @DenNgay
        THROW 50064, N'KB06: @TuNgay phải nhỏ hơn @DenNgay.', 1;
    IF @CuaSoNgay IS NOT NULL AND @CuaSoNgay < 0
        THROW 50066, N'KB06: @CuaSoNgay không được âm.', 1;

    -- XACT_ABORT bật SAU các THROW kiểm tham số (nếu bật trước, lỗi tham số hủy cả giao dịch của người gọi).
    SET XACT_ABORT ON;

    DECLARE @Hom DATE = ISNULL(@HomNay, CAST(SYSDATETIME() AS DATE));
    DECLARE @DenThucTe DATE = CASE WHEN @DenNgay < @Hom THEN @DenNgay ELSE @Hom END;  -- không ghi ngày chưa đóng
    DECLARE @Xoa INT = 0, @Chen INT = 0, @MoTran BIT = 0;

    IF @TuNgay >= @DenThucTe
    BEGIN
        SELECT @TuNgay AS TuNgay, @DenThucTe AS DenNgayThucTe, @Xoa AS SoDongXoa, @Chen AS SoDongChen;
        RETURN;
    END

    IF @@TRANCOUNT = 0 AND EXISTS (SELECT 1 FROM sys.databases WHERE database_id = DB_ID() AND snapshot_isolation_state = 1)
        SET TRANSACTION ISOLATION LEVEL SNAPSHOT;   -- đọc nguồn theo phiên bản dòng, không chặn Q06-Q08
    IF @@TRANCOUNT = 0
    BEGIN
        BEGIN TRAN;
        SET @MoTran = 1;
    END

    BEGIN TRY
        DECLARE @rc INT;
        EXEC @rc = sys.sp_getapplock @Resource = N'KB06_CapNhatTongHop', @LockMode = N'Exclusive',
                                     @LockOwner = N'Transaction', @LockTimeout = 30000;
        IF @rc < 0 THROW 50068, N'KB06: không lấy được khóa làm mới (đang có lần làm mới khác).', 1;

        DECLARE @Now DATETIME2(0) = SYSDATETIME();

        DELETE dbo.TH_DOANHTHU_NGAY WHERE Ngay >= @TuNgay AND Ngay < @DenThucTe;
        SET @Xoa = @@ROWCOUNT;

        INSERT dbo.TH_DOANHTHU_NGAY (Ngay, MaCN, DoanhThu, SoHoaDon, MocCapNhat)
        SELECT f.Ngay, f.MaCN, f.DoanhThu, f.SoHoaDon, @Now
        FROM dbo.fn_KB06_DoanhThuNgay(@TuNgay, @DenThucTe, NULL, @CuaSoNgay) f
        OPTION (RECOMPILE);
        SET @Chen = @@ROWCOUNT;

        IF @MoTran = 1 COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @MoTran = 1 AND XACT_STATE() <> 0 ROLLBACK TRAN;
        THROW;
    END CATCH

    SELECT @TuNgay AS TuNgay, @DenThucTe AS DenNgayThucTe, @Xoa AS SoDongXoa, @Chen AS SoDongChen;
END
GO

-- Báo cáo doanh thu: cùng chữ ký/kết quả với usp_KB06_Base (+ tham số kỹ thuật cuối)
CREATE OR ALTER PROCEDURE dbo.usp_KB06_Opt
    @TuNgay          DATE,
    @DenNgay         DATE,
    @MaCN            VARCHAR(20) = NULL,
    @MucGom          CHAR(1)     = 'M',
    @CuaSoNgay       INT         = 31,
    @HomNay          DATE        = NULL,
    @DungBangTongHop BIT         = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay >= @DenNgay
        THROW 50064, N'KB06: @TuNgay phải nhỏ hơn @DenNgay.', 1;
    IF @MucGom IS NULL OR @MucGom NOT IN ('D', 'M')
        THROW 50065, N'KB06: @MucGom chỉ nhận ''D'' (ngày) hoặc ''M'' (tháng).', 1;
    IF @CuaSoNgay IS NOT NULL AND @CuaSoNgay < 0
        THROW 50066, N'KB06: @CuaSoNgay không được âm.', 1;

    -- XACT_ABORT bật SAU các THROW kiểm tham số (như trên).
    SET XACT_ABORT ON;

    DECLARE @Hom DATE = ISNULL(@HomNay, CAST(SYSDATETIME() AS DATE));
    DECLARE @MoTran BIT = 0;

    -- Một giao dịch SNAPSHOT cho cả hai phần (nếu KB08 đã bật ALLOW_SNAPSHOT_ISOLATION).
    IF @@TRANCOUNT = 0 AND EXISTS (SELECT 1 FROM sys.databases WHERE database_id = DB_ID() AND snapshot_isolation_state = 1)
    BEGIN
        SET TRANSACTION ISOLATION LEVEL SNAPSHOT;
        BEGIN TRAN;
        SET @MoTran = 1;
    END

    BEGIN TRY
        CREATE TABLE #Ngay (Ngay DATE NOT NULL, MaCN VARCHAR(20) COLLATE DATABASE_DEFAULT NOT NULL, DoanhThu DECIMAL(19,0) NOT NULL, SoHoaDon INT NOT NULL);

        -- [@TuTH, @DenTH) đọc từ bảng tổng hợp; [@TuNgay,@TuTH) và [@DenTH,@DenNgay) tính trực tiếp.
        DECLARE @TuTH DATE = @TuNgay, @DenTH DATE = @TuNgay, @MinTH DATE, @MaxTH DATE;
        IF @DungBangTongHop = 1
        BEGIN
            SELECT @MinTH = MIN(Ngay), @MaxTH = MAX(Ngay) FROM dbo.TH_DOANHTHU_NGAY;
            IF @MinTH IS NOT NULL
            BEGIN
                SET @TuTH  = CASE WHEN @MinTH > @TuNgay THEN @MinTH ELSE @TuNgay END;
                SET @DenTH = @DenNgay;
                IF @DenTH > @Hom SET @DenTH = @Hom;                                 -- hôm nay chưa đóng
                IF @DenTH > DATEADD(DAY, 1, @MaxTH) SET @DenTH = DATEADD(DAY, 1, @MaxTH);  -- chưa làm mới tới đó
            END
            IF @MinTH IS NULL OR @TuTH >= @DenTH
            BEGIN
                SET @TuTH = @TuNgay;
                SET @DenTH = @TuNgay;
            END
        END

        IF @DenTH > @TuTH
            INSERT #Ngay (Ngay, MaCN, DoanhThu, SoHoaDon)
            SELECT t.Ngay, t.MaCN, t.DoanhThu, t.SoHoaDon
            FROM dbo.TH_DOANHTHU_NGAY t
            WHERE t.Ngay >= @TuTH AND t.Ngay < @DenTH
              AND (@MaCN IS NULL OR t.MaCN = @MaCN);

        IF @TuTH > @TuNgay
            INSERT #Ngay (Ngay, MaCN, DoanhThu, SoHoaDon)
            SELECT f.Ngay, f.MaCN, f.DoanhThu, f.SoHoaDon
            FROM dbo.fn_KB06_DoanhThuNgay(@TuNgay, @TuTH, @MaCN, @CuaSoNgay) f
            OPTION (RECOMPILE);

        IF @DenNgay > @DenTH
            INSERT #Ngay (Ngay, MaCN, DoanhThu, SoHoaDon)
            SELECT f.Ngay, f.MaCN, f.DoanhThu, f.SoHoaDon
            FROM dbo.fn_KB06_DoanhThuNgay(@DenTH, @DenNgay, @MaCN, @CuaSoNgay) f
            OPTION (RECOMPILE);

        ;WITH K AS (
            SELECT CASE WHEN @MucGom = 'D' THEN n.Ngay
                        ELSE DATEFROMPARTS(YEAR(n.Ngay), MONTH(n.Ngay), 1) END AS Ky,
                   n.MaCN, n.DoanhThu, n.SoHoaDon
            FROM #Ngay n
        ),
        G AS (
            SELECT Ky, MaCN,
                   CAST(SUM(DoanhThu) AS DECIMAL(19,0)) AS DoanhThu,
                   SUM(SoHoaDon)                        AS SoHoaDon,
                   GROUPING(MaCN)                       AS LaTongCongTy
            FROM K
            GROUP BY Ky, ROLLUP (MaCN)
        )
        SELECT g.Ky, g.MaCN,
               CASE WHEN g.LaTongCongTy = 1 THEN N'Toàn công ty' ELSE cn.TenCN END AS TenCN,
               g.DoanhThu, g.SoHoaDon
        FROM G g
        LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = g.MaCN
        WHERE g.LaTongCongTy = 0 OR @MaCN IS NULL
        ORDER BY g.Ky, g.LaTongCongTy, g.MaCN;

        IF @MoTran = 1 COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @MoTran = 1 AND XACT_STATE() <> 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END
GO

-- Q05 bán chạy: truy vấn trực tiếp với index mới và điều kiện loại partition; kết quả = usp_KB06_BanChay_Base
CREATE OR ALTER PROCEDURE dbo.usp_KB06_BanChay_Opt
    @TuNgay    DATE,
    @DenNgay   DATE,
    @MaCN      VARCHAR(20) = NULL,
    @Top       INT         = 10,
    @CuaSoNgay INT         = 31
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay >= @DenNgay
        THROW 50062, N'KB06: @TuNgay phải nhỏ hơn @DenNgay.', 1;
    IF @Top IS NULL OR @Top <= 0
        THROW 50063, N'KB06: @Top phải dương.', 1;
    IF @CuaSoNgay IS NOT NULL AND @CuaSoNgay < 0
        THROW 50066, N'KB06: @CuaSoNgay không được âm.', 1;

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
      AND (@CuaSoNgay IS NULL
           OR (h.NgayLapHoaDon >= DATEADD(DAY, -@CuaSoNgay, @Tu) AND h.NgayLapHoaDon < @Den))
    GROUP BY CASE WHEN ct.MaGoi IS NOT NULL THEN N'Gói' ELSE N'Sản phẩm' END,
             COALESCE(ct.MaGoi, ct.MaSP), COALESCE(g.TenGoi, sp.TenSP)
    ORDER BY DoanhThu DESC, Ma
    OPTION (RECOMPILE);
END
GO
