USE CSDLNC_FITLIFE_HUB;
GO
/* P3.06 - Đối chiếu usp_KB07_Opt với Base, tính tháng idempotent, cách tính SAI, P3.18 (JOIN-range vs OUTER APPLY). Người làm: Hoang. Review: Trung.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU KHI CHẠY KB07_01..02 của sql/solutions; cần thêm KB07_01_proc_base.sql.
   Chạy trên CSDL đã nạp dữ liệu (P2.07), một batch, in PASS/FAIL và TỔNG KẾT. GHI vào TH_HOAHONG_* của tháng kiểm (usp_KB07_TinhThang).
     (1) Opt = Base: số dòng, EXCEPT hai chiều, thứ tự, cả hai result set; đường tính trực tiếp, đường đọc bảng, kỳ lẻ, lọc @MaPT, đơn giá khác.
     (2) TinhThang chạy 2 lần: số dòng và tổng không đổi; Σ SoBuoi + buổi thiếu căn cứ = tổng buổi hoàn thành.
     (3) PT chuyển chi nhánh: cách đúng khác cách SAI (usp_KB07_SaiChiNhanhHienTai).
     (4) P3.18: Opt_Apply cho cùng kết quả như Base (so ở mục 1) và đo Base / Opt / Opt_Apply bằng STATISTICS IO, TIME (@DoLuong = 0 để bỏ đo).
   GIẢ ĐỊNH: tháng kiểm 11/2026, đơn giá 100.000 VNĐ/buổi (GT12); sửa @Thang nếu cần. */
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DECLARE @Thang   DATE          = '2026-11-01';
DECLARE @Don     DECIMAL(19,0) = 100000;
DECLARE @DoLuong BIT           = 1;          -- 1 = chạy phần đo STATISTICS IO/TIME (mục 4)

DECLARE @Tu  DATETIME2(0) = CAST(@Thang AS DATETIME2(0));
DECLARE @Den DATETIME2(0) = DATEADD(MONTH, 1, @Tu);

CREATE TABLE #KQ (Ca NVARCHAR(200), KyVong NVARCHAR(100), ThucTe NVARCHAR(100));

-- Gom kết quả hai proc: Src = 'B' (Base) hoặc 'O' (Opt/Opt_Apply); CaId = số ca; Seq giữ thứ tự dòng.
CREATE TABLE #RS1 (Src CHAR(1) NULL, CaId INT NULL, Seq INT IDENTITY(1,1),
                   MaPT VARCHAR(20) COLLATE DATABASE_DEFAULT, HoTen NVARCHAR(100) COLLATE DATABASE_DEFAULT, MaCNCongTac VARCHAR(20) COLLATE DATABASE_DEFAULT, TenCN NVARCHAR(150) COLLATE DATABASE_DEFAULT,
                   SoBuoi INT, SoBuoiDayNoiKhac INT, TienHoaHong DECIMAL(19,0));
CREATE TABLE #RS2 (Src CHAR(1) NULL, CaId INT NULL, Seq INT IDENTITY(1,1),
                   MaLichHen BIGINT, MaPT VARCHAR(20) COLLATE DATABASE_DEFAULT, MaCNDay VARCHAR(20) COLLATE DATABASE_DEFAULT, ThoiGianBatDau DATETIME2(0), SoKhoangKhop INT);

BEGIN TRY

------------------------------------------------------------------------------
-- 0. Điều kiện cần
------------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.usp_KB07_Base') IS NULL OR OBJECT_ID(N'dbo.usp_KB07_Opt') IS NULL
   OR OBJECT_ID(N'dbo.usp_KB07_Opt_Apply') IS NULL OR OBJECT_ID(N'dbo.usp_KB07_TinhThang') IS NULL
   OR OBJECT_ID(N'dbo.usp_KB07_SaiChiNhanhHienTai') IS NULL OR OBJECT_ID(N'dbo.TH_HOAHONG_THANG') IS NULL
    THROW 50099, N'KB07_doi_chieu: thiếu proc/bảng (cần baseline KB07 và KB07_01..02).', 1;

