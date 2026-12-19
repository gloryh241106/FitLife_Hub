USE CSDLNC_FITLIFE_HUB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO
/* Chạy SAU khi đo Base. Không thêm index TONKHO: PK_TONKHO(MaCN, MaSP)
   đã seek đúng dòng; thêm index ở đây chỉ làm tăng chi phí ghi.
   PK_HOADON phục vụ khóa theo MaHoaDon, UX_HOADON_NguonThanhToan chống lặp nguồn.
   Index dưới phủ việc đọc toàn bộ dòng hóa đơn, kể cả phát hiện dòng gói.
   Giữ nguyên các unique index nghiệp vụ của DDL 04. */
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CHITIET_HOADON')
                 AND name = N'IX_CHITIET_HOADON_MaHoaDon')
    CREATE NONCLUSTERED INDEX IX_CHITIET_HOADON_MaHoaDon
    ON dbo.CHITIET_HOADON (MaHoaDon)
    INCLUDE (MaSP, MaGoi, SoLuong, DonGia, TyLeGiamGia);

-- Nếu index dùng chung đã có, kiểm tra cấu trúc thay vì tự DROP/ghi đè index của KB khác.
DECLARE @IndexId INT=(SELECT index_id FROM sys.indexes
    WHERE object_id=OBJECT_ID(N'dbo.CHITIET_HOADON') AND name=N'IX_CHITIET_HOADON_MaHoaDon');
IF EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.CHITIET_HOADON')
          AND index_id=@IndexId AND (is_disabled=1 OR has_filter=1))
 OR (SELECT COUNT(*) FROM sys.index_columns WHERE object_id=OBJECT_ID(N'dbo.CHITIET_HOADON')
     AND index_id=@IndexId AND key_ordinal>0)<>1
 OR NOT EXISTS(SELECT 1 FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
               WHERE ic.object_id=OBJECT_ID(N'dbo.CHITIET_HOADON') AND ic.index_id=@IndexId AND ic.key_ordinal=1 AND c.name=N'MaHoaDon')
 OR EXISTS(SELECT Cot FROM (VALUES(N'MaSP'),(N'MaGoi'),(N'SoLuong'),(N'DonGia'),(N'TyLeGiamGia')) v(Cot)
           EXCEPT SELECT c.name FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id
           WHERE ic.object_id=OBJECT_ID(N'dbo.CHITIET_HOADON') AND ic.index_id=@IndexId AND ic.is_included_column=1)
    THROW 51105,N'Index phủ cùng tên có cấu trúc khác hoặc bị tắt; cần kiểm tra, script không tự thay thế.',1;
SELECT name,is_disabled,has_filter FROM sys.indexes
WHERE object_id=OBJECT_ID(N'dbo.CHITIET_HOADON') AND index_id=@IndexId;
GO
