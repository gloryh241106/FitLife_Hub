USE CSDLNC_FITLIFE_HUB;
GO
-- Chạy sau khi tất cả phiên đã kết thúc; mặc định đúng bộ 40 yêu cầu, tồn đầu 30.
SET NOCOUNT ON;
DECLARE @SoYeuCau INT=40,@TonBanDau INT=30,@ThanhCong INT,@DaLap INT;
EXEC dbo.usp_KB0304_DoiChieu @KB='KB03',@TonBanDau=@TonBanDau;
SELECT @DaLap=COUNT(*),@ThanhCong=SUM(CASE WHEN KetQuaThanhToan=N'Thành công' THEN 1 ELSE 0 END)
FROM dbo.HOADON WHERE MaHoaDon BETWEEN 930030001 AND 930031000 AND MaCN='KBTEST_CN';
IF @DaLap<>@SoYeuCau OR @ThanhCong<>CASE WHEN @SoYeuCau<@TonBanDau THEN @SoYeuCau ELSE @TonBanDau END
    THROW 51103,N'Số hóa đơn hoặc số thanh toán thành công chưa đúng kỳ vọng.',1;
SELECT KetQuaThanhToan,COUNT(*) AS SoHoaDon FROM dbo.HOADON
WHERE MaHoaDon BETWEEN 930030001 AND 930031000 AND MaCN='KBTEST_CN' GROUP BY KetQuaThanhToan;
SELECT MaCN,MaSP,SoLuongHienCo FROM dbo.TONKHO
WHERE MaCN='KBTEST_CN' AND MaSP IN('KB03_TEST_SP','KB03_TEST_SP_B');
SELECT name,is_disabled,is_not_trusted FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.TONKHO');
PRINT N'PASS đối chiếu tồn, doanh thu, Loyalty và số đơn. Trạng thái HET_HANG của từng yêu cầu xem requests.csv.';
GO