DECLARE @TongBuoi INT;
SELECT @TongBuoi = COUNT(*) FROM dbo.LICHHEN
WHERE TrangThai = N'Đã hoàn thành' AND ThoiGianBatDau >= @Tu AND ThoiGianBatDau < @Den;
DECLARE @CoIdx NVARCHAR(10) = N'KHÔNG CÓ';
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.LICHHEN') AND name = N'IX_LICHHEN_ThoiGianBatDau') SET @CoIdx = N'CÓ';
PRINT CONCAT(N'Kỳ kiểm [', CONVERT(VARCHAR(19), @Tu, 120), N', ', CONVERT(VARCHAR(19), @Den, 120), N'): ',
             @TongBuoi, N' buổi đã hoàn thành trong LICHHEN; chỉ mục IX_LICHHEN_ThoiGianBatDau ', @CoIdx, N'.');
INSERT #KQ SELECT N'0. Kỳ kiểm có dữ liệu (buổi hoàn thành > 0)', N'CO', CASE WHEN @TongBuoi > 0 THEN N'CO' ELSE N'KHONG' END;

------------------------------------------------------------------------------
-- 2. (làm trước để bảng tổng hợp sẵn sàng cho mục 1) TinhThang chạy 2 lần: không nhân đôi
------------------------------------------------------------------------------
DECLARE @n1 INT, @s1 BIGINT, @t1 DECIMAL(19,0), @k1 INT, @n2 INT, @s2 BIGINT, @t2 DECIMAL(19,0), @k2 INT;

EXEC dbo.usp_KB07_TinhThang @Thang = @Thang, @DonGiaBuoi = @Don;
SELECT @n1 = COUNT(*), @s1 = ISNULL(SUM(CAST(SoBuoi AS BIGINT)), 0), @t1 = ISNULL(SUM(TienHoaHong), 0)
FROM dbo.TH_HOAHONG_THANG WHERE Thang = @Thang;
SELECT @k1 = COUNT(*) FROM dbo.TH_HOAHONG_THIEUCANCU WHERE Thang = @Thang;

EXEC dbo.usp_KB07_TinhThang @Thang = @Thang, @DonGiaBuoi = @Don;
SELECT @n2 = COUNT(*), @s2 = ISNULL(SUM(CAST(SoBuoi AS BIGINT)), 0), @t2 = ISNULL(SUM(TienHoaHong), 0)
FROM dbo.TH_HOAHONG_THANG WHERE Thang = @Thang;
SELECT @k2 = COUNT(*) FROM dbo.TH_HOAHONG_THIEUCANCU WHERE Thang = @Thang;

PRINT CONCAT(N'TinhThang lần 1: ', @n1, N' dòng, ', @s1, N' buổi, ', @t1, N' VNĐ, ', @k1, N' buổi thiếu căn cứ.');
PRINT CONCAT(N'TinhThang lần 2: ', @n2, N' dòng, ', @s2, N' buổi, ', @t2, N' VNĐ, ', @k2, N' buổi thiếu căn cứ.');
INSERT #KQ SELECT N'2a. TinhThang 2 lần: số dòng, Σ SoBuoi, Σ TienHoaHong, số buổi thiếu không đổi',
       CONCAT(@n1, N'|', @s1, N'|', @t1, N'|', @k1), CONCAT(@n2, N'|', @s2, N'|', @t2, N'|', @k2);
INSERT #KQ SELECT N'2b. Σ SoBuoi + buổi thiếu căn cứ = tổng buổi hoàn thành trong kỳ', CAST(@TongBuoi AS NVARCHAR(20)), CAST(@s2 + @k2 AS NVARCHAR(20));
INSERT #KQ SELECT N'2c. Σ TienHoaHong = Σ SoBuoi x đơn giá', CAST(@s2 * @Don AS NVARCHAR(30)), CAST(@t2 AS NVARCHAR(30));
INSERT #KQ SELECT N'2d. Bảng tổng hợp có dòng cho tháng kiểm (đường đọc bảng sẽ được dùng)', N'CO', CASE WHEN @n2 + @k2 > 0 THEN N'CO' ELSE N'KHONG' END;

