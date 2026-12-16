/* P2.05 - Kiểm tra schema sau DDL 01..06. Người làm: Hoang. Review: Thuy. Chạy trong CSDL đích (sqlcmd -d).
   Đối chiếu 18 bảng theo README (thiếu chỉ báo cáo, không lỗi), đếm PK/FK/CK/UQ/trigger, và kiểm luật baseline:
   chỉ được có PK, UNIQUE constraint và index UNIQUE (kể cả có lọc; là ràng buộc nghiệp vụ như LG30, CCCD, HOADON/CHITIET_HOADON).
   Mọi index khác (không unique) là index tối ưu, chưa được có ở baseline: THROW 50099. */
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

PRINT N'=== 99_kiem_tra_schema: CSDL ' + DB_NAME() + N' ===';

DECLARE @Expected TABLE (Thu INT NOT NULL, TenBang SYSNAME NOT NULL);
INSERT INTO @Expected (Thu, TenBang) VALUES
 (1,N'CHINHANH'),(2,N'DICHVU'),(3,N'CUNGCAP_DICHVU'),(4,N'GOIDICHVU'),(5,N'GOI_DICHVU'),
 (6,N'SANPHAM'),(7,N'TONKHO'),(8,N'NHANVIEN'),(9,N'LICHSU_CONGTAC'),(10,N'QUYTAC_HANG'),
 (11,N'HOIVIEN'),(12,N'HOADON'),(13,N'CHITIET_HOADON'),(14,N'DIEUKIEN_CAPGOI'),(15,N'SOHUU_GOI'),
 (16,N'QUYEN_DICHVU'),(17,N'LICHHEN'),(18,N'CHECKIN');

DECLARE @SoBang INT = (SELECT COUNT(*) FROM sys.tables WHERE schema_id = SCHEMA_ID(N'dbo'));
DECLARE @SoDu   INT = (SELECT COUNT(*) FROM @Expected e JOIN sys.tables t ON t.name = e.TenBang AND t.schema_id = SCHEMA_ID(N'dbo'));
PRINT N'Số bảng dbo hiện có: ' + CAST(@SoBang AS NVARCHAR(10)) + N' (kỳ vọng 18); khớp danh sách GĐ1: ' + CAST(@SoDu AS NVARCHAR(10)) + N'/18.';

PRINT N'--- Bảng có / thiếu (18 quan hệ GĐ1) ---';
SELECT e.Thu, e.TenBang,
       CASE WHEN t.object_id IS NULL THEN N'THIẾU' ELSE N'có' END AS TrangThai
FROM @Expected e
LEFT JOIN sys.tables t ON t.name = e.TenBang AND t.schema_id = SCHEMA_ID(N'dbo')
ORDER BY e.Thu;

PRINT N'--- Bảng dbo ngoài 18 quan hệ GĐ1 (nếu có) ---';
SELECT t.name AS BangNgoaiDanhSach
FROM sys.tables t
WHERE t.schema_id = SCHEMA_ID(N'dbo')
  AND t.name NOT IN (SELECT TenBang FROM @Expected);

PRINT N'--- Đếm ràng buộc ---';
SELECT
  (SELECT COUNT(*) FROM sys.key_constraints   WHERE type = 'PK') AS SoPK,
  (SELECT COUNT(*) FROM sys.foreign_keys)                        AS SoFK,
  (SELECT COUNT(*) FROM sys.check_constraints)                   AS SoCK,
  (SELECT COUNT(*) FROM sys.key_constraints   WHERE type = 'UQ') AS SoUQ,
  (SELECT COUNT(*) FROM sys.triggers WHERE parent_class = 1)     AS SoTrigger;

PRINT N'--- Index không phải PK/UNIQUE constraint (index unique = ràng buộc nghiệp vụ, được duyệt; index không unique = vi phạm baseline) ---';
DECLARE @Idx TABLE (Bang SYSNAME, TenIndex SYSNAME, type_desc NVARCHAR(60), KetLuan NVARCHAR(60));
INSERT @Idx
SELECT OBJECT_NAME(i.object_id), i.name, i.type_desc,
       CASE WHEN i.is_unique = 1 THEN N'được duyệt (ràng buộc nghiệp vụ, unique)'
            ELSE N'VI PHẠM baseline' END
FROM sys.indexes i
JOIN sys.tables t ON t.object_id = i.object_id
WHERE i.type > 0 AND i.is_primary_key = 0 AND i.is_unique_constraint = 0;
SELECT * FROM @Idx ORDER BY Bang, TenIndex;

DECLARE @SoViPham INT = (SELECT COUNT(*) FROM @Idx WHERE KetLuan = N'VI PHẠM baseline');
PRINT N'Số index vi phạm luật baseline: ' + CAST(@SoViPham AS NVARCHAR(10)) + N' (kỳ vọng 0).';
IF @SoViPham > 0
    THROW 50099, N'99: có index không unique ngoài PK/UNIQUE constraint (vi phạm luật baseline).', 1;

IF @SoDu < 18
    PRINT N'LƯU Ý: còn thiếu ' + CAST(18 - @SoDu AS NVARCHAR(10)) + N' bảng so với 18 quan hệ GĐ1 (xem danh sách THIẾU ở trên).';
ELSE
    PRINT N'Đủ 18 bảng GĐ1.';
PRINT N'=== 99_kiem_tra_schema: HOÀN TẤT ===';
GO
