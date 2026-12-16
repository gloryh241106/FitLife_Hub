USE CSDLNC_FITLIFE_HUB;
GO
-- Chạy lại trước MỖI cặp phiên Base/Opt, sau khi hai phiên trước kết thúc.
EXEC dbo.usp_KB0304_ChuanBi @KB = 'KB04';
SELECT * FROM dbo.TONKHO WHERE MaCN = 'KBTEST_CN' AND MaSP = 'KB04_TEST_SP';
GO
