USE CSDLNC_FITLIFE_HUB;
GO
/* P3.08 - KB05: chỉ mục IX_CHECKIN_MaCN_ThoiGianVao trên CHECKIN. Người làm: Hoang. Review: Thuy.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12
   Phụ thuộc P3.01 (Trung): aligned trên partition scheme của CHECKIN (ps_CHECKIN_Tuan, cột ThoiGianVao) nếu đã có, nếu chưa thì
   tạo ON [PRIMARY]; chạy được cả hai trường hợp. Schema thật: CHECKIN PK (MaCheckIn, MaCN), TrangThaiLuot IN (N'Đang mở', N'Đã đóng').
   Phối hợp Trung: nếu KB01/KB09 đã có index (MaCN, ThoiGianVao) thì dùng chung, chỉ thêm INCLUDE (ThoiGianRa). Mỗi INSERT/UPDATE
   check-in sửa thêm index này (25.000 + 25.000 lượt/ngày): đo lại KB01 (< 50 ms) và KB09 (P3.19).
   GIẢ ĐỊNH: INCLUDE (ThoiGianRa, TrangThaiLuot); Base/Opt không đọc TrangThaiLuot, có thể bỏ để giảm chi phí ghi (P3.18).
   Chạy lại được (DROP rồi CREATE). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_MaCN_ThoiGianVao')
    DROP INDEX IX_CHECKIN_MaCN_ThoiGianVao ON dbo.CHECKIN;
GO

-- CHECKIN đã được partition chưa (bất kể tên scheme của Trung), và cột partition là gì?
-- Bảng CHECKIN: PK (MaCheckIn, MaCN) clustered; partition tuần theo ThoiGianVao thì scheme phải gắn vào clustered index.
DECLARE @TenPS SYSNAME, @CotPS SYSNAME;
SELECT @TenPS = ps.name, @CotPS = col.name
FROM sys.indexes i
JOIN sys.partition_schemes ps ON ps.data_space_id = i.data_space_id
JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id AND ic.partition_ordinal = 1
JOIN sys.columns col ON col.object_id = ic.object_id AND col.column_id = ic.column_id
WHERE i.object_id = OBJECT_ID(N'dbo.CHECKIN') AND i.index_id IN (0, 1);

DECLARE @Sql NVARCHAR(MAX);
IF @TenPS IS NOT NULL AND @CotPS = N'ThoiGianVao'
BEGIN
    -- Aligned (Chap07 T45-46): cùng partition scheme với bảng, truy vấn theo kỳ chỉ đọc partition liên quan.
    SET @Sql = N'CREATE NONCLUSTERED INDEX IX_CHECKIN_MaCN_ThoiGianVao
                 ON dbo.CHECKIN (MaCN, ThoiGianVao)
                 INCLUDE (ThoiGianRa, TrangThaiLuot)
                 ON ' + QUOTENAME(@TenPS) + N' (ThoiGianVao);';
    PRINT CONCAT(N'KB05: CHECKIN đã partition theo ', @TenPS, N'(ThoiGianVao): tạo chỉ mục aligned.');
END
ELSE
BEGIN
    SET @Sql = N'CREATE NONCLUSTERED INDEX IX_CHECKIN_MaCN_ThoiGianVao
                 ON dbo.CHECKIN (MaCN, ThoiGianVao)
                 INCLUDE (ThoiGianRa, TrangThaiLuot)
                 ON [PRIMARY];';
    PRINT N'KB05: CHECKIN chưa partition theo ThoiGianVao (P3.01 của Trung chưa chạy): tạo chỉ mục ON [PRIMARY].';
    PRINT N'  Khi Trung partition CHECKIN, chạy lại script này để dựng bản aligned (script tự DROP rồi CREATE).';
END
EXEC sys.sp_executesql @Sql;
GO
