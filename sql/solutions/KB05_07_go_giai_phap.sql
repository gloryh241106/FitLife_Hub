USE CSDLNC_FITLIFE_HUB;
GO
/* Gỡ giải pháp KB05, KB06, KB07 về Base (ba phần: KB07, KB05, KB06). Người làm: Hoang.
   Phần nào chưa cài thì bỏ qua; chạy lại được. Không xóa hai index dùng chung của KB06_02 (KB08/KB10 cần). */

/* P3.06 - KB07: gỡ giải pháp Opt, về Base. Người làm: Hoang. Review: Trung.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12
   Gỡ usp_KB07_Opt, usp_KB07_Opt_Apply, usp_KB07_TinhThang, TH_HOAHONG_*, IX_LICHHEN_ThoiGianBatDau (và IX_..._P318 nếu có).
   Không đụng usp_KB07_Base/SaiChiNhanhHienTai/DieuChuyen, fn_NoiCongTacTaiThoiDiem, PK/UX/trigger LICHSU_CONGTAC. Chạy lại được;
   dữ liệu đã tổng hợp trong TH_* sẽ mất. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.usp_KB07_Opt',       N'P') IS NOT NULL DROP PROCEDURE dbo.usp_KB07_Opt;
IF OBJECT_ID(N'dbo.usp_KB07_Opt_Apply', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_KB07_Opt_Apply;
IF OBJECT_ID(N'dbo.usp_KB07_TinhThang', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_KB07_TinhThang;
GO

IF OBJECT_ID(N'dbo.TH_HOAHONG_THIEUCANCU', N'U') IS NOT NULL DROP TABLE dbo.TH_HOAHONG_THIEUCANCU;
IF OBJECT_ID(N'dbo.TH_HOAHONG_THANG',      N'U') IS NOT NULL DROP TABLE dbo.TH_HOAHONG_THANG;
GO

IF OBJECT_ID(N'dbo.LICHHEN', N'U') IS NOT NULL
BEGIN
    IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.LICHHEN') AND name = N'IX_LICHHEN_ThoiGianBatDau')
        DROP INDEX IX_LICHHEN_ThoiGianBatDau ON dbo.LICHHEN;
    IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.LICHHEN') AND name = N'IX_LICHHEN_MaPT_ThoiGianBatDau_P318')
        DROP INDEX IX_LICHHEN_MaPT_ThoiGianBatDau_P318 ON dbo.LICHHEN;
END
GO

/* ======================================================================== */
/* P3.08 - KB05: gỡ toàn bộ giải pháp, về cấu hình Base. Người làm: Hoang.
   Gỡ indexed view, usp_KB05_Opt, usp_KB05_CapNhatTongHop, fn_KB05_TongHopGio, TH_LAPDAY_GIO, IX_CHECKIN_MaCN_ThoiGianVao.
   Không đụng usp_KB05_Base và partition pf_/ps_CHECKIN_Tuan (của Trung). Nếu Trung dùng chung IX_CHECKIN_MaCN_ThoiGianVao
   cho KB01/KB09 thì bỏ dòng DROP INDEX. Chạy lại được. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.vw_KB05_LuotVaoTheoGio', N'V') IS NOT NULL DROP VIEW dbo.vw_KB05_LuotVaoTheoGio;
IF OBJECT_ID(N'dbo.usp_KB05_Opt', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_KB05_Opt;
IF OBJECT_ID(N'dbo.usp_KB05_CapNhatTongHop', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_KB05_CapNhatTongHop;
IF OBJECT_ID(N'dbo.fn_KB05_TongHopGio', N'IF') IS NOT NULL DROP FUNCTION dbo.fn_KB05_TongHopGio;
IF OBJECT_ID(N'dbo.TH_LAPDAY_GIO', N'U') IS NOT NULL DROP TABLE dbo.TH_LAPDAY_GIO;
IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_MaCN_ThoiGianVao')
    DROP INDEX IX_CHECKIN_MaCN_ThoiGianVao ON dbo.CHECKIN;
GO

/* ======================================================================== */
/* P3.07 - Hoàn tác KB06_01: đưa HOADON về BASELINE. Người làm: Hoang. Review: Son.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12
   Kết quả: PK_HOADON CLUSTERED trên [PRIMARY], không còn CX_HOADON_NgayLapHoaDon, ps_/pf_HOADON_Thang; FK tạo lại đúng định nghĩa cũ;
   các filegroup/file <DB>_HD_* do KB06_01 tạo được gỡ nếu đã trống.
   Một giao dịch cho phần cấu trúc bảng (lỗi là ROLLBACK); gỡ file/filegroup làm SAU giao dịch (ALTER DATABASE không chạy trong
   giao dịch). Chạy lại được: đã ở baseline thì chỉ in thông báo (và dọn filegroup còn sót nếu có).
   KHÔNG xóa index dùng chung IX_HOADON_ThoiDiemThanhToan, IX_CHITIET_HOADON_MaHoaDon (của KB08/KB10/Thùy, xem KB06_02): index
   NONCLUSTERED nào trên HOADON còn nằm trên ps_HOADON_Thang (aligned) đều được chuyển về [PRIMARY], giữ nguyên định nghĩa
   (khóa + ASC/DESC, INCLUDE, WHERE, UNIQUE) bằng CREATE ... WITH (DROP_EXISTING = ON) ON [PRIMARY]; ps không thể DROP khi còn index trên nó.
   KHÔNG xóa TH_DOANHTHU_NGAY và proc Opt (vẫn đúng, chỉ chậm hơn).
   GIẢ ĐỊNH: PK sau hoàn tác luôn tên PK_HOADON. Chưa xử lý tùy chọn index (FILLFACTOR, IGNORE_DUP_KEY...): index của nhóm đều mặc định. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @HD INT = OBJECT_ID(N'dbo.HOADON', N'U');
IF @HD IS NULL THROW 50080, N'KB06_99: chưa có dbo.HOADON.', 1;

DECLARE @CoCX BIT = CASE WHEN EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = @HD AND name = N'CX_HOADON_NgayLapHoaDon') THEN 1 ELSE 0 END;
DECLARE @CoPS BIT = CASE WHEN EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'ps_HOADON_Thang') THEN 1 ELSE 0 END;
DECLARE @CoPF BIT = CASE WHEN EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'pf_HOADON_Thang') THEN 1 ELSE 0 END;

IF @CoCX = 0 AND @CoPS = 0 AND @CoPF = 0
    PRINT N'KB06_99: HOADON đã ở cấu hình baseline, không có gì để hoàn tác.';
ELSE
BEGIN
    BEGIN TRY
        BEGIN TRAN;

        -- 1. Chuyển mọi NC index đang aligned trên ps_HOADON_Thang về [PRIMARY], giữ định nghĩa.
        DECLARE @sql NVARCHAR(MAX) = NULL;
        SELECT @sql = STRING_AGG(CAST(
            N'CREATE ' + CASE WHEN i.is_unique = 1 THEN N'UNIQUE ' ELSE N'' END + N'NONCLUSTERED INDEX ' + QUOTENAME(i.name)
          + N' ON dbo.HOADON (' + x.CotKhoa + N')'
          + ISNULL(N' INCLUDE (' + x.CotInclude + N')', N'')
          + ISNULL(N' WHERE ' + i.filter_definition, N'')
          + N' WITH (DROP_EXISTING = ON) ON [PRIMARY];' AS NVARCHAR(MAX)), N' ')
        FROM sys.indexes i
        JOIN sys.partition_schemes s ON s.data_space_id = i.data_space_id
        CROSS APPLY (SELECT (SELECT STRING_AGG(CAST(QUOTENAME(c.name) + CASE WHEN ic.is_descending_key = 1 THEN N' DESC' ELSE N' ASC' END AS NVARCHAR(MAX)), N', ')
                                    WITHIN GROUP (ORDER BY ic.key_ordinal)
                             FROM sys.index_columns ic JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                             WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id AND ic.is_included_column = 0 AND ic.key_ordinal > 0) AS CotKhoa,
                            (SELECT STRING_AGG(CAST(QUOTENAME(c.name) AS NVARCHAR(MAX)), N', ')
                                    WITHIN GROUP (ORDER BY ic.index_column_id)
                             FROM sys.index_columns ic JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                             WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id AND ic.is_included_column = 1) AS CotInclude) x
        WHERE i.object_id = @HD AND i.index_id > 1 AND s.name = N'ps_HOADON_Thang';
        IF @sql IS NOT NULL
        BEGIN
            PRINT N'KB06_99: chuyển các NC index aligned về [PRIMARY].';
            EXEC sys.sp_executesql @sql;
        END

        IF @CoCX = 1
        BEGIN
            -- 2. Lưu và DROP mọi FK tham chiếu HOADON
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

            SET @sql = NULL;
            SELECT @sql = STRING_AGG(CAST(N'ALTER TABLE ' + Bang + N' DROP CONSTRAINT ' + QUOTENAME(Ten) + N';' AS NVARCHAR(MAX)), N' ')
            FROM #FK_HOADON;
            IF @sql IS NOT NULL EXEC sys.sp_executesql @sql;

            -- 3. Bỏ PK nonclustered, bỏ clustered trên ps (MOVE TO [PRIMARY] để không còn heap partition), tạo lại PK clustered
            DECLARE @PkTen SYSNAME = (SELECT kc.name FROM sys.key_constraints kc WHERE kc.parent_object_id = @HD AND kc.type = 'PK');
            IF @PkTen IS NOT NULL
            BEGIN
                SET @sql = N'ALTER TABLE dbo.HOADON DROP CONSTRAINT ' + QUOTENAME(@PkTen) + N';';
                EXEC sys.sp_executesql @sql;
            END
            DROP INDEX CX_HOADON_NgayLapHoaDon ON dbo.HOADON WITH (MOVE TO [PRIMARY]);
            ALTER TABLE dbo.HOADON ADD CONSTRAINT PK_HOADON PRIMARY KEY CLUSTERED (MaHoaDon) ON [PRIMARY];

            -- 4. Tạo lại FK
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
                THROW 50084, N'KB06_99: số FK tham chiếu HOADON sau khi tạo lại khác trước; ROLLBACK.', 1;
        END

        -- 5. Bỏ partition scheme / function
        IF EXISTS (SELECT 1 FROM sys.partition_schemes   WHERE name = N'ps_HOADON_Thang') DROP PARTITION SCHEME ps_HOADON_Thang;
        IF EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'pf_HOADON_Thang') DROP PARTITION FUNCTION pf_HOADON_Thang;

        COMMIT TRAN;
        PRINT N'KB06_99: HOADON đã về cấu hình baseline.';
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRAN;
        PRINT CONCAT(N'KB06_99: LỖI [', ERROR_NUMBER(), N'] ', ERROR_MESSAGE(), N' (dòng ', ERROR_LINE(), N'). Đã ROLLBACK.');
        THROW;
    END CATCH
END
GO

-- 6. Gỡ file + filegroup <DB>_HD_* do KB06_01 tạo (ngoài giao dịch). Chỉ gỡ khi không còn partition scheme nào dùng và file đã trống;
--    không gỡ được thì chỉ cảnh báo (không làm hỏng phần hoàn tác ở trên).
--    Lưu ý: file đã gỡ vẫn hiện trong sys.database_files với state OFFLINE cho tới lần BACKUP LOG kế tiếp (recovery FULL); đây là bình thường.
DECLARE @FG SYSNAME, @sql2 NVARCHAR(MAX);
DECLARE cur2 CURSOR LOCAL FAST_FORWARD FOR
    SELECT fg.name FROM sys.filegroups fg
    WHERE fg.name LIKE DB_NAME() + N'[_]HD[_]20__Q_' ORDER BY fg.name;
OPEN cur2;
FETCH NEXT FROM cur2 INTO @FG;
WHILE @@FETCH_STATUS = 0
BEGIN
    BEGIN TRY
        -- file ONLINE của filegroup (tên file có thể kèm hậu tố thời gian, xem KB06_01)
        SET @sql2 = NULL;
        SELECT @sql2 = STRING_AGG(CAST(N'ALTER DATABASE CURRENT REMOVE FILE ' + QUOTENAME(f.name) + N';' AS NVARCHAR(MAX)), N' ')
        FROM sys.database_files f JOIN sys.filegroups g ON g.data_space_id = f.data_space_id
        WHERE g.name = @FG AND f.state = 0;
        IF @sql2 IS NOT NULL EXEC sys.sp_executesql @sql2;
        SET @sql2 = N'ALTER DATABASE CURRENT REMOVE FILEGROUP ' + QUOTENAME(@FG) + N';';
        EXEC sys.sp_executesql @sql2;
        PRINT CONCAT(N'KB06_99: đã gỡ filegroup/file ', @FG, N'.');
    END TRY
    BEGIN CATCH
        PRINT CONCAT(N'KB06_99: CẢNH BÁO: chưa gỡ được ', @FG, N': ', ERROR_MESSAGE());
    END CATCH
    FETCH NEXT FROM cur2 INTO @FG;
END
CLOSE cur2; DEALLOCATE cur2;
GO

-- Kiểm tra sau hoàn tác: index_id 1 phải là PK_HOADON clustered trên [PRIMARY].
SELECT i.name AS Ten_Index, i.type_desc, i.is_primary_key, ds.name AS Data_Space, ds.type_desc AS Loai_Data_Space
FROM sys.indexes i JOIN sys.data_spaces ds ON ds.data_space_id = i.data_space_id
WHERE i.object_id = OBJECT_ID(N'dbo.HOADON') ORDER BY i.index_id;
GO
