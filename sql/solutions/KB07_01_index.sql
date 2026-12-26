USE CSDLNC_FITLIFE_HUB;
GO
/* P3.06 - KB07: chỉ mục có lọc trên LICHHEN cho hoa hồng PT theo tháng (Q01). Người làm: Hoang. Review: Trung.
   Chạy sau khi đo Base. Chạy lại được (DROP rồi CREATE). Truy vấn phải viết hằng N'Đã hoàn thành' thì chỉ mục có lọc mới được chọn.
   Chỉ chứa buổi đã hoàn thành nên đặt lịch mới không phải ghi thêm; mỗi lần xác nhận hoàn thành thêm một dòng.
   LICHSU_CONGTAC không cần thêm chỉ mục: PK (MaNhanVien, ThoiDiemBatDau) đã đủ.
   Phương án (MaPT, ThoiGianBatDau) đã đo và không chọn: docs/ket_qua_do/KB07/KB07_PA_thay_the.md. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.LICHHEN') AND name = N'IX_LICHHEN_ThoiGianBatDau')
    DROP INDEX IX_LICHHEN_ThoiGianBatDau ON dbo.LICHHEN;
GO

CREATE NONCLUSTERED INDEX IX_LICHHEN_ThoiGianBatDau
    ON dbo.LICHHEN (ThoiGianBatDau)
    INCLUDE (MaPT, MaCN)
    WHERE TrangThai = N'Đã hoàn thành';
GO

