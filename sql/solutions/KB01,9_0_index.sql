/* =====================================================================
   KB1_04_index.sql - KB01 Check-in giờ cao điểm: INDEX
   - Index phủ cho chuỗi tra quyền vào cổng (HOADON, CHITIET_HOADON, SOHUU_GOI)
   - Filtered unique index trên CHECKIN: một lượt đang mở/hội viên (LG26), vé Spa dùng một lần (LG28)
   Chạy SAU KB1_04_partition.sql (tạo index sau khi bảng đã phân vùng để không phải dựng lại index).
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- USE <TenDatabase>;
-- GO

-- ---------------------------------------------------------------------
-- 3. Index phủ cho tra quyền vào cổng:
--    HOIVIEN -> HOADON -> CHITIET_HOADON -> (DIEUKIEN_CAPGOI, SOHUU_GOI) -> QUYEN_DICHVU / GOIDICHVU
--    Các bước còn lại đã có PK làm clustered/nonclustered seek:
--    DIEUKIEN_CAPGOI(MaChiTiet), QUYEN_DICHVU(MaSoHuuGoi, MaDV), GOIDICHVU(MaGoi), CUNGCAP_DICHVU(MaCN, MaDV).
-- ---------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.HOADON') AND name = N'IX_HOADON_MaHoiVien')
    CREATE NONCLUSTERED INDEX IX_HOADON_MaHoiVien
        ON dbo.HOADON (MaHoiVien);                          -- MaHoaDon (khóa clustered) đi kèm tự động

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CHITIET_HOADON') AND name = N'IX_CHITIET_HOADON_MaHoaDon')
    CREATE NONCLUSTERED INDEX IX_CHITIET_HOADON_MaHoaDon
        ON dbo.CHITIET_HOADON (MaHoaDon) INCLUDE (MaGoi);   -- phủ MaChiTiet (clustered) + MaGoi

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.SOHUU_GOI') AND name = N'IX_SOHUU_GOI_MaChiTiet')
    CREATE NONCLUSTERED INDEX IX_SOHUU_GOI_MaChiTiet
        ON dbo.SOHUU_GOI (MaChiTiet);                       -- MaSoHuuGoi (khóa clustered) đi kèm tự động
GO

-- ---------------------------------------------------------------------
-- 4. Filtered unique index, KHÔNG phân vùng (nhỏ và nhanh):
--    UX_CHECKIN_DangMo  : tối đa một lượt 'Đang mở' cho mỗi hội viên trên toàn hệ thống (LG26),
--                         đồng thời phục vụ truy vấn "hội viên có lượt đang mở không".
--    UX_CHECKIN_VeSpa   : mỗi vé Spa (MaSoHuuSpa khác NULL) chỉ dùng cho một lượt (LG28).
-- ---------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CHECKIN') AND name = N'UX_CHECKIN_DangMo')
    CREATE UNIQUE NONCLUSTERED INDEX UX_CHECKIN_DangMo
        ON dbo.CHECKIN (MaHoiVien)
        WHERE TrangThaiLuot = N'Đang mở'
        ON [PRIMARY];

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CHECKIN') AND name = N'UX_CHECKIN_VeSpa')
    CREATE UNIQUE NONCLUSTERED INDEX UX_CHECKIN_VeSpa
        ON dbo.CHECKIN (MaSoHuuSpa)
        WHERE MaSoHuuSpa IS NOT NULL
        ON [PRIMARY];
GO

