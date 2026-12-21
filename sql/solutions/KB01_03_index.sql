USE CSDLNC_FITLIFE_HUB;
GO
/* P3.01, P3.03 - Chỉ mục cho KB01, KB09. Người làm: Trung. Chỉnh: Hoàng. CHỈ CHẠY SAU KHI ĐO BASE.
   Hai chỉ mục đầu dùng chung, cùng định nghĩa với KB10_02_index.sql. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Tra quyền: HOADON -> CHITIET_HOADON -> SOHUU_GOI; các bước còn lại đi theo khóa chính.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.HOADON') AND name = N'IX_HOADON_MaHoiVien_ThoiDiemThanhToan')
    CREATE INDEX IX_HOADON_MaHoiVien_ThoiDiemThanhToan
        ON dbo.HOADON (MaHoiVien, ThoiDiemThanhToan);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHITIET_HOADON') AND name = N'IX_CHITIET_HOADON_MaHoaDon')
    CREATE INDEX IX_CHITIET_HOADON_MaHoaDon
        ON dbo.CHITIET_HOADON (MaHoaDon)
        INCLUDE (MaSP, MaGoi, SoLuong, DonGia, TyLeGiamGia);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.SOHUU_GOI') AND name = N'IX_SOHUU_GOI_MaChiTiet')
    CREATE INDEX IX_SOHUU_GOI_MaChiTiet
        ON dbo.SOHUU_GOI (MaChiTiet);
GO

-- LG26 (KB09): mỗi hội viên có tối đa một lượt đang mở trên toàn hệ thống.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'UX_CHECKIN_DangMo')
    CREATE UNIQUE INDEX UX_CHECKIN_DangMo
        ON dbo.CHECKIN (MaHoiVien)
        WHERE TrangThaiLuot = N'Đang mở'
        ON [PRIMARY];
GO

-- LG28: mỗi vé Spa dùng cho một lượt.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'UX_CHECKIN_VeSpa')
    CREATE UNIQUE INDEX UX_CHECKIN_VeSpa
        ON dbo.CHECKIN (MaSoHuuSpa)
        WHERE MaSoHuuSpa IS NOT NULL
        ON [PRIMARY];
GO