------------------------------------------------------------------------------
-- 1. usp_KB07_Opt (và Opt_Apply) = usp_KB07_Base
------------------------------------------------------------------------------
-- PT chuyển chi nhánh trong kỳ: có khoảng công tác mở trong (@Tu, @Den) và đã có khoảng trước đó
-- COLLATE DATABASE_DEFAULT: tránh lệch collation giữa tempdb và CSDL.
CREATE TABLE #Moved (MaPT VARCHAR(20) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY);
INSERT #Moved (MaPT)
SELECT DISTINCT lc.MaNhanVien
FROM dbo.LICHSU_CONGTAC lc
WHERE lc.ThoiDiemBatDau > @Tu AND lc.ThoiDiemBatDau < @Den
  AND EXISTS (SELECT 1 FROM dbo.LICHSU_CONGTAC x WHERE x.MaNhanVien = lc.MaNhanVien AND x.ThoiDiemBatDau < lc.ThoiDiemBatDau);

DECLARE @PtChuyen VARCHAR(20);
SELECT TOP (1) @PtChuyen = m.MaPT FROM #Moved m
ORDER BY (SELECT COUNT(*) FROM dbo.LICHHEN l
          WHERE l.MaPT = m.MaPT AND l.TrangThai = N'Đã hoàn thành' AND l.ThoiGianBatDau >= @Tu AND l.ThoiGianBatDau < @Den) DESC,
         m.MaPT;
DECLARE @SoMoved0 INT;
SELECT @SoMoved0 = COUNT(*) FROM #Moved;
PRINT CONCAT(N'PT chuyển chi nhánh trong kỳ: ', @SoMoved0, N'; PT dùng cho ca lọc @MaPT: ', ISNULL(@PtChuyen, N'(không có)'), N'.');

CREATE TABLE #Ca (Id INT PRIMARY KEY, MoTa NVARCHAR(120), Kq TINYINT, CTu DATETIME2(0), CDen DATETIME2(0),
                  DungPt BIT, CDon DECIMAL(19,0), TenProc NVARCHAR(60), Extra NVARCHAR(60));
INSERT #Ca VALUES
 (1,  N'Tháng, tính trực tiếp, result set 1',                 1, @Tu, @Den, 0, @Don,   N'usp_KB07_Opt',       N', @DungBangTongHop = 0'),
 (2,  N'Tháng, tính trực tiếp, result set 2 (thiếu căn cứ)',  2, @Tu, @Den, 0, @Don,   N'usp_KB07_Opt',       N', @DungBangTongHop = 0'),
 (3,  N'Tháng, đọc bảng tổng hợp, result set 1',              1, @Tu, @Den, 0, @Don,   N'usp_KB07_Opt',       N''),
 (4,  N'Tháng, đọc bảng tổng hợp, result set 2',              2, @Tu, @Den, 0, @Don,   N'usp_KB07_Opt',       N''),
 (5,  N'Tháng, bảng tổng hợp, lọc @MaPT (PT chuyển), rs 1',   1, @Tu, @Den, 1, @Don,   N'usp_KB07_Opt',       N''),
 (6,  N'Tháng, bảng tổng hợp, lọc @MaPT (PT chuyển), rs 2',   2, @Tu, @Den, 1, @Don,   N'usp_KB07_Opt',       N''),
 (7,  N'Kỳ lẻ 05/11-20/11 (không dùng bảng), result set 1',   1, DATEADD(DAY, 4, @Tu), DATEADD(DAY, 19, @Tu), 0, @Don, N'usp_KB07_Opt', N''),
 (8,  N'Kỳ lẻ 05/11-20/11 (không dùng bảng), result set 2',   2, DATEADD(DAY, 4, @Tu), DATEADD(DAY, 19, @Tu), 0, @Don, N'usp_KB07_Opt', N''),
 (9,  N'P3.18 Opt_Apply (OUTER APPLY), result set 1',         1, @Tu, @Den, 0, @Don,   N'usp_KB07_Opt_Apply', N''),
 (10, N'P3.18 Opt_Apply (OUTER APPLY), result set 2',         2, @Tu, @Den, 0, @Don,   N'usp_KB07_Opt_Apply', N''),
 (11, N'P3.18 Opt_Apply, lọc @MaPT (PT chuyển), rs 1',        1, @Tu, @Den, 1, @Don,   N'usp_KB07_Opt_Apply', N''),
 (12, N'Đơn giá 150.000 khác đơn giá đã chốt (tính lại), rs 1', 1, @Tu, @Den, 0, 150000, N'usp_KB07_Opt',     N'');

