USE CSDLNC_FITLIFE_HUB;
GO
/* Chỉ vùng demo KB03, không reset KB04. Chạy riêng, ngoài các phiên tải.
   Sai kỳ vọng sẽ THROW. Không dùng kết quả file này làm số đo hiệu năng. */
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @Ban VARCHAR(4)='Base',@SQL NVARCHAR(MAX);
WHILE @Ban IS NOT NULL
BEGIN
    EXEC dbo.usp_KB0304_ChuanBi 'KB03',2,1;
    SET @SQL=N'EXEC dbo.usp_KB03_'+@Ban+N' 930030001,N''VNPay'',''KB03-TEST-1'',160000,''2026-12-01T10:00:00'',0;';
    EXEC sys.sp_executesql @SQL;
    EXEC sys.sp_executesql @SQL; -- gửi lại cùng nguồn: không áp dụng lần hai
    SET @SQL=N'EXEC dbo.usp_KB03_'+@Ban+N' 930030002,N''VNPay'',''KB03-TEST-2'',160000,''2026-12-01T10:00:00'',0;';
    EXEC sys.sp_executesql @SQL; -- hết hàng
    EXEC dbo.usp_KB0304_DoiChieu 'KB03',1;
    IF (SELECT COUNT(*) FROM dbo.HOADON WHERE MaHoaDon IN(930030001,930030002) AND KetQuaThanhToan=N'Thành công')<>1
       OR (SELECT SUM(DiemLoyalty) FROM dbo.HOIVIEN WHERE MaHoiVien IN(930030001,930030002))<>1
        THROW 51104,N'Sai gửi lặp/hết hàng hoặc cộng điểm nhiều lần.',1;
    SELECT @Ban AS PhienBan,N'PASS gửi lặp, hết hàng, doanh thu và Loyalty' AS KetQua;
    SET @Ban=CASE WHEN @Ban='Base' THEN 'Opt' ELSE NULL END;
END;

BEGIN TRY
    EXEC dbo.usp_KB03_Opt 930030002,N'VNPay','KB03-TEST-1',160000,'2026-12-01T10:00:00',0;
    THROW 51104,N'Nguồn của hóa đơn khác phải bị từ chối.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>51005 THROW;
    SELECT N'PASS nguồn trùng trên hóa đơn khác' AS KetQua;
END CATCH;
BEGIN TRY
    EXEC dbo.usp_KB03_Opt 930030002,N'VNPay','KB03-SAI-TIEN',159999,'2026-12-01T10:00:00',0;
    THROW 51104,N'Sai số tiền phải bị từ chối.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>51007 THROW;
    SELECT N'PASS sai số tiền' AS KetQua;
END CATCH;
EXEC dbo.usp_KB0304_DoiChieu 'KB03',1;

-- Gây lỗi trong Loyalty sau khi tồn và hóa đơn đã UPDATE: toàn bộ phải rollback.
EXEC dbo.usp_KB0304_ChuanBi 'KB03',2,1;
UPDATE dbo.HOIVIEN SET DiemLoyalty=9223372036854775807 WHERE MaHoiVien=930030001;
BEGIN TRY
    EXEC dbo.usp_KB03_Opt 930030001,N'VNPay','KB03-LOYALTY-FAIL',160000,'2026-12-01T10:00:00',0;
    THROW 51104,N'Phải quan sát được lỗi tràn BIGINT ở Loyalty.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>8115 THROW;
END CATCH;
IF (SELECT SoLuongHienCo FROM dbo.TONKHO WHERE MaCN='KBTEST_CN' AND MaSP='KB03_TEST_SP')<>1
   OR EXISTS(SELECT 1 FROM dbo.HOADON WHERE MaHoaDon=930030001
             AND (KetQuaThanhToan<>N'Chưa thanh toán' OR ThamChieuNguon IS NOT NULL))
    THROW 51104,N'Chưa rollback đủ tồn và hóa đơn khi Loyalty lỗi.',1;
SELECT N'PASS rollback sau giảm tồn khi Loyalty lỗi' AS KetQua;
EXEC dbo.usp_KB0304_ChuanBi 'KB03'; -- trả về bộ 40 yêu cầu/tồn 30
PRINT N'PASS tất cả ca chức năng KB03. Chưa phải kết quả tải đồng thời.';
GO
