USE CSDLNC_FITLIFE_HUB;
GO
-- Chỉ đọc: chụp kết quả này trước Base và Opt. Không tự tạo/xóa index, không reset fixture.
SET NOCOUNT ON;
SELECT DB_NAME() AS CSDL,SERVERPROPERTY('ProductVersion') AS PhienBan,
       snapshot_isolation_state_desc,is_read_committed_snapshot_on
FROM sys.databases WHERE database_id=DB_ID();
SELECT Ten,OBJECT_ID(Ten,N'P') AS ObjectId FROM (VALUES
 (N'dbo.usp_KB03_Base'),(N'dbo.usp_KB03_Opt'),(N'dbo.usp_KB04_ThanhToanSanPham'),
 (N'dbo.usp_KB0304_ChuanBi'),(N'dbo.usp_KB0304_DoiChieu'),(N'dbo.usp_KB10_CongLoyalty')) v(Ten);
SELECT OBJECT_NAME(i.object_id) AS Bang,i.name,i.is_primary_key,i.is_unique,i.is_disabled,
       c.name AS Cot,ic.key_ordinal,ic.is_included_column
FROM sys.indexes i JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id
JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
WHERE i.object_id IN(OBJECT_ID(N'dbo.TONKHO'),OBJECT_ID(N'dbo.HOADON'),OBJECT_ID(N'dbo.CHITIET_HOADON'),OBJECT_ID(N'dbo.HOIVIEN'))
ORDER BY Bang,i.name,ic.index_column_id;
SELECT OBJECT_NAME(parent_object_id) AS Bang,name,is_disabled,is_not_trusted
FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1
UNION ALL SELECT OBJECT_NAME(parent_object_id),name,is_disabled,is_not_trusted
FROM sys.check_constraints WHERE is_disabled=1 OR is_not_trusted=1;
SELECT (SELECT COUNT_BIG(*) FROM dbo.HOADON) AS SoHoaDon,
       (SELECT COUNT_BIG(*) FROM dbo.CHITIET_HOADON) AS SoChiTiet;
GO
