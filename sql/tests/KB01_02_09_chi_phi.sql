/* KB01, KB02, KB09 - Dung lượng chỉ mục và chi phí ghi. Người làm: Hoàng. CHỈ chạy trên CSDL thử, đã nạp dữ liệu.
   Chạy ở từng trạng thái: chưa có chỉ mục; sau KB01_03_index.sql, KB02_02_index.sql; sau KB01_02_partition.sql.
     sqlcmd -S localhost -E -C -W -f 65001 -d <CSDL thử> -i KB01_02_09_chi_phi.sql
   Ghi 1.000 dòng, mỗi dòng một lệnh INSERT, 5 lần, rồi ROLLBACK nên dữ liệu không đổi.
   Logical reads lấy từ sys.dm_exec_requests, gồm cả phần kiểm tra khóa ngoại. */
SET NOCOUNT ON; SET XACT_ABORT ON; SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON;

SELECT t.name AS Bang, i.name AS ChiMuc, i.type_desc AS Loai, SUM(p.used_page_count) AS SoTrang,
       CAST(SUM(p.used_page_count) / 128.0 AS DECIMAL(9, 2)) AS MB, SUM(p.row_count) AS SoDong
FROM sys.tables t
JOIN sys.indexes i ON i.object_id = t.object_id
JOIN sys.dm_db_partition_stats p ON p.object_id = i.object_id AND p.index_id = i.index_id
WHERE t.name IN (N'HOADON', N'CHITIET_HOADON', N'SOHUU_GOI', N'CHECKIN', N'LICHHEN')
GROUP BY t.name, i.name, i.type_desc, i.index_id
ORDER BY t.name, i.index_id;

SELECT TOP (1000) ROW_NUMBER() OVER (ORDER BY h.MaHoiVien) AS n, h.MaHoiVien INTO #hv
FROM dbo.HOIVIEN h
WHERE NOT EXISTS (SELECT 1 FROM dbo.CHECKIN c WHERE c.MaHoiVien = h.MaHoiVien AND c.TrangThaiLuot = N'Đang mở')
ORDER BY h.MaHoiVien;
SELECT TOP (1000) ROW_NUMBER() OVER (ORDER BY MaLichHen) AS n, MaPT, MaCN, MaSoHuuGoi INTO #lh
FROM dbo.LICHHEN ORDER BY MaLichHen;
CREATE UNIQUE CLUSTERED INDEX c ON #hv (n);
CREATE UNIQUE CLUSTERED INDEX c ON #lh (n);

DECLARE @kq TABLE (Bang SYSNAME, Lan INT, DocTrang BIGINT, Ms DECIMAL(9, 2));
DECLARE @lan INT = 1, @i INT, @r BIGINT, @t DATETIME2(7), @hv BIGINT, @pt VARCHAR(20), @cn VARCHAR(20), @goi BIGINT, @bd DATETIME2(0), @bang INT;
WHILE @lan <= 5
BEGIN
    SET @bang = 1;
    WHILE @bang <= 2
    BEGIN
        BEGIN TRANSACTION;
        SELECT @r = logical_reads FROM sys.dm_exec_requests WHERE session_id = @@SPID;
        SELECT @t = SYSDATETIME(), @i = 1;
        WHILE @i <= 1000
        BEGIN
            IF @bang = 1
            BEGIN
                SELECT @hv = MaHoiVien FROM #hv WHERE n = @i;
                INSERT dbo.CHECKIN (MaCheckIn, MaHoiVien, MaCN, ThoiGianVao, MaThietBi, TrangThaiLuot)
                VALUES (990000000 + @i, @hv, 'CN01', '2026-12-01T07:00:00', 'GATE01', N'Đang mở');
            END
            ELSE
            BEGIN
                SELECT @pt = MaPT, @cn = MaCN, @goi = MaSoHuuGoi, @bd = DATEADD(HOUR, @i, '2027-06-01') FROM #lh WHERE n = @i;
                INSERT dbo.LICHHEN (MaLichHen, MaPT, MaCN, MaSoHuuGoi, ThoiGianBatDau, ThoiGianKetThuc, TrangThai)
                VALUES (990000000 + @i, @pt, @cn, @goi, @bd, DATEADD(HOUR, 1, @bd), N'Đã đặt');
            END;
            SET @i += 1;
        END;
        INSERT @kq SELECT CASE @bang WHEN 1 THEN N'CHECKIN' ELSE N'LICHHEN' END, @lan, logical_reads - @r, DATEDIFF(MICROSECOND, @t, SYSDATETIME()) / 1000.0
        FROM sys.dm_exec_requests WHERE session_id = @@SPID;
        ROLLBACK TRANSACTION;
        SET @bang += 1;
    END;
    SET @lan += 1;
END;
SELECT Bang, Lan, DocTrang AS LogicalReads_1000Dong, Ms AS Ms_1000Dong FROM @kq ORDER BY Bang, Lan;
