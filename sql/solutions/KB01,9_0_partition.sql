/* =====================================================================
   KB1_04_partition.sql - KB01 Check-in giờ cao điểm: PARTITION
   - pf_Tuan / ps_Tuan: partition function/scheme THEO TUẦN, dùng chung với KB05
   - Chuyển CHECKIN sang partition theo ThoiGianVao (PK (MaCheckIn, MaCN) giữ nguyên)
   - BaoTri_Partition_Tuan: thêm partition tuần mới, xóa lượt cũ hơn 30 ngày
   Thứ tự chạy KB1: KB1_04_partition.sql -> KB1_04_index.sql -> KB1_04_proc.sql
   Yêu cầu: SQL Server 2016 SP1 trở lên.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- USE <TenDatabase>;
-- GO

-- ---------------------------------------------------------------------
-- 1a. Partition function: biên là 0h thứ Hai hằng tuần, từ 6 tuần trước đến 8 tuần sau
--     (RANGE RIGHT: mỗi partition là [thứ Hai, thứ Hai kế tiếp)). Cột phân vùng DATETIME2(0).
-- ---------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'pf_Tuan')
BEGIN
    DECLARE @Goc  DATETIME2(0) = '19000101';   -- 01/01/1900 là thứ Hai, không phụ thuộc DATEFIRST
    DECLARE @Thu2 DATETIME2(0) = DATEADD(DAY, DATEDIFF(DAY, @Goc, SYSDATETIME()) / 7 * 7, @Goc);
    DECLARE @Ds NVARCHAR(MAX) = N'', @i INT = -6;

    WHILE @i <= 8
    BEGIN
        SET @Ds += CASE WHEN @Ds = N'' THEN N'' ELSE N',' END
                 + N'''' + CONVERT(NVARCHAR(19), DATEADD(WEEK, @i, @Thu2), 126) + N'''';
        SET @i += 1;
    END;

    EXEC (N'CREATE PARTITION FUNCTION pf_Tuan (DATETIME2(0)) AS RANGE RIGHT FOR VALUES (' + @Ds + N')');
END;
GO

-- 1b. Partition scheme (tất cả vào PRIMARY; thực tế có thể tách filegroup theo tuần)
IF NOT EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'ps_Tuan')
    CREATE PARTITION SCHEME ps_Tuan AS PARTITION pf_Tuan ALL TO ([PRIMARY]);
GO

-- ---------------------------------------------------------------------
-- 2. CHECKIN -> partition theo ThoiGianVao
--    - Clustered index mới (ThoiGianVao, MaCheckIn, MaCN) trên ps_Tuan, nén ROW để giảm I/O và log.
--    - PK (MaCheckIn, MaCN) giữ nguyên nhưng là NONCLUSTERED và KHÔNG phân vùng (ON [PRIMARY]),
--      vì index duy nhất đã phân vùng bắt buộc chứa cột phân vùng ThoiGianVao.
--      Hệ quả: không dùng được SWITCH PARTITION để loại dữ liệu cũ (xem BaoTri_Partition_Tuan).
-- ---------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID('dbo.CHECKIN') AND name = N'CIX_CHECKIN_ThoiGianVao')
BEGIN
    BEGIN TRANSACTION;

    ALTER TABLE dbo.CHECKIN DROP CONSTRAINT PK_CHECKIN;

    CREATE UNIQUE CLUSTERED INDEX CIX_CHECKIN_ThoiGianVao
        ON dbo.CHECKIN (ThoiGianVao, MaCheckIn, MaCN)
        WITH (DATA_COMPRESSION = ROW)
        ON ps_Tuan (ThoiGianVao);

    ALTER TABLE dbo.CHECKIN
        ADD CONSTRAINT PK_CHECKIN PRIMARY KEY NONCLUSTERED (MaCheckIn, MaCN) ON [PRIMARY];

    COMMIT TRANSACTION;
END;
GO

-- ---------------------------------------------------------------------
-- 6. Bảo trì partition (chạy hằng tuần bằng SQL Agent):
--    - thêm partition cho các tuần sắp tới (SPLIT);
--    - xóa theo lô các lượt cũ hơn @GiuNgay ngày (mặc định 30).
--    KHÔNG MERGE partition cũ ở đây: pf_Tuan dùng chung với KB05, merge sẽ ảnh hưởng bảng khác.
--    Chỉ MERGE RANGE khi chắc chắn không bảng nào dùng pf_Tuan còn dữ liệu trong khoảng đó.
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.BaoTri_Partition_Tuan
    @SoTuanTruoc INT = 4,
    @GiuNgay     INT = 30
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Goc  DATETIME2(0) = '19000101';
    DECLARE @Now  DATETIME2(0) = CAST(SYSDATETIME() AS DATETIME2(0));
    DECLARE @Thu2 DATETIME2(0) = DATEADD(DAY, DATEDIFF(DAY, @Goc, @Now) / 7 * 7, @Goc);
    DECLARE @CanDen DATETIME2(0) = DATEADD(WEEK, @SoTuanTruoc, @Thu2);
    DECLARE @Max DATETIME2(0);

    SELECT @Max = MAX(CAST(prv.value AS DATETIME2(0)))
    FROM sys.partition_functions pf
    JOIN sys.partition_range_values prv ON prv.function_id = pf.function_id
    WHERE pf.name = N'pf_Tuan';

    WHILE @Max < @CanDen
    BEGIN
        SET @Max = DATEADD(WEEK, 1, @Max);
        ALTER PARTITION SCHEME ps_Tuan NEXT USED [PRIMARY];
        ALTER PARTITION FUNCTION pf_Tuan() SPLIT RANGE (@Max);
    END;

    DECLARE @Han DATETIME2(0) = DATEADD(DAY, -@GiuNgay, @Now);
    WHILE 1 = 1
    BEGIN
        DELETE TOP (20000) FROM dbo.CHECKIN WHERE ThoiGianVao < @Han;
        IF @@ROWCOUNT = 0 BREAK;
    END;
END;
GO

-- ---------------------------------------------------------------------
-- Kiểm tra phân bố dòng theo partition
-- ---------------------------------------------------------------------
SELECT p.partition_number,
       prv.value AS BienTrai,
       p.rows    AS SoDong
FROM sys.partitions p
LEFT JOIN sys.partition_range_values prv
       ON prv.function_id = (SELECT function_id FROM sys.partition_functions WHERE name = N'pf_Tuan')
      AND prv.boundary_id = p.partition_number - 1
WHERE p.object_id = OBJECT_ID('dbo.CHECKIN') AND p.index_id = 1
ORDER BY p.partition_number;
GO

