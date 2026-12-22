/* =====================================================================
   KB1_04_partition.sql - KB01 Check-in giờ cao điểm: PARTITION
   - pf_Tuan / ps_Tuan: partition function/scheme THEO TUẦN, mốc CỐ ĐỊNH phủ tháng 11/2026, dùng chung với KB05
   - Chuyển CHECKIN sang partition theo ThoiGianVao (PK (MaCheckIn, MaCN) giữ nguyên)
   - BaoTri_Partition_Tuan: chỉ thêm partition cho các tuần sắp tới (không xóa dữ liệu)
   Thứ tự chạy KB1: KB1_04_partition.sql -> KB1_04_index.sql -> KB01_0_proc_base.sql, KB01_0_proc_base_opt.sql
   Yêu cầu: SQL Server 2016 SP1 trở lên.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- USE <TenDatabase>;
-- GO

-- ---------------------------------------------------------------------
-- 1a. Partition function THEO TUẦN, mốc CỐ ĐỊNH phủ tháng 11/2026.
--     Biên là 0h thứ Hai: 26/10, 02/11, 09/11, 16/11, 23/11, 30/11 và 07/12/2026.
--     Ngày 01/11/2026 là Chủ nhật nên thuộc tuần bắt đầu 26/10; ngày 30/11 thuộc tuần bắt đầu 30/11.
--     Vì vậy mọi tuần có ngày trong tháng 11/2026 đều có partition riêng.
--     RANGE RIGHT: partition 1 chứa mọi thời điểm trước 26/10/2026; partition cuối chứa từ 07/12/2026 trở đi.
--     Dữ liệu ngoài khoảng vẫn ghi bình thường vào partition ở hai đầu. Cột phân vùng DATETIME2(0).
-- ---------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'pf_Tuan')
    CREATE PARTITION FUNCTION pf_Tuan (DATETIME2(0))
    AS RANGE RIGHT FOR VALUES ('2026-10-26T00:00:00', '2026-11-02T00:00:00', '2026-11-09T00:00:00',
                               '2026-11-16T00:00:00', '2026-11-23T00:00:00', '2026-11-30T00:00:00',
                               '2026-12-07T00:00:00');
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
--      Hệ quả: không dùng được SWITCH PARTITION để loại dữ liệu cũ (hiện không xóa dữ liệu, xem mục 6).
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
--    - chỉ thêm partition cho các tuần sắp tới (SPLIT), từ biên cuối hiện có đến thứ Hai của tuần
--      cách hôm nay @SoTuanTruoc tuần. KHÔNG xóa dữ liệu.
--    KHÔNG MERGE partition cũ ở đây: pf_Tuan dùng chung với KB05, merge sẽ ảnh hưởng bảng khác.
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.BaoTri_Partition_Tuan
    @SoTuanTruoc INT = 4
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Goc  DATETIME2(0) = '19000101';   -- 01/01/1900 là thứ Hai, không phụ thuộc DATEFIRST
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

