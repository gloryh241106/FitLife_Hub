USE CSDLNC_FITLIFE_HUB;
GO
/* P3.07 - KB06: hai chỉ mục dùng chung với KB03, KB08, KB10. Người làm: Hoang. Review: Son.
   Chạy sau khi đo Base, sau KB06_01. Định nghĩa trùng KB08_02 và KB10_02 nên chỉ tạo nếu chưa có; script gỡ không xóa.
   1) IX_HOADON_ThoiDiemThanhToan: có lọc, truy vấn phải viết hằng N'Thành công'. Không ghi ON nên tự aligned nếu HOADON đã partition.
   2) IX_CHITIET_HOADON_MaHoaDon: phủ đủ cột tính tiền, không key lookup. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

SET NOCOUNT ON;

IF OBJECT_ID(N'dbo.HOADON', N'U') IS NULL OR OBJECT_ID(N'dbo.CHITIET_HOADON', N'U') IS NULL
    THROW 50085, N'KB06_02: chưa có HOADON/CHITIET_HOADON (chạy DDL trước).', 1;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.HOADON') AND name = N'IX_HOADON_ThoiDiemThanhToan')
BEGIN
    CREATE NONCLUSTERED INDEX IX_HOADON_ThoiDiemThanhToan
        ON dbo.HOADON (ThoiDiemThanhToan)
        INCLUDE (MaCN, MaHoaDon, PhuongThucThanhToan)
        WHERE KetQuaThanhToan = N'Thành công';
    PRINT N'KB06_02: đã tạo IX_HOADON_ThoiDiemThanhToan (index chung KB06/KB08/KB10).';
END
ELSE
    PRINT N'KB06_02: IX_HOADON_ThoiDiemThanhToan đã có (index chung), giữ nguyên.';

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHITIET_HOADON') AND name = N'IX_CHITIET_HOADON_MaHoaDon')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CHITIET_HOADON_MaHoaDon
        ON dbo.CHITIET_HOADON (MaHoaDon)
        INCLUDE (MaSP, MaGoi, SoLuong, DonGia, TyLeGiamGia);
    PRINT N'KB06_02: đã tạo IX_CHITIET_HOADON_MaHoaDon (index chung).';
END
ELSE
    PRINT N'KB06_02: IX_CHITIET_HOADON_MaHoaDon đã có (index chung), giữ nguyên.';
GO