DECLARE @i INT = 1, @n INT;
SELECT @n = COUNT(*) FROM #Ca;
DECLARE @Kq TINYINT, @CTu DATETIME2(0), @CDen DATETIME2(0), @DungPt BIT, @CDon DECIMAL(19,0), @TenProc NVARCHAR(60), @Extra NVARCHAR(60), @MoTa NVARCHAR(120);
DECLARE @Pt VARCHAR(20), @sql NVARCHAR(500);
DECLARE @cB INT, @cO INT, @e1 INT, @e2 INT, @e3 INT;

WHILE @i <= @n
BEGIN
    SELECT @Kq = Kq, @CTu = CTu, @CDen = CDen, @DungPt = DungPt, @CDon = CDon, @TenProc = TenProc, @Extra = Extra, @MoTa = MoTa
    FROM #Ca WHERE Id = @i;

    IF @DungPt = 1 AND @PtChuyen IS NULL
    BEGIN
        PRINT CONCAT(N'Ca ', @i, N' (', @MoTa, N') BỎ QUA: kỳ kiểm không có PT chuyển chi nhánh.');
        SET @i += 1;
        CONTINUE;
    END
    SET @Pt = CASE WHEN @DungPt = 1 THEN @PtChuyen END;

    SET @sql = N'EXEC dbo.' + @TenProc + N' @TuThoiDiem = @Tu, @DenThoiDiem = @Den, @MaPT = @Pt, @DonGiaBuoi = @Dg, @KetQua = @Kq' + @Extra;

    -- Base
    IF @Kq = 1
    BEGIN
        INSERT #RS1 (MaPT, HoTen, MaCNCongTac, TenCN, SoBuoi, SoBuoiDayNoiKhac, TienHoaHong)
        EXEC dbo.usp_KB07_Base @TuThoiDiem = @CTu, @DenThoiDiem = @CDen, @MaPT = @Pt, @DonGiaBuoi = @CDon, @KetQua = 1;
        UPDATE #RS1 SET Src = 'B', CaId = @i WHERE Src IS NULL;

        INSERT #RS1 (MaPT, HoTen, MaCNCongTac, TenCN, SoBuoi, SoBuoiDayNoiKhac, TienHoaHong)
        EXEC sp_executesql @sql, N'@Tu DATETIME2(0), @Den DATETIME2(0), @Pt VARCHAR(20), @Dg DECIMAL(19,0), @Kq TINYINT',
                           @Tu = @CTu, @Den = @CDen, @Pt = @Pt, @Dg = @CDon, @Kq = @Kq;
        UPDATE #RS1 SET Src = 'O', CaId = @i WHERE Src IS NULL;

        SELECT @cB = COUNT(CASE WHEN Src = 'B' THEN 1 END), @cO = COUNT(CASE WHEN Src = 'O' THEN 1 END) FROM #RS1 WHERE CaId = @i;
        SET @e1 = (SELECT COUNT(*) FROM (
                     SELECT MaPT, HoTen, MaCNCongTac, TenCN, SoBuoi, SoBuoiDayNoiKhac, TienHoaHong FROM #RS1 WHERE CaId = @i AND Src = 'B'
                     EXCEPT
                     SELECT MaPT, HoTen, MaCNCongTac, TenCN, SoBuoi, SoBuoiDayNoiKhac, TienHoaHong FROM #RS1 WHERE CaId = @i AND Src = 'O') x);
        SET @e2 = (SELECT COUNT(*) FROM (
                     SELECT MaPT, HoTen, MaCNCongTac, TenCN, SoBuoi, SoBuoiDayNoiKhac, TienHoaHong FROM #RS1 WHERE CaId = @i AND Src = 'O'
                     EXCEPT
                     SELECT MaPT, HoTen, MaCNCongTac, TenCN, SoBuoi, SoBuoiDayNoiKhac, TienHoaHong FROM #RS1 WHERE CaId = @i AND Src = 'B') x);
        SET @e3 = (SELECT COUNT(*) FROM (
                     SELECT ROW_NUMBER() OVER (ORDER BY Seq) AS rn, MaPT, MaCNCongTac, SoBuoi, TienHoaHong FROM #RS1 WHERE CaId = @i AND Src = 'B'
                     EXCEPT
                     SELECT ROW_NUMBER() OVER (ORDER BY Seq) AS rn, MaPT, MaCNCongTac, SoBuoi, TienHoaHong FROM #RS1 WHERE CaId = @i AND Src = 'O') x);
    END
    ELSE
    BEGIN
        INSERT #RS2 (MaLichHen, MaPT, MaCNDay, ThoiGianBatDau, SoKhoangKhop)
        EXEC dbo.usp_KB07_Base @TuThoiDiem = @CTu, @DenThoiDiem = @CDen, @MaPT = @Pt, @DonGiaBuoi = @CDon, @KetQua = 2;
        UPDATE #RS2 SET Src = 'B', CaId = @i WHERE Src IS NULL;

        INSERT #RS2 (MaLichHen, MaPT, MaCNDay, ThoiGianBatDau, SoKhoangKhop)
        EXEC sp_executesql @sql, N'@Tu DATETIME2(0), @Den DATETIME2(0), @Pt VARCHAR(20), @Dg DECIMAL(19,0), @Kq TINYINT',
                           @Tu = @CTu, @Den = @CDen, @Pt = @Pt, @Dg = @CDon, @Kq = @Kq;
        UPDATE #RS2 SET Src = 'O', CaId = @i WHERE Src IS NULL;

        SELECT @cB = COUNT(CASE WHEN Src = 'B' THEN 1 END), @cO = COUNT(CASE WHEN Src = 'O' THEN 1 END) FROM #RS2 WHERE CaId = @i;
        SET @e1 = (SELECT COUNT(*) FROM (
                     SELECT MaLichHen, MaPT, MaCNDay, ThoiGianBatDau, SoKhoangKhop FROM #RS2 WHERE CaId = @i AND Src = 'B'
                     EXCEPT
                     SELECT MaLichHen, MaPT, MaCNDay, ThoiGianBatDau, SoKhoangKhop FROM #RS2 WHERE CaId = @i AND Src = 'O') x);
        SET @e2 = (SELECT COUNT(*) FROM (
                     SELECT MaLichHen, MaPT, MaCNDay, ThoiGianBatDau, SoKhoangKhop FROM #RS2 WHERE CaId = @i AND Src = 'O'
                     EXCEPT
                     SELECT MaLichHen, MaPT, MaCNDay, ThoiGianBatDau, SoKhoangKhop FROM #RS2 WHERE CaId = @i AND Src = 'B') x);
        SET @e3 = (SELECT COUNT(*) FROM (
                     SELECT ROW_NUMBER() OVER (ORDER BY Seq) AS rn, MaLichHen FROM #RS2 WHERE CaId = @i AND Src = 'B'
                     EXCEPT
                     SELECT ROW_NUMBER() OVER (ORDER BY Seq) AS rn, MaLichHen FROM #RS2 WHERE CaId = @i AND Src = 'O') x);
    END

    -- KyVong: số dòng Opt = số dòng Base, EXCEPT hai chiều 0 dòng, 0 dòng lệch thứ tự
    INSERT #KQ VALUES (CONCAT(N'1.', @i, N' ', @MoTa, N' [Base=', @cB, N' dòng]'),
                       CONCAT(@cB, N'|', @cB, N'|0|0|0'),
                       CONCAT(@cB, N'|', @cO, N'|', @e1, N'|', @e2, N'|', @e3));
    SET @i += 1;
END

-- Tránh so sánh rỗng ở ca chính: result set 1 của cả tháng phải có dòng
INSERT #KQ SELECT N'1.x Ca 1 không rỗng (Base trả > 0 dòng, không so sánh hai tập rỗng)', N'CO',
       CASE WHEN EXISTS (SELECT 1 FROM #RS1 WHERE CaId = 1 AND Src = 'B') THEN N'CO' ELSE N'KHONG' END;

------------------------------------------------------------------------------
-- 3. Cách đúng so với cách SAI (chi nhánh hiện tại) ở các PT chuyển chi nhánh
------------------------------------------------------------------------------
CREATE TABLE #Sai (MaPT VARCHAR(20) COLLATE DATABASE_DEFAULT, HoTen NVARCHAR(100) COLLATE DATABASE_DEFAULT, MaCNHienTai VARCHAR(20) COLLATE DATABASE_DEFAULT, SoBuoi INT, TienHoaHong DECIMAL(19,0));
INSERT #Sai EXEC dbo.usp_KB07_SaiChiNhanhHienTai @TuThoiDiem = @Tu, @DenThoiDiem = @Den, @DonGiaBuoi = @Don;

CREATE TABLE #SoSanh (MaPT VARCHAR(20) COLLATE DATABASE_DEFAULT, MaCN VARCHAR(20) COLLATE DATABASE_DEFAULT, SoBuoiDung INT, SoBuoiSai INT, ChenhLech INT);
INSERT #SoSanh (MaPT, MaCN, SoBuoiDung, SoBuoiSai, ChenhLech)
SELECT COALESCE(d.MaPT, s.MaPT), COALESCE(d.MaCNCongTac, s.MaCNHienTai),
       ISNULL(d.SoBuoi, 0), ISNULL(s.SoBuoi, 0), ISNULL(s.SoBuoi, 0) - ISNULL(d.SoBuoi, 0)
FROM (SELECT MaPT, MaCNCongTac, SoBuoi FROM #RS1 WHERE CaId = 1 AND Src = 'O') d
FULL JOIN #Sai s ON s.MaPT = d.MaPT AND s.MaCNHienTai = d.MaCNCongTac;

PRINT N'--- PT chuyển chi nhánh trong kỳ: số buổi theo cách ĐÚNG (chi nhánh tại thời điểm dạy) và cách SAI (chi nhánh hiện tại) ---';
SELECT ss.MaPT, ss.MaCN, ss.SoBuoiDung, ss.SoBuoiSai, ss.ChenhLech
FROM #SoSanh ss
WHERE ss.MaPT IN (SELECT MaPT FROM #Moved)
ORDER BY ss.MaPT, ss.MaCN;

DECLARE @SoMoved INT;
SELECT @SoMoved = COUNT(*) FROM #Moved;
IF @SoMoved = 0
    PRINT N'Mục 3 BỎ QUA: kỳ kiểm không có PT chuyển chi nhánh (kế hoạch dữ liệu P2.07 cần 5-10 PT chuyển giữa tháng 11).';
ELSE
BEGIN
    INSERT #KQ SELECT N'3a. Có ít nhất một PT đã chuyển với chênh lệch <> 0 giữa cách đúng và cách SAI', N'CO',
           CASE WHEN EXISTS (SELECT 1 FROM #SoSanh WHERE MaPT IN (SELECT MaPT FROM #Moved) AND ChenhLech <> 0) THEN N'CO' ELSE N'KHONG' END;
    -- Chênh lệch chỉ được phép ở PT đã chuyển hoặc PT có buổi thiếu căn cứ (cách SAI không loại buổi thiếu căn cứ)
    INSERT #KQ SELECT N'3b. Không có chênh lệch ở PT chưa chuyển và đủ căn cứ (số dòng lệch)', N'0',
           CAST((SELECT COUNT(*) FROM #SoSanh ss
                 WHERE ss.ChenhLech <> 0
                   AND ss.MaPT NOT IN (SELECT MaPT FROM #Moved)
                   AND ss.MaPT NOT IN (SELECT MaPT FROM #RS2 WHERE CaId = 2 AND Src = 'B')) AS NVARCHAR(20));
END

------------------------------------------------------------------------------
-- 4. P3.18: đo Base, Opt (tính trực tiếp), Opt_Apply (OUTER APPLY), Opt (đọc bảng tổng hợp)
--    Mỗi cấu hình chạy 2 lần (lần 1 có thể kèm biên dịch/đọc đĩa, lần 2 ấm); xem Logical Reads trong tab Messages.
------------------------------------------------------------------------------
IF @DoLuong = 1
BEGIN
    CREATE TABLE #Sink (MaPT VARCHAR(20) COLLATE DATABASE_DEFAULT, HoTen NVARCHAR(100) COLLATE DATABASE_DEFAULT, MaCNCongTac VARCHAR(20) COLLATE DATABASE_DEFAULT, TenCN NVARCHAR(150) COLLATE DATABASE_DEFAULT,
                        SoBuoi INT, SoBuoiDayNoiKhac INT, TienHoaHong DECIMAL(19,0));
    DECLARE @r INT = 1;
    WHILE @r <= 2
    BEGIN
        PRINT CONCAT(N'===== Đo lần ', @r, N': usp_KB07_Base (LEFT JOIN theo khoảng) =====');
        TRUNCATE TABLE #Sink; SET STATISTICS IO ON; SET STATISTICS TIME ON;
        INSERT #Sink EXEC dbo.usp_KB07_Base @TuThoiDiem = @Tu, @DenThoiDiem = @Den, @DonGiaBuoi = @Don, @KetQua = 1;
        SET STATISTICS IO OFF; SET STATISTICS TIME OFF;

        PRINT CONCAT(N'===== Đo lần ', @r, N': usp_KB07_Opt @DungBangTongHop = 0 (LEFT JOIN theo khoảng + chỉ mục nếu có) =====');
        TRUNCATE TABLE #Sink; SET STATISTICS IO ON; SET STATISTICS TIME ON;
        INSERT #Sink EXEC dbo.usp_KB07_Opt @TuThoiDiem = @Tu, @DenThoiDiem = @Den, @DonGiaBuoi = @Don, @KetQua = 1, @DungBangTongHop = 0;
        SET STATISTICS IO OFF; SET STATISTICS TIME OFF;

        PRINT CONCAT(N'===== Đo lần ', @r, N': usp_KB07_Opt_Apply (OUTER APPLY TOP 1) =====');
        TRUNCATE TABLE #Sink; SET STATISTICS IO ON; SET STATISTICS TIME ON;
        INSERT #Sink EXEC dbo.usp_KB07_Opt_Apply @TuThoiDiem = @Tu, @DenThoiDiem = @Den, @DonGiaBuoi = @Don, @KetQua = 1;
        SET STATISTICS IO OFF; SET STATISTICS TIME OFF;

        PRINT CONCAT(N'===== Đo lần ', @r, N': usp_KB07_Opt đọc bảng tổng hợp =====');
        TRUNCATE TABLE #Sink; SET STATISTICS IO ON; SET STATISTICS TIME ON;
        INSERT #Sink EXEC dbo.usp_KB07_Opt @TuThoiDiem = @Tu, @DenThoiDiem = @Den, @DonGiaBuoi = @Don, @KetQua = 1;
        SET STATISTICS IO OFF; SET STATISTICS TIME OFF;

        SET @r += 1;
    END
END

------------------------------------------------------------------------------
-- 5. Kết quả
------------------------------------------------------------------------------
SELECT CASE WHEN KyVong = ThucTe THEN 'PASS' ELSE 'FAIL' END AS KetQua, Ca, KyVong, ThucTe
FROM #KQ ORDER BY CASE WHEN KyVong = ThucTe THEN 1 ELSE 0 END, Ca;
DECLARE @Fail INT, @Tong INT;
SELECT @Fail = COUNT(*) FROM #KQ WHERE KyVong <> ThucTe OR ThucTe IS NULL OR KyVong IS NULL;
SELECT @Tong = COUNT(*) FROM #KQ;
PRINT CONCAT(N'TỔNG KẾT: ', @Tong - @Fail, N'/', @Tong, N' ca PASS, ', @Fail, N' ca FAIL.');

END TRY
BEGIN CATCH
    PRINT CONCAT(N'LỖI khi chạy KB07_doi_chieu: [', ERROR_NUMBER(), N'] ', ERROR_MESSAGE(), N' (dòng ', ERROR_LINE(), N')');
    THROW;
END CATCH
GO
