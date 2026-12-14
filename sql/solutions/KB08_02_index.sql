/* KB08 - chỉ mục. CHỈ CHẠY SAU KHI ĐO MỐC BAN ĐẦU (P2.09). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* Chỉ mục dùng chung với KB06 và KB10 (Bảng 2.3 của báo cáo tổng hợp). */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HOADON_ThoiDiemThanhToan')
    CREATE INDEX IX_HOADON_ThoiDiemThanhToan
        ON dbo.HOADON (ThoiDiemThanhToan)
        INCLUDE (MaCN, MaHoaDon, PhuongThucThanhToan)
        WHERE KetQuaThanhToan = N'Thành công';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CHITIET_HOADON_MaHoaDon')
    CREATE INDEX IX_CHITIET_HOADON_MaHoaDon
        ON dbo.CHITIET_HOADON (MaHoaDon)
        INCLUDE (MaSP, MaGoi, SoLuong, DonGia, TyLeGiamGia);
GO
