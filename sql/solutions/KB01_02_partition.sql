USE CSDLNC_FITLIFE_HUB;
GO
/* P3.01 - Phân vùng CHECKIN theo tuần (thứ Hai) trên ThoiGianVao. Người làm: Trung. Chỉnh: Hoàng.
   CHỈ CHẠY SAU KHI ĐO BASE. Mốc tuần cố định theo dữ liệu tháng 11/2026 để mọi máy cho cùng kết quả.
   Clustered index chuyển sang (ThoiGianVao, MaCheckIn, MaCN) trên ps_CHECKIN_Tuan; PK (MaCheckIn, MaCN) thành nonclustered,
   không phân vùng, vì chỉ mục duy nhất phân vùng bắt buộc chứa ThoiGianVao.
   Chạy xong thì chạy lại KB05_01_index.sql để IX_CHECKIN_MaCN_ThoiGianVao cùng phân vùng với bảng.
   Thêm tuần mới (làm trước khi tuần cuối có dữ liệu):
     ALTER PARTITION SCHEME ps_CHECKIN_Tuan NEXT USED [PRIMARY];
     ALTER PARTITION FUNCTION pf_CHECKIN_Tuan() SPLIT RANGE ('2027-01-11'); */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'pf_CHECKIN_Tuan')
    CREATE PARTITION FUNCTION pf_CHECKIN_Tuan (DATETIME2(0)) AS RANGE RIGHT FOR VALUES
        ('2026-11-02', '2026-11-09', '2026-11-16', '2026-11-23', '2026-11-30',
         '2026-12-07', '2026-12-14', '2026-12-21', '2026-12-28', '2027-01-04');
GO
IF NOT EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'ps_CHECKIN_Tuan')
    CREATE PARTITION SCHEME ps_CHECKIN_Tuan AS PARTITION pf_CHECKIN_Tuan ALL TO ([PRIMARY]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'CX_CHECKIN_ThoiGianVao')
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    ALTER TABLE dbo.CHECKIN DROP CONSTRAINT PK_CHECKIN;
    CREATE UNIQUE CLUSTERED INDEX CX_CHECKIN_ThoiGianVao
        ON dbo.CHECKIN (ThoiGianVao, MaCheckIn, MaCN) ON ps_CHECKIN_Tuan (ThoiGianVao);
    ALTER TABLE dbo.CHECKIN ADD CONSTRAINT PK_CHECKIN PRIMARY KEY NONCLUSTERED (MaCheckIn, MaCN) ON [PRIMARY];
    COMMIT TRANSACTION;
END;
GO

SELECT p.partition_number AS PhanVung, v.value AS TuNgay, p.rows AS SoDong
FROM sys.partitions p
LEFT JOIN sys.partition_range_values v ON v.boundary_id = p.partition_number - 1
     AND v.function_id = (SELECT function_id FROM sys.partition_functions WHERE name = N'pf_CHECKIN_Tuan')
WHERE p.object_id = OBJECT_ID(N'dbo.CHECKIN') AND p.index_id = 1
ORDER BY p.partition_number;
GO
