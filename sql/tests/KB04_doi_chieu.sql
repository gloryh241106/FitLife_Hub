USE CSDLNC_FITLIFE_HUB;
GO
-- Chạy sau khi CẢ HAI phiên kết thúc. Base: FAIL chứng minh bán vượt tồn dù tồn không âm.
-- Opt: đổi @Ban = 'Opt', phải PASS, đúng 1 đơn thành công, tồn cuối 0.
DECLARE @Ban VARCHAR(4) = 'Opt', @ChoPhepLoi BIT;
IF @Ban NOT IN ('Base','Opt') THROW 51100,N'Chọn Base hoặc Opt.',1;
SET @ChoPhepLoi = CASE WHEN @Ban = 'Base' THEN 1 ELSE 0 END;
EXEC dbo.usp_KB0304_DoiChieu @KB = 'KB04', @TonBanDau = 1, @ChoPhepLoi = @ChoPhepLoi;
IF @Ban = 'Opt' AND (SELECT COUNT(*) FROM dbo.HOADON WHERE MaHoaDon IN (930040001,930040002)
                    AND KetQuaThanhToan=N'Thành công') <> 1
    THROW 51101,N'Opt phải có đúng một hóa đơn thành công.',1;
SELECT MaHoaDon, KetQuaThanhToan, PhuongThucThanhToan, ThamChieuNguon
FROM dbo.HOADON WHERE MaHoaDon IN (930040001, 930040002);
SELECT name, is_disabled, is_not_trusted FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID(N'dbo.TONKHO');
GO
