USE CSDLNC_FITLIFE_HUB;
GO
/* P3.07 - Partition HOADON theo tháng trên NgayLapHoaDon (KB06, D7). Người làm: Hoang. Review: Son.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12
   Thứ tự KB06: 01 partition -> 02 index -> 03 bảng tổng hợp + proc Opt. Hoàn tác: KB05_07_go_giai_phap.sql (phần KB06).

   LÝ DO (Chap07 T45-46; seminar-1 T8-T19): bảng lớn tăng theo thời gian, truy vấn doanh thu luôn lọc theo khoảng ngày, nên
   partition RANGE theo ngày giúp loại partition (partition elimination) và quản trị theo kỳ (SWITCH/MERGE/archive từng tháng).
   Làm đủ chuỗi bước của seminar-1: filegroup + file dữ liệu -> partition function -> partition scheme -> bảng/clustered index trên scheme.

   BỐ CỤC (dữ liệu hiện tại NgayLapHoaDon từ 29/11/2025 đến 30/11/2026):
   - pf_HOADON_Thang RANGE RIGHT, 17 mốc đầu tháng 01/11/2025 .. 01/03/2027 => 18 partition: partition 1 (< 01/11/2025, trống),
     partition 2..14 = T11/2025..T11/2026 (13 tháng có dữ liệu), partition 15 = T12/2026, 16 = T01/2027, 17 = T02/2027,
     18 = từ 01/03/2027 trở đi. Các tháng tương lai có sẵn chỗ, không cần SPLIT ngay.
   - 6 filegroup theo QUÝ, mỗi filegroup một file .ndf trong thư mục dữ liệu mặc định của instance (SERVERPROPERTY
     'InstanceDefaultDataPath'); tên có tiền tố tên database để DB thật và DB thử không trùng nhau:
       <DB>_HD_2025Q4  <- partition 1..3   (trước T11/2025, T11, T12/2025)
       <DB>_HD_2026Q1  <- partition 4..6   (T01..T03/2026)
       <DB>_HD_2026Q2  <- partition 7..9   (T04..T06/2026)
       <DB>_HD_2026Q3  <- partition 10..12 (T07..T09/2026)
       <DB>_HD_2026Q4  <- partition 13..15 (T10..T12/2026)
       <DB>_HD_2027Q1  <- partition 16..18 (T01/2027 trở đi)
     Chia theo quý để vẫn thấy rõ lợi ích tách filegroup (sao lưu/khôi phục từng filegroup, đưa quý cũ sang ổ chậm) mà không phải
     quản lý 18 file.
   - clustered index CX_HOADON_NgayLapHoaDon trên ps_HOADON_Thang(NgayLapHoaDon); PK_HOADON (MaHoaDon) thành NONCLUSTERED trên
     [PRIMARY] (không aligned, vì PK phải giữ MaHoaDon, không chứa cột partition).
   Hệ quả: tra theo PK thêm một key lookup; muốn SWITCH phải bỏ PK; NC index tạo sau mà không ghi ON sẽ tự aligned.
   Đổi PK là phần rủi ro nhất, làm trong MỘT giao dịch (lỗi là ROLLBACK): lưu và DROP mọi FK tham chiếu HOADON, DROP PK cũ,
   tạo clustered trên ps, thêm PK nonclustered, tạo lại FK đúng định nghĩa cũ. Các bước tạo filegroup/file làm TRƯỚC giao dịch
   (ALTER DATABASE ADD FILE không chạy được trong giao dịch). HOADON bị khóa Sch-M: chạy ngoài giờ.
   Chạy lại được: nếu đã partition thì chỉ in thông báo và sys.partitions; filegroup/file đã có thì bỏ qua.
   Cách thêm tháng tương lai (trước 01/03/2027): ALTER PARTITION SCHEME ps_HOADON_Thang NEXT USED [<filegroup>];
   ALTER PARTITION FUNCTION pf_HOADON_Thang() SPLIT RANGE ('2027-04-01').

   PHƯƠNG ÁN SO SÁNH P3.18 (mặc định KHÔNG dùng): tất cả partition cùng [PRIMARY], bỏ bước tạo filegroup/file:
       CREATE PARTITION SCHEME ps_HOADON_Thang AS PARTITION pf_HOADON_Thang ALL TO ([PRIMARY]);
   Cách đo: gỡ bằng KB05_07_go_giai_phap.sql, sửa đoạn tạo scheme theo mẫu trên, chạy lại, so Logical Reads (loại partition vẫn có tác dụng vì
   nó dựa vào hàm partition, không phụ thuộc filegroup; khác biệt chỉ ở quản trị/I/O khi có nhiều ổ đĩa).
   GIẢ ĐỊNH: PK hiện tại clustered trên (MaHoaDon), tên mới luôn là PK_HOADON (script gỡ dùng cùng tên).
   GIẢ ĐỊNH: tiền tố CX_ cho tên clustered index (nhóm chưa có quy ước, có thể đổi).
   GIẢ ĐỊNH: dữ liệu ngoài khoảng 01/11/2025..01/03/2027 vẫn đúng nhưng rơi vào partition đầu/cuối (cần SPLIT khi sang 2027-03). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @HD INT = OBJECT_ID(N'dbo.HOADON', N'U');
IF @HD IS NULL THROW 50080, N'KB06_01: chưa có dbo.HOADON (chạy DDL trước).', 1;

IF EXISTS (SELECT 1
           FROM sys.indexes i
           JOIN sys.partition_schemes s ON s.data_space_id = i.data_space_id
           WHERE i.object_id = @HD AND i.index_id = 1
             AND i.name = N'CX_HOADON_NgayLapHoaDon' AND s.name = N'ps_HOADON_Thang')
    PRINT N'KB06_01: HOADON đã được partition (CX_HOADON_NgayLapHoaDon trên ps_HOADON_Thang), bỏ qua.';
ELSE
BEGIN
    -- Trạng thái xuất phát phải là baseline: PK clustered, chưa có CX_HOADON_NgayLapHoaDon.
    DECLARE @PkTen SYSNAME, @PkLoai TINYINT;
    SELECT @PkTen = kc.name, @PkLoai = i.type
    FROM sys.key_constraints kc
    JOIN sys.indexes i ON i.object_id = kc.parent_object_id AND i.index_id = kc.unique_index_id
    WHERE kc.parent_object_id = @HD AND kc.type = 'PK';

    IF @PkTen IS NULL THROW 50081, N'KB06_01: HOADON không có PK.', 1;
    IF @PkLoai <> 1   THROW 50082, N'KB06_01: PK của HOADON không phải clustered; HOADON không ở trạng thái baseline (có thể một lần chạy trước bị dở).', 1;
    IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = @HD AND name = N'CX_HOADON_NgayLapHoaDon')
        THROW 50083, N'KB06_01: đã có CX_HOADON_NgayLapHoaDon nhưng không nằm trên ps_HOADON_Thang; kiểm tra tay.', 1;

    -- Kiểm khoảng dữ liệu so với các mốc partition (chỉ cảnh báo).
    DECLARE @Min DATETIME2(0), @Max DATETIME2(0);
    SELECT @Min = MIN(NgayLapHoaDon), @Max = MAX(NgayLapHoaDon) FROM dbo.HOADON;
    PRINT CONCAT(N'KB06_01: NgayLapHoaDon từ ', CONVERT(NVARCHAR(30), @Min, 120), N' đến ', CONVERT(NVARCHAR(30), @Max, 120), N'.');
    IF @Min < '2025-11-01' OR @Max >= '2027-03-01'
        PRINT N'KB06_01: CẢNH BÁO: có dữ liệu ngoài [01/11/2025, 01/03/2027), sẽ rơi vào partition đầu/cuối (vẫn đúng, kém tối ưu).';

    -- 0. Filegroup + file dữ liệu (seminar-1 T8-T10). Ngoài giao dịch. Tên có tiền tố tên DB; idempotent.
    DECLARE @Duong NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(400));
    IF @Duong IS NULL THROW 50088, N'KB06_01: không lấy được InstanceDefaultDataPath của instance.', 1;
    IF RIGHT(@Duong, 1) NOT IN (N'\', N'/') SET @Duong += CASE WHEN @Duong LIKE N'%/%' THEN N'/' ELSE N'\' END;

    DECLARE @Hau TABLE (Hau NVARCHAR(10) NOT NULL);
    INSERT @Hau VALUES (N'2025Q4'), (N'2026Q1'), (N'2026Q2'), (N'2026Q3'), (N'2026Q4'), (N'2027Q1');

    DECLARE @FG SYSNAME, @sql NVARCHAR(MAX), @Hau1 NVARCHAR(10);
    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR SELECT Hau FROM @Hau ORDER BY Hau;
    OPEN cur;
    FETCH NEXT FROM cur INTO @Hau1;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @FG = DB_NAME() + N'_HD_' + @Hau1;
        IF NOT EXISTS (SELECT 1 FROM sys.filegroups WHERE name = @FG)
        BEGIN
            SET @sql = N'ALTER DATABASE CURRENT ADD FILEGROUP ' + QUOTENAME(@FG) + N';';
            EXEC sys.sp_executesql @sql;
        END
        IF NOT EXISTS (SELECT 1 FROM sys.database_files f JOIN sys.filegroups g ON g.data_space_id = f.data_space_id
                       WHERE g.name = @FG AND f.state = 0)
        BEGIN
            -- File đã gỡ (bằng script gỡ) còn nằm trong sys.database_files ở trạng thái OFFLINE tới khi BACKUP LOG (recovery FULL):
            -- tên logic bị chiếm, nên thêm hậu tố thời gian cho cả tên logic lẫn tên file vật lý.
            DECLARE @TenFile SYSNAME = CASE WHEN EXISTS (SELECT 1 FROM sys.database_files WHERE name = @FG)
                                            THEN @FG + N'_' + FORMAT(SYSDATETIME(), N'yyMMddHHmmss') ELSE @FG END;
            SET @sql = N'ALTER DATABASE CURRENT ADD FILE (NAME = ' + QUOTENAME(@TenFile, '''')
                     + N', FILENAME = ' + QUOTENAME(@Duong + @TenFile + N'.ndf', '''')
                     + N', SIZE = 8MB, FILEGROWTH = 8MB) TO FILEGROUP ' + QUOTENAME(@FG) + N';';
            EXEC sys.sp_executesql @sql;
        END
        FETCH NEXT FROM cur INTO @Hau1;
    END
    CLOSE cur; DEALLOCATE cur;
    PRINT N'KB06_01: đã có 6 filegroup/file <DB>_HD_2025Q4 .. <DB>_HD_2027Q1.';

    BEGIN TRY
        BEGIN TRAN;

        -- 1. Partition function / scheme (bỏ qua nếu đã có) (seminar-1 T11-T14)
        IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'pf_HOADON_Thang')
            CREATE PARTITION FUNCTION pf_HOADON_Thang (DATETIME2(0)) AS RANGE RIGHT FOR VALUES
                ('2025-11-01', '2025-12-01', '2026-01-01', '2026-02-01', '2026-03-01', '2026-04-01', '2026-05-01',
                 '2026-06-01', '2026-07-01', '2026-08-01', '2026-09-01', '2026-10-01', '2026-11-01', '2026-12-01',
                 '2027-01-01', '2027-02-01', '2027-03-01');
        IF NOT EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'ps_HOADON_Thang')
        BEGIN
            -- 18 partition -> 6 filegroup theo quý (CREATE PARTITION SCHEME không nhận biến, dựng bằng SQL động).
            SET @sql = N'CREATE PARTITION SCHEME ps_HOADON_Thang AS PARTITION pf_HOADON_Thang TO ('
                + (SELECT STRING_AGG(CAST(QUOTENAME(DB_NAME() + N'_HD_' + m.Hau) AS NVARCHAR(MAX)), N', ')
                          WITHIN GROUP (ORDER BY m.Stt)
                   FROM (VALUES (1, N'2025Q4'), (2, N'2025Q4'), (3, N'2025Q4'),
                                (4, N'2026Q1'), (5, N'2026Q1'), (6, N'2026Q1'),
                                (7, N'2026Q2'), (8, N'2026Q2'), (9, N'2026Q2'),
                                (10, N'2026Q3'), (11, N'2026Q3'), (12, N'2026Q3'),
                                (13, N'2026Q4'), (14, N'2026Q4'), (15, N'2026Q4'),
                                (16, N'2027Q1'), (17, N'2027Q1'), (18, N'2027Q1')) m(Stt, Hau))
                + N');';
            EXEC sys.sp_executesql @sql;
        END

        -- 2. Lưu định nghĩa mọi FK tham chiếu HOADON rồi DROP (cần để DROP PK).
        IF OBJECT_ID(N'tempdb..#FK_HOADON') IS NOT NULL DROP TABLE #FK_HOADON;
        SELECT fk.name COLLATE DATABASE_DEFAULT AS Ten,
               QUOTENAME(SCHEMA_NAME(t.schema_id)) + N'.' + QUOTENAME(t.name) AS Bang,
               c.CotCon, c.CotCha,
               REPLACE(fk.delete_referential_action_desc, N'_', N' ') COLLATE DATABASE_DEFAULT AS HanhDongXoa,
               REPLACE(fk.update_referential_action_desc, N'_', N' ') COLLATE DATABASE_DEFAULT AS HanhDongSua,
               fk.is_not_trusted AS KhongTin, fk.is_disabled AS TatRangBuoc
        INTO #FK_HOADON
        FROM sys.foreign_keys fk
        JOIN sys.tables t ON t.object_id = fk.parent_object_id
        CROSS APPLY (SELECT STRING_AGG(CAST(QUOTENAME(pc.name) AS NVARCHAR(MAX)) COLLATE DATABASE_DEFAULT, N', ')
                            WITHIN GROUP (ORDER BY fkc.constraint_column_id) AS CotCon,
                            STRING_AGG(CAST(QUOTENAME(rc.name) AS NVARCHAR(MAX)) COLLATE DATABASE_DEFAULT, N', ')
                            WITHIN GROUP (ORDER BY fkc.constraint_column_id) AS CotCha
                     FROM sys.foreign_key_columns fkc
                     JOIN sys.columns pc ON pc.object_id = fkc.parent_object_id     AND pc.column_id = fkc.parent_column_id
                     JOIN sys.columns rc ON rc.object_id = fkc.referenced_object_id AND rc.column_id = fkc.referenced_column_id
                     WHERE fkc.constraint_object_id = fk.object_id) c
        WHERE fk.referenced_object_id = @HD;

        DECLARE @SoFK INT = (SELECT COUNT(*) FROM #FK_HOADON);
        PRINT CONCAT(N'KB06_01: tìm thấy ', @SoFK, N' khóa ngoại tham chiếu HOADON.');

        SET @sql = NULL;
        SELECT @sql = STRING_AGG(CAST(N'ALTER TABLE ' + Bang + N' DROP CONSTRAINT ' + QUOTENAME(Ten) + N';' AS NVARCHAR(MAX)), N' ')
        FROM #FK_HOADON;
        IF @sql IS NOT NULL EXEC sys.sp_executesql @sql;

        -- 3. Bỏ PK clustered cũ, tạo clustered mới trên ps (seminar-1 T15-T19), rồi PK nonclustered không aligned.
        SET @sql = N'ALTER TABLE dbo.HOADON DROP CONSTRAINT ' + QUOTENAME(@PkTen) + N';';
        EXEC sys.sp_executesql @sql;

        CREATE CLUSTERED INDEX CX_HOADON_NgayLapHoaDon ON dbo.HOADON (NgayLapHoaDon) ON ps_HOADON_Thang (NgayLapHoaDon);

        ALTER TABLE dbo.HOADON ADD CONSTRAINT PK_HOADON PRIMARY KEY NONCLUSTERED (MaHoaDon) ON [PRIMARY];

        -- 4. Tạo lại FK đúng định nghĩa cũ.
        SET @sql = NULL;
        SELECT @sql = STRING_AGG(CAST(
                 N'ALTER TABLE ' + Bang + CASE WHEN KhongTin = 1 THEN N' WITH NOCHECK' ELSE N' WITH CHECK' END
               + N' ADD CONSTRAINT ' + QUOTENAME(Ten) + N' FOREIGN KEY (' + CotCon + N') REFERENCES dbo.HOADON (' + CotCha + N')'
               + N' ON DELETE ' + HanhDongXoa + N' ON UPDATE ' + HanhDongSua + N';'
               + CASE WHEN TatRangBuoc = 1 THEN N' ALTER TABLE ' + Bang + N' NOCHECK CONSTRAINT ' + QUOTENAME(Ten) + N';' ELSE N'' END
               AS NVARCHAR(MAX)), N' ')
        FROM #FK_HOADON;
        IF @sql IS NOT NULL EXEC sys.sp_executesql @sql;

        IF (SELECT COUNT(*) FROM sys.foreign_keys WHERE referenced_object_id = @HD) <> @SoFK
            THROW 50084, N'KB06_01: số FK tham chiếu HOADON sau khi tạo lại khác trước khi DROP; ROLLBACK.', 1;

        COMMIT TRAN;
        PRINT N'KB06_01: partition HOADON xong.';
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRAN;
        PRINT CONCAT(N'KB06_01: LỖI [', ERROR_NUMBER(), N'] ', ERROR_MESSAGE(), N' (dòng ', ERROR_LINE(), N'). Đã ROLLBACK, HOADON giữ nguyên cấu hình cũ.');
        THROW;
    END CATCH
END
GO

-- 5. Số dòng mỗi partition của clustered index và filegroup chứa nó (để chụp hình).
SELECT p.partition_number AS Partition_So,
       CAST(prv.value AS DATETIME2(0)) AS Bien_Duoi_Bao_Gom,
       p.rows AS So_Dong,
       i.name AS Ten_Index,
       fg.name AS Filegroup
FROM sys.indexes i
JOIN sys.partitions p ON p.object_id = i.object_id AND p.index_id = i.index_id
LEFT JOIN sys.partition_schemes ps ON ps.data_space_id = i.data_space_id
LEFT JOIN sys.destination_data_spaces dds ON dds.partition_scheme_id = ps.data_space_id AND dds.destination_id = p.partition_number
LEFT JOIN sys.data_spaces fg ON fg.data_space_id = COALESCE(dds.data_space_id, i.data_space_id)
LEFT JOIN sys.partition_range_values prv ON prv.function_id = ps.function_id AND prv.boundary_id = p.partition_number - 1
WHERE i.object_id = OBJECT_ID(N'dbo.HOADON') AND i.index_id = 1
ORDER BY p.partition_number;
GO
