/* Kiểm thử chức năng KB01, KB02, KB09: mỗi ca chạy trên cả hai bản Base và Opt, phải cho cùng kết quả. Người làm: Hoàng.
   Điều kiện: đã chạy KB01_01_proc.sql, KB02_01_proc.sql và nạp dữ liệu mô phỏng. Có hay không có chỉ mục đều chạy được.
   Dòng thử có MaCheckIn, MaLichHen từ 990000001 và được xóa sau từng ca. Ca hai phiên nằm ở KB01_02_09_dong_thoi.ps1. */
USE CSDLNC_FITLIFE_HUB;
GO
SET NOCOUNT ON;
DECLARE @Ca TABLE (Stt INT IDENTITY PRIMARY KEY, KB CHAR(4), Ca NVARCHAR(100), ChuanBi NVARCHAR(300), ThamSo NVARCHAR(300), KyVong NVARCHAR(50));
DECLARE @KQ TABLE (Stt INT, KB CHAR(4), Ban VARCHAR(4), Ca NVARCHAR(100), KyVong NVARCHAR(50), ThucTe NVARCHAR(50));
INSERT INTO @Ca (KB, Ca, ChuanBi, ThamSo, KyVong) VALUES
    ('KB01', N'Hội viên 1 có quyền DV01 tại CN12', N'', N'@M, 1, ''CN12'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'Ghi mới'),
    ('KB01', N'Hội viên 38 có quyền DV01 tại CN12', N'', N'@M, 38, ''CN12'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'Ghi mới'),
    ('KB01', N'Hội viên 6 có quyền DV02 tại CN12', N'', N'@M, 6, ''CN12'', ''DV02'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'Ghi mới'),
    ('KB01', N'Hội viên 40 có quyền DV02 tại CN12', N'', N'@M, 40, ''CN12'', ''DV02'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'Ghi mới'),
    ('KB01', N'Gửi lại đúng sự kiện cũ', N'@M, 1, ''CN12'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'@M, 1, ''CN12'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'Trả kết quả cũ'),
    ('KB01', N'Mã check-in đã dùng cho hội viên khác', N'@M, 1, ''CN12'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'@M, 38, ''CN12'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'50106'),
    ('KB09', N'Hội viên vừa check-in, quét lần hai ở chi nhánh khác', N'@M + 1, 1, ''CN12'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'@M, 1, ''CN01'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'50107'),
    ('KB09', N'Hội viên 11 đang có lượt mở sẵn', N'', N'@M, 11, ''CN12'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'50107'),
    ('KB01', N'Thiếu mã thiết bị', N'', N'@M, 1, ''CN12'', ''DV01'', NULL, NULL, ''2026-12-01T07:00:00''', N'50101'),
    ('KB01', N'Hội viên không tồn tại', N'', N'@M, 99999999, ''CN12'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'50102'),
    ('KB01', N'Chi nhánh không tồn tại', N'', N'@M, 1, ''CN99'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'50103'),
    ('KB01', N'Dịch vụ không tồn tại', N'', N'@M, 1, ''CN12'', ''DV99'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'50104'),
    ('KB01', N'CN12 không có DV03', N'', N'@M, 1, ''CN12'', ''DV03'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'50105'),
    ('KB01', N'Hội viên 42006 không có quyền', N'', N'@M, 42006, ''CN01'', ''DV01'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'50111'),
    ('KB01', N'Vé Spa hợp lệ', N'', N'@M, 51007, ''CN01'', ''DV05'', ''GATE01'', 65, ''2026-12-01T07:00:00''', N'Ghi mới'),
    ('KB01', N'Spa nhưng không chỉ rõ vé', N'', N'@M, 51007, ''CN01'', ''DV05'', ''GATE01'', NULL, ''2026-12-01T07:00:00''', N'50108'),
    ('KB01', N'Vé Spa không tồn tại', N'', N'@M, 51007, ''CN01'', ''DV05'', ''GATE01'', 99999999, ''2026-12-01T07:00:00''', N'50109'),
    ('KB01', N'Vé Spa đã dùng', N'', N'@M, 57647, ''CN01'', ''DV05'', ''GATE01'', 44571, ''2026-12-01T07:00:00''', N'50110'),
    ('KB02', N'Đặt lịch hợp lệ', N'', N'@M, 42004, 63, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'Ghi mới'),
    ('KB02', N'Gửi lại đúng yêu cầu cũ', N'@M, 42004, 63, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'@M, 42004, 63, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'Trả kết quả cũ'),
    ('KB02', N'Mã lịch hẹn đã có với nội dung khác', N'@M, 42004, 63, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'@M, 42005, 74, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'50207'),
    ('KB02', N'PT trùng đúng khung giờ', N'@M + 1, 42004, 63, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'@M, 42005, 74, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'50212'),
    ('KB02', N'PT trùng một phần, lệch 30 phút', N'@M + 1, 42004, 63, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'@M, 42005, 74, ''NV007'', ''CN02'', ''2026-12-02T10:30:00'', ''2026-12-02T11:30:00''', N'50212'),
    ('KB02', N'Hai buổi liền nhau 10-11 và 11-12', N'@M + 1, 42004, 63, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'@M, 42005, 74, ''NV007'', ''CN02'', ''2026-12-02T11:00:00'', ''2026-12-02T12:00:00''', N'Ghi mới'),
    ('KB02', N'Thiếu PT', N'', N'@M, 42004, 63, NULL, ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'50201'),
    ('KB02', N'Giờ bắt đầu sau giờ kết thúc', N'', N'@M, 42004, 63, ''NV007'', ''CN02'', ''2026-12-02T12:00:00'', ''2026-12-02T11:00:00''', N'50202'),
    ('KB02', N'Quyền không tồn tại', N'', N'@M, 42004, 99999999, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'50203'),
    ('KB02', N'Nhân viên không tồn tại', N'', N'@M, 42004, 63, ''NV99999'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'50204'),
    ('KB02', N'Chi nhánh không tồn tại', N'', N'@M, 42004, 63, ''NV007'', ''CN99'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'50206'),
    ('KB02', N'Quyền của hội viên khác', N'', N'@M, 42005, 63, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'50209'),
    ('KB02', N'Ngoài thời hạn của quyền', N'', N'@M, 42004, 63, ''NV007'', ''CN02'', ''2030-01-01T10:00:00'', ''2030-01-01T11:00:00''', N'50210'),
    ('KB02', N'Quyền không có dịch vụ PT', N'', N'@M, 51007, 65, ''NV007'', ''CN02'', ''2026-12-02T10:00:00'', ''2026-12-02T11:00:00''', N'50211');

DECLARE @i INT = 1, @n INT = (SELECT COUNT(*) FROM @Ca), @Ban VARCHAR(4), @KB CHAR(4), @CB NVARCHAR(300), @TS NVARCHAR(300),
        @Dau NVARCHAR(200), @Lenh NVARCHAR(600), @TT NVARCHAR(50), @Truoc INT;
WHILE @i <= @n * 2
BEGIN
    SELECT @Ban = CASE WHEN @i % 2 = 1 THEN 'Base' ELSE 'Opt' END, @KB = KB, @CB = ChuanBi, @TS = ThamSo FROM @Ca WHERE Stt = (@i + 1) / 2;
    DELETE FROM dbo.CHECKIN WHERE MaCheckIn > 990000000;
    DELETE FROM dbo.LICHHEN WHERE MaLichHen > 990000000;
    BEGIN TRY
        SET @Dau = N'EXEC dbo.usp_' + @KB + N'_' + @Ban + N' ';
        IF @CB <> N''
        BEGIN
            SET @Lenh = @Dau + REPLACE(REPLACE(@CB, N'@M + 1', N'990000002'), N'@M', N'990000001');
            EXEC (@Lenh);
        END;
        SET @Truoc = (SELECT COUNT(*) FROM dbo.CHECKIN WHERE MaCheckIn > 990000000) + (SELECT COUNT(*) FROM dbo.LICHHEN WHERE MaLichHen > 990000000);
        SET @Lenh = @Dau + REPLACE(@TS, N'@M', N'990000001');
        EXEC (@Lenh);
        SET @TT = CASE (SELECT COUNT(*) FROM dbo.CHECKIN WHERE MaCheckIn > 990000000) + (SELECT COUNT(*) FROM dbo.LICHHEN WHERE MaLichHen > 990000000) - @Truoc
                  WHEN 1 THEN N'Ghi mới' WHEN 0 THEN N'Trả kết quả cũ' END;
    END TRY
    BEGIN CATCH
        SET @TT = CAST(ERROR_NUMBER() AS NVARCHAR(50));
    END CATCH;
    INSERT INTO @KQ SELECT Stt, KB, @Ban, Ca, KyVong, @TT FROM @Ca WHERE Stt = (@i + 1) / 2;
    SET @i += 1;
END;
DELETE FROM dbo.CHECKIN WHERE MaCheckIn > 990000000;
DELETE FROM dbo.LICHHEN WHERE MaLichHen > 990000000;

SELECT Stt, KB, Ban, Ca, KyVong, ThucTe, CASE WHEN KyVong = ThucTe THEN 'PASS' ELSE 'FAIL' END AS KetQua FROM @KQ ORDER BY Stt, Ban;
SELECT COUNT(*) AS SoCa, SUM(CASE WHEN KyVong = ThucTe THEN 1 ELSE 0 END) AS SoPass FROM @KQ;
GO
