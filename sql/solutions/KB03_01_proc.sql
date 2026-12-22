USE CSDLNC_FITLIFE_HUB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
/* P3.05. Cài KB04_01_proc.sql trước. Base và Opt đều giữ đúng tồn để phép đo
   thông lượng không thưởng cho bản bán vượt tồn. Cùng lượng xử lý mô phỏng;
   Base thực hiện khi đang giữ khóa tồn, Opt trước BEGIN TRANSACTION.
   READ COMMITTED, khóa theo cùng thứ tự; Opt retry tối đa 3 lần cho lỗi 1205.
   @DoTreMs = 0 để đo đường SQL thuần; 50 để minh họa ảnh hưởng transaction dài. */
CREATE OR ALTER PROCEDURE dbo.usp_KB03_Base
    @MaHoaDon BIGINT, @PhuongThuc NVARCHAR(20), @ThamChieuNguon VARCHAR(128),
    @SoTienThanhToan DECIMAL(19,0), @ThoiDiem DATETIME2(0) = NULL, @DoTreMs INT = 0,
    @ThanhToanThanhCong BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_KB04_ThanhToanSanPham @MaHoaDon, @PhuongThuc, @ThamChieuNguon,
        @SoTienThanhToan, @ThoiDiem, @CheDo = 2, @DoTreMs = @DoTreMs,
        @ThanhToanThanhCong = @ThanhToanThanhCong;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_KB03_Opt
    @MaHoaDon BIGINT, @PhuongThuc NVARCHAR(20), @ThamChieuNguon VARCHAR(128),
    @SoTienThanhToan DECIMAL(19,0), @ThoiDiem DATETIME2(0) = NULL, @DoTreMs INT = 0,
    @ThanhToanThanhCong BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_KB04_ThanhToanSanPham @MaHoaDon, @PhuongThuc, @ThamChieuNguon,
        @SoTienThanhToan, @ThoiDiem, @CheDo = 1, @DoTreMs = @DoTreMs, @ThuLaiToiDa = 3,
        @ThanhToanThanhCong = @ThanhToanThanhCong;
END;
GO
