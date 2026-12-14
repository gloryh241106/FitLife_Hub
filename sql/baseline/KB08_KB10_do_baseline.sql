/* P2.09 / P3.09 / P3.10 - Đo KB08 và KB10 trong SSMS (bản thủ công của phép đo đã chạy).
   Môi trường: CSDL CSDLNC_FITLIFE_HUB đã nạp dữ liệu, đã chạy usp_KB10_KhoiTao '2026-11-30'.
   Mỗi lần đo: bật Actual Execution Plan (Ctrl+M), chạy khối lệnh, lưu .rpt/.sqlplan, đo 2 lần.
   Thứ tự: (1) KB08_01_proc.sql  (2) đo Base KB10 và KB08  (3) KB08_02_index.sql, đo Opt KB08
           (4) KB10_02_index.sql, đo Opt KB10.  Mọi giá trị ở đây là giả định của người đo. */
USE CSDLNC_FITLIFE_HUB;
GO

/* ===== KB10: thanh toán một hóa đơn (đổi Base thành Opt khi đo bản có giải pháp) =====
   Chọn hội viên mẫu (điền vào @HV): ít hóa đơn = 1, nhiều hóa đơn = 60001. */
DECLARE @HV BIGINT = 1;
DECLARE @HD BIGINT, @T DATETIME2(0);
SELECT TOP 1 @HD = MaHoaDon,
             @T  = CASE WHEN NgayLapHoaDon > '2026-11-30 12:00:00'
                        THEN NgayLapHoaDon ELSE CAST('2026-11-30 12:00:00' AS DATETIME2(0)) END
FROM dbo.HOADON
WHERE MaHoiVien = @HV AND KetQuaThanhToan = N'Thành công'
ORDER BY ThoiDiemThanhToan DESC, MaHoaDon DESC;

CHECKPOINT;                       -- phải đặt ngoài giao dịch, trước DROPCLEANBUFFERS
BEGIN TRAN;
UPDATE dbo.HOADON               -- đặt hóa đơn về chưa thanh toán để có cái mà thanh toán
SET KetQuaThanhToan = N'Chưa thanh toán', PhuongThucThanhToan = NULL,
    ThoiDiemThanhToan = NULL, ThamChieuNguon = NULL
WHERE MaHoaDon = @HD;

DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;

EXEC dbo.usp_KB10_Base @MaHoaDon = @HD, @PhuongThuc = N'VNPay',
     @ThamChieuNguon = 'DO-Base', @ThoiDiem = @T;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
ROLLBACK TRAN;                    -- trả dữ liệu về như cũ
GO

/* ===== KB08: báo cáo doanh thu một chi nhánh, một tháng =====
   Chỉ đọc, không cần ROLLBACK. Đổi usp_KB08_Base thành usp_KB08_Opt khi đo bản có giải pháp. */
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;

EXEC dbo.usp_KB08_Base @MaCN = 'CN01', @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @ChoGiay = 0;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
