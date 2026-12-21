USE CSDLNC_FITLIFE_HUB;
GO
/* P3.02 - Chỉ mục cho KB02. Người làm: Trung. Chỉnh: Hoàng. CHỈ CHẠY SAU KHI ĐO BASE. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Tra lịch của PT theo giờ. UNIQUE là lớp chặn thứ hai: cùng PT không có hai lịch còn hiệu lực bắt đầu cùng lúc.
-- Hai lịch giao nhau nhưng lệch giờ bắt đầu thì chỉ usp_KB02_Opt chặn được.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.LICHHEN') AND name = N'UX_LICHHEN_MaPT_ThoiGianBatDau')
    CREATE UNIQUE INDEX UX_LICHHEN_MaPT_ThoiGianBatDau
        ON dbo.LICHHEN (MaPT, ThoiGianBatDau)
        INCLUDE (ThoiGianKetThuc, TrangThai)
        WHERE TrangThai IN (N'Đã đặt', N'Đã hoàn thành');
GO

-- LG22: đếm số buổi đã dùng của một quyền.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.LICHHEN') AND name = N'IX_LICHHEN_MaSoHuuGoi')
    CREATE INDEX IX_LICHHEN_MaSoHuuGoi
        ON dbo.LICHHEN (MaSoHuuGoi)
        INCLUDE (TrangThai);
GO
