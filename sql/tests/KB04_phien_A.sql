USE CSDLNC_FITLIFE_HUB;
GO
-- Đặt cùng Base/Opt ở cả hai tab. Chạy A rồi chạy B trong vòng 3 giây.
DECLARE @Ban VARCHAR(4) = 'Opt'; -- đổi thành Opt sau khi chuẩn bị lại
IF @Ban = 'Base'
    EXEC dbo.usp_KB04_Base 930040001, N'VNPay', 'DEMO-KB04-1', 200000, '2026-12-01T10:00:00';
ELSE IF @Ban = 'Opt'
    EXEC dbo.usp_KB04_Opt 930040001, N'VNPay', 'DEMO-KB04-1', 200000, '2026-12-01T10:00:00';
ELSE THROW 51100, N'Chọn Base hoặc Opt.', 1;
GO
