USE CSDLNC_FITLIFE_HUB;
GO
DECLARE @Ban VARCHAR(4) = 'Opt'; -- phải cùng bản với phiên A
IF @Ban = 'Base'
    EXEC dbo.usp_KB04_Base 930040002, N'VNPay', 'DEMO-KB04-2', 200000, '2026-12-01T10:00:00';
ELSE IF @Ban = 'Opt'
    EXEC dbo.usp_KB04_Opt 930040002, N'VNPay', 'DEMO-KB04-2', 200000, '2026-12-01T10:00:00';
ELSE THROW 51100, N'Chọn Base hoặc Opt.', 1;
-- Opt trả HET_HANG cho một trong hai phiên; phiên thắng không cố định.
GO
