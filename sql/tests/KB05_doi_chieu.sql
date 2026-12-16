USE CSDLNC_FITLIFE_HUB;
GO
/* P3.08 - Đối chiếu usp_KB05_Opt với usp_KB05_Base (EXCEPT hai chiều + đếm dòng), in PASS/FAIL. Người làm: Hoang. Review: Thuy.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12, SAU KB05_02_proc_opt (KB05_01 tùy chọn).
   Phần A (dữ liệu thật tháng 11/2026, 750.000 check-in; nếu chưa nạp thì so trên tập rỗng, vô nghĩa): làm mới 2 lần (idempotent),
     Opt = Base cho toàn hệ thống/một chi nhánh, kỳ có ngày chưa làm mới, kỳ đi qua ngày hiện tại.
   Phần B (dữ liệu mẫu, BEGIN TRAN ... ROLLBACK, 05/03/2025 và hôm nay): lượt vắt qua khung và nửa đêm, lượt thiếu giờ ra, khung không có ai,
     ngày hiện tại dở dang, sửa tay giờ ra (LG26) rồi làm mới lại, ví dụ tính tay 11,67%.
   Đã chỉnh theo DDL thật (04/06 ddl): CHECKIN PK (MaCheckIn, MaCN); lượt Đã đóng thiếu giờ ra phải có MaNhanVienXuLy + ThoiDiemXuLyThuCong.
   KB01/KB09 không chậm đi sau khi có index (P3.19) không kiểm ở đây: nhờ Trung chạy lại trước/sau KB05_01_index.sql. */
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.usp_KB05_Opt', N'P') IS NULL OR OBJECT_ID(N'dbo.TH_LAPDAY_GIO', N'U') IS NULL
    THROW 50060, N'Chưa cài giải pháp KB05 (KB05_02_proc_opt.sql).', 1;
GO
DROP TABLE IF EXISTS #KQ;
CREATE TABLE #KQ (Ca NVARCHAR(200), KyVong NVARCHAR(100), ThucTe NVARCHAR(100));
GO
DROP PROCEDURE IF EXISTS #SoSanh;
GO
-- Opt so với Base cho một kỳ: EXCEPT hai chiều 0 dòng, số dòng bằng nhau
CREATE PROCEDURE #SoSanh @Ca NVARCHAR(150), @Tu DATE, @Den DATE, @MaCN VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    CREATE TABLE #B (MaCN VARCHAR(20), TenCN NVARCHAR(150), Ngay DATE, Gio TINYINT, TongGiayCoMat INT,
                     SucChuaToiDa INT, TyLeLapDay DECIMAL(6,2), SoLuotThieuGioRa INT);
    CREATE TABLE #O (MaCN VARCHAR(20), TenCN NVARCHAR(150), Ngay DATE, Gio TINYINT, TongGiayCoMat INT,
                     SucChuaToiDa INT, TyLeLapDay DECIMAL(6,2), SoLuotThieuGioRa INT);
    INSERT #B EXEC dbo.usp_KB05_Base @TuNgay = @Tu, @DenNgay = @Den, @MaCN = @MaCN;
    INSERT #O EXEC dbo.usp_KB05_Opt  @TuNgay = @Tu, @DenNgay = @Den, @MaCN = @MaCN;
    DECLARE @nb INT = (SELECT COUNT(*) FROM #B), @no INT = (SELECT COUNT(*) FROM #O);
    DECLARE @d1 INT = (SELECT COUNT(*) FROM (SELECT * FROM #O EXCEPT SELECT * FROM #B) x);
    DECLARE @d2 INT = (SELECT COUNT(*) FROM (SELECT * FROM #B EXCEPT SELECT * FROM #O) y);
    INSERT #KQ VALUES (@Ca + N': Opt EXCEPT Base = 0 dòng', '0', CAST(@d1 AS VARCHAR(12)));
    INSERT #KQ VALUES (@Ca + N': Base EXCEPT Opt = 0 dòng', '0', CAST(@d2 AS VARCHAR(12)));
    INSERT #KQ VALUES (@Ca + N': số dòng Opt = số dòng Base (' + CAST(@nb AS NVARCHAR(12)) + N')',
                       CAST(@nb AS VARCHAR(12)), CAST(@no AS VARCHAR(12)));
END
GO

-- PHẦN A - dữ liệu thật tháng 11/2026
DECLARE @CN VARCHAR(20) = (SELECT MIN(MaCN) FROM dbo.CHINHANH);
DECLARE @SoCN INT = (SELECT COUNT(*) FROM dbo.CHINHANH);
DECLARE @Hom DATE = CAST(SYSDATETIME() AS DATE);
DECLARE @HomMai DATE = DATEADD(DAY, 1, @Hom);
DECLARE @Chk VARCHAR(60), @Chk2 VARCHAR(60), @Dong INT;
DECLARE @SoCheckin INT = (SELECT COUNT(*) FROM dbo.CHECKIN WHERE ThoiGianVao >= '2026-11-01' AND ThoiGianVao < '2026-12-01');
PRINT CONCAT(N'A. CHECKIN tháng 11/2026: ', @SoCheckin, N' dòng; chi nhánh thử: ', @CN, N'; hôm nay: ', CONVERT(CHAR(10), @Hom, 23))

-- A1. Làm mới tháng 11 hai lần: số dòng và tổng không đổi
EXEC dbo.usp_KB05_CapNhatTongHop @TuNgay = '2026-11-01', @DenNgay = '2026-12-01';
SELECT @Dong = COUNT(*), @Chk = CONCAT(SUM(TongGiayCoMat), '|', SUM(SoLuotThieuGioRa))
FROM dbo.TH_LAPDAY_GIO WHERE Ngay >= '2026-11-01' AND Ngay < '2026-12-01';
INSERT #KQ VALUES (N'A1 làm mới tháng 11: số dòng = số CN x 24 giờ x 30 ngày', CAST(@SoCN * 24 * 30 AS VARCHAR(12)), CAST(@Dong AS VARCHAR(12)));
EXEC dbo.usp_KB05_CapNhatTongHop @TuNgay = '2026-11-01', @DenNgay = '2026-12-01';
SELECT @Dong = COUNT(*), @Chk2 = CONCAT(SUM(TongGiayCoMat), '|', SUM(SoLuotThieuGioRa))
FROM dbo.TH_LAPDAY_GIO WHERE Ngay >= '2026-11-01' AND Ngay < '2026-12-01';
INSERT #KQ VALUES (N'A1 làm mới lần 2: số dòng không đổi', CAST(@SoCN * 24 * 30 AS VARCHAR(12)), CAST(@Dong AS VARCHAR(12)));
INSERT #KQ VALUES (N'A1 làm mới lần 2: tổng giây và tổng lượt thiếu giờ ra không đổi', @Chk, @Chk2);

-- A2. Opt = Base
EXEC #SoSanh N'A2 tháng 11 toàn hệ thống', '2026-11-01', '2026-12-01', NULL;
EXEC #SoSanh N'A2 tháng 11 một chi nhánh',  '2026-11-01', '2026-12-01', @CN;
EXEC #SoSanh N'A2 một ngày một chi nhánh',  '2026-11-15', '2026-11-16', @CN;
-- A3. Kỳ có ngày chưa làm mới (tháng 10: bảng chưa có dòng, Opt phải tự tính trực tiếp) và ngày vắt qua biên tháng
EXEC #SoSanh N'A3 kỳ 28/10-03/11 (một phần chưa làm mới)', '2026-10-28', '2026-11-03', @CN;
-- A4. Kỳ đi qua ngày hiện tại (hôm nay luôn tính trực tiếp, kể cả khi bảng có dòng giả cho hôm nay)
EXEC #SoSanh N'A4 kỳ 25/11 đến hết hôm nay', '2026-11-25', @HomMai, @CN;
GO

-- A5. Xóa tạm dòng tổng hợp một ngày (giả lập quên làm mới) trong giao dịch: Opt vẫn phải bằng Base
BEGIN TRAN;
DECLARE @CN2 VARCHAR(20) = (SELECT MIN(MaCN) FROM dbo.CHINHANH);
DELETE FROM dbo.TH_LAPDAY_GIO WHERE Ngay = '2026-11-10';
EXEC #SoSanh N'A5 thiếu ngày 10/11 trong bảng tổng hợp', '2026-11-01', '2026-12-01', @CN2;
-- #KQ là bảng tạm nên ROLLBACK cũng xóa dòng vừa ghi: giữ qua biến bảng
DECLARE @R5 TABLE (Ca NVARCHAR(200), KyVong NVARCHAR(100), ThucTe NVARCHAR(100));
INSERT @R5 SELECT Ca, KyVong, ThucTe FROM #KQ WHERE Ca LIKE N'A5%';
ROLLBACK TRAN;
INSERT #KQ SELECT Ca, KyVong, ThucTe FROM @R5;
GO

/* PHẦN B - dữ liệu mẫu (rollback). TDC1 (sức chứa 10), TDC2 (20), mở 05:00-22:00; D0 = 05/03/2025 (ngày đã qua, không có dữ liệu thật).
   TDC1 D0: A 16:30-17:30, B 17:15-17:45, C 17:50-19:10, D Đang mở 17:20, E Đã đóng thiếu giờ ra 17:40
     -> 17h: 4.200 s = 11,67%, thiếu giờ ra 2 (D, E); 16h: 5,00%; 18h: 10,00%; 19h: 1,67% (cùng bộ A-D với KB05_07_kiem_tay.sql).
   TDC2: F 08:00-09:00 D0 (5,00% ở 8h); G 21:30 D0-1 -> 06:30 D0: D0 5h 5,00%, 6h 2,50%; D0-1 21h 2,50%.
   Hôm nay (TDC1): H1 04:50-05:20, H2 05:10-05:40, H3 05:20 Đang mở: 5h = 3.000 s (8,33%), thiếu giờ ra 1; 4h ngoài giờ mở cửa. */
DECLARE @D0 DATE = '2025-03-05';
DECLARE @Hom DATE = CAST(SYSDATETIME() AS DATE);
DECLARE @HomMai DATE = DATEADD(DAY, 1, @Hom);
DECLARE @Hom2 DATE = DATEADD(DAY, -2, @Hom);
DECLARE @s CHAR(10) = CONVERT(CHAR(10), @D0, 23);
DECLARE @sp CHAR(10) = CONVERT(CHAR(10), DATEADD(DAY, -1, @D0), 23);
DECLARE @h CHAR(10) = CONVERT(CHAR(10), @Hom, 23);
DECLARE @Err INT, @Dong INT, @Chk VARCHAR(60), @Chk2 VARCHAR(60), @SoCN INT;

IF EXISTS (SELECT 1 FROM dbo.CHECKIN WHERE ThoiGianVao >= DATEADD(DAY, -3, @D0) AND ThoiGianVao < DATEADD(DAY, 3, @D0))
    THROW 50061, N'Ngày thử 05/03/2025 đã có dữ liệu CHECKIN thật; đổi @D0 trong phần B.', 1;

BEGIN TRY
BEGIN TRAN;

INSERT INTO dbo.CHINHANH (MaCN, TenCN, DiaChi, SDT, GioMoCua, GioDongCua, SucChuaToiDa) VALUES
 ('TDC1', N'CN đối chiếu 1', N'1 Đường thử', '0900000011', '05:00', '22:00', 10),
 ('TDC2', N'CN đối chiếu 2', N'2 Đường thử', '0900000012', '05:00', '22:00', 20);
INSERT INTO dbo.HOIVIEN (MaHoiVien, CCCD, HoTen, GioiTinh, NgaySinh, NgayDangKy, SDT, Email, DiemLoyalty, TongChiTieu12Thang, MocCapNhatLoyalty)
SELECT 9500000000 + n, NULL, N'HV đối chiếu', NULL, NULL, '2025-01-01', '09300000' + RIGHT('0' + CAST(n AS VARCHAR(2)), 2), NULL, 0, 0, '2025-01-01'
FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) v(n);

INSERT INTO dbo.CHECKIN (MaCheckIn, MaHoiVien, MaCN, ThoiGianVao, ThoiGianRa, MaThietBi, TrangThaiLuot, MaNhanVienXuLy, ThoiDiemXuLyThuCong, MaSoHuuSpa) VALUES
 (9500000001, 9500000001, 'TDC1', @s + ' 16:30:00', @s + ' 17:30:00', 'TB-01', N'Đã đóng', NULL, NULL, NULL),   -- A
 (9500000002, 9500000002, 'TDC1', @s + ' 17:15:00', @s + ' 17:45:00', 'TB-02', N'Đã đóng', NULL, NULL, NULL),   -- B
 (9500000003, 9500000003, 'TDC1', @s + ' 17:50:00', @s + ' 19:10:00', 'TB-03', N'Đã đóng', NULL, NULL, NULL),   -- C
 (9500000004, 9500000004, 'TDC1', @s + ' 17:20:00', NULL,             'TB-04', N'Đang mở', NULL, NULL, NULL),   -- D
 -- E: DDL thật (CK_CHECKIN_ThieuGioRa, LG25/LG27) bắt buộc có người xử lý + thời điểm xử lý khi Đã đóng mà thiếu giờ ra
 (9500000005, 9500000005, 'TDC1', @s + ' 17:40:00', NULL,             'TB-05', N'Đã đóng', (SELECT MIN(MaNhanVien) FROM dbo.NHANVIEN), @s + ' 18:00:00', NULL),   -- E (xác minh thủ công, thiếu giờ ra)
 (9500000006, 9500000006, 'TDC2', @s + ' 08:00:00', @s + ' 09:00:00', 'TB-06', N'Đã đóng', NULL, NULL, NULL),   -- F
 (9500000007, 9500000007, 'TDC2', @sp + ' 21:30:00', @s + ' 06:30:00', 'TB-07', N'Đã đóng', NULL, NULL, NULL),  -- G vắt qua nửa đêm
 (9500000011, 9500000008, 'TDC1', @h + ' 04:50:00', @h + ' 05:20:00', 'TB-08', N'Đã đóng', NULL, NULL, NULL),   -- H1 hôm nay
 (9500000012, 9500000009, 'TDC1', @h + ' 05:10:00', @h + ' 05:40:00', 'TB-09', N'Đã đóng', NULL, NULL, NULL),   -- H2 hôm nay
 (9500000013, 9500000010, 'TDC1', @h + ' 05:20:00', NULL,             'TB-10', N'Đang mở', NULL, NULL, NULL);   -- H3 hôm nay

SELECT @SoCN = COUNT(*) FROM dbo.CHINHANH;

-- B1. Chưa làm mới: Opt tự tính trực tiếp, vẫn bằng Base
EXEC #SoSanh N'B1 chưa làm mới, một CN, 05/03', @D0, '2025-03-06', 'TDC1';
EXEC #SoSanh N'B1 chưa làm mới, toàn hệ thống, 04-06/03', '2025-03-04', '2025-03-07', NULL;
EXEC #SoSanh N'B1 chưa làm mới, TDC2 kỳ bắt đầu giữa lượt vắt qua nửa đêm', @D0, '2025-03-06', 'TDC2';

-- B2. Làm mới hai lần: số dòng, tổng không đổi (idempotent)
EXEC dbo.usp_KB05_CapNhatTongHop @TuNgay = '2025-03-04', @DenNgay = '2025-03-07';
SELECT @Dong = COUNT(*), @Chk = CONCAT(SUM(TongGiayCoMat), '|', SUM(SoLuotThieuGioRa)) FROM dbo.TH_LAPDAY_GIO WHERE Ngay >= '2025-03-04' AND Ngay < '2025-03-07';
INSERT #KQ VALUES (N'B2 làm mới 3 ngày: số dòng = CN x 24 x 3', CAST(@SoCN * 24 * 3 AS VARCHAR(12)), CAST(@Dong AS VARCHAR(12)));
EXEC dbo.usp_KB05_CapNhatTongHop @TuNgay = '2025-03-04', @DenNgay = '2025-03-07';
SELECT @Dong = COUNT(*), @Chk2 = CONCAT(SUM(TongGiayCoMat), '|', SUM(SoLuotThieuGioRa)) FROM dbo.TH_LAPDAY_GIO WHERE Ngay >= '2025-03-04' AND Ngay < '2025-03-07';
INSERT #KQ VALUES (N'B2 làm mới lần 2: số dòng không đổi', CAST(@SoCN * 24 * 3 AS VARCHAR(12)), CAST(@Dong AS VARCHAR(12)));
INSERT #KQ VALUES (N'B2 làm mới lần 2: tổng giây và tổng thiếu giờ ra không đổi', @Chk, @Chk2);
-- Tổng tay: TDC1 = A 3.600 + B 1.800 + C 4.800 = 10.200; TDC2 = F 3.600 + G 32.400 = 36.000; thiếu giờ ra: D, E
INSERT #KQ SELECT N'B2 tổng giây TDC1+TDC2 ngày 04-06/03 đúng tổng tay (46.200 s, 2 lượt thiếu giờ ra)', '46200|2',
       CONCAT(SUM(TongGiayCoMat), '|', SUM(SoLuotThieuGioRa)) FROM dbo.TH_LAPDAY_GIO
       WHERE Ngay >= '2025-03-04' AND Ngay < '2025-03-07' AND MaCN IN ('TDC1', 'TDC2');

-- B3. Đọc từ bảng tổng hợp vẫn bằng Base
EXEC #SoSanh N'B3 đã làm mới, một CN, 05/03', @D0, '2025-03-06', 'TDC1';
EXEC #SoSanh N'B3 đã làm mới, toàn hệ thống, 04-06/03', '2025-03-04', '2025-03-07', NULL;
EXEC #SoSanh N'B3 đã làm mới, TDC2 kỳ bắt đầu giữa lượt vắt qua nửa đêm', @D0, '2025-03-06', 'TDC2';
EXEC #SoSanh N'B3 đã làm mới, TDC2 từ 04/03', '2025-03-04', '2025-03-06', 'TDC2';

-- B4. Ví dụ tính tay (đọc từ Opt)
CREATE TABLE #T1 (MaCN VARCHAR(20), TenCN NVARCHAR(150), Ngay DATE, Gio TINYINT, TongGiayCoMat INT, SucChuaToiDa INT, TyLeLapDay DECIMAL(6,2), SoLuotThieuGioRa INT);
CREATE TABLE #T2 (MaCN VARCHAR(20), TenCN NVARCHAR(150), Ngay DATE, Gio TINYINT, TongGiayCoMat INT, SucChuaToiDa INT, TyLeLapDay DECIMAL(6,2), SoLuotThieuGioRa INT);
INSERT #T1 EXEC dbo.usp_KB05_Opt @TuNgay = @D0, @DenNgay = '2025-03-06', @MaCN = 'TDC1';
INSERT #T2 EXEC dbo.usp_KB05_Opt @TuNgay = '2025-03-04', @DenNgay = '2025-03-06', @MaCN = 'TDC2';
INSERT #KQ SELECT N'B4 TDC1 17-18h: 4.200 s, 11,67%, 2 lượt thiếu giờ ra (D Đang mở, E Đã đóng thiếu giờ ra)', '4200|11.67|2',
       CONCAT(TongGiayCoMat, '|', TyLeLapDay, '|', SoLuotThieuGioRa) FROM #T1 WHERE Gio = 17;
INSERT #KQ SELECT N'B4 TDC1 16h: 1.800 s, 5,00% (lượt A bắt đầu trước khung)', '1800|5.00|0',
       CONCAT(TongGiayCoMat, '|', TyLeLapDay, '|', SoLuotThieuGioRa) FROM #T1 WHERE Gio = 16;
INSERT #KQ SELECT N'B4 TDC1 18h: 3.600 s, 10,00% (C vắt qua khung)', '3600|10.00|0',
       CONCAT(TongGiayCoMat, '|', TyLeLapDay, '|', SoLuotThieuGioRa) FROM #T1 WHERE Gio = 18;
INSERT #KQ SELECT N'B4 TDC1 19h: 600 s, 1,67%', '600|1.67|0',
       CONCAT(TongGiayCoMat, '|', TyLeLapDay, '|', SoLuotThieuGioRa) FROM #T1 WHERE Gio = 19;
INSERT #KQ SELECT N'B4 TDC1 có đủ 17 khung trong giờ mở cửa, khung không ai (10h) vẫn hiện với 0%', '17|0|0.00',
       CONCAT((SELECT COUNT(*) FROM #T1), '|', TongGiayCoMat, '|', TyLeLapDay) FROM #T1 WHERE Gio = 10;
INSERT #KQ SELECT N'B4 TDC1 không có khung ngoài giờ mở cửa (4h, 22h)', '0', CAST(COUNT(*) AS VARCHAR(5)) FROM #T1 WHERE Gio IN (4, 22);
INSERT #KQ SELECT N'B4 TDC2 05/03: 5h = 3.600 s (5,00%), 6h = 1.800 s (2,50%) từ lượt vào 21:30 hôm trước', '3600|5.00;1800|2.50',
       (SELECT CONCAT(TongGiayCoMat, '|', TyLeLapDay) FROM #T2 WHERE Ngay = @D0 AND Gio = 5) + ';' +
       (SELECT CONCAT(TongGiayCoMat, '|', TyLeLapDay) FROM #T2 WHERE Ngay = @D0 AND Gio = 6);
INSERT #KQ SELECT N'B4 TDC2 04/03 21h: 1.800 s (2,50%) phần lượt G trước nửa đêm', '1800|2.50',
       CONCAT(TongGiayCoMat, '|', TyLeLapDay) FROM #T2 WHERE Ngay = DATEADD(DAY, -1, @D0) AND Gio = 21;
INSERT #KQ SELECT N'B4 TDC2 08h: 3.600 s (5,00%, sức chứa 20)', '3600|5.00',
       CONCAT(TongGiayCoMat, '|', TyLeLapDay) FROM #T2 WHERE Ngay = @D0 AND Gio = 8;

-- B5. Sửa tay giờ ra (LG26): bảng tổng hợp cũ lệch cho tới khi làm mới lại ngày đó
UPDATE dbo.CHECKIN SET ThoiGianRa = @s + ' 17:40:00', TrangThaiLuot = N'Đã đóng' WHERE MaCheckIn = 9500000004;   -- D ra 17:40
CREATE TABLE #B5b (MaCN VARCHAR(20), TenCN NVARCHAR(150), Ngay DATE, Gio TINYINT, TongGiayCoMat INT, SucChuaToiDa INT, TyLeLapDay DECIMAL(6,2), SoLuotThieuGioRa INT);
CREATE TABLE #B5o (MaCN VARCHAR(20), TenCN NVARCHAR(150), Ngay DATE, Gio TINYINT, TongGiayCoMat INT, SucChuaToiDa INT, TyLeLapDay DECIMAL(6,2), SoLuotThieuGioRa INT);
INSERT #B5b EXEC dbo.usp_KB05_Base @TuNgay = @D0, @DenNgay = '2025-03-06', @MaCN = 'TDC1';
INSERT #B5o EXEC dbo.usp_KB05_Opt  @TuNgay = @D0, @DenNgay = '2025-03-06', @MaCN = 'TDC1';
INSERT #KQ SELECT N'B5 sau khi sửa tay, trước khi làm mới lại: Opt (bảng cũ) khác Base đúng 1 dòng (khung 17h)', '1',
       CAST((SELECT COUNT(*) FROM (SELECT * FROM #B5o EXCEPT SELECT * FROM #B5b) x) AS VARCHAR(5));
EXEC dbo.usp_KB05_CapNhatTongHop @TuNgay = @D0, @DenNgay = '2025-03-06';
EXEC #SoSanh N'B5 sau khi gọi lại usp_KB05_CapNhatTongHop cho ngày đó', @D0, '2025-03-06', 'TDC1';
INSERT #KQ SELECT N'B5 17h sau sửa: 5.400 s, 1 lượt thiếu giờ ra (chỉ còn E)', '5400|1',
       CONCAT(TongGiayCoMat, '|', SoLuotThieuGioRa)
       FROM dbo.TH_LAPDAY_GIO WHERE MaCN = 'TDC1' AND Ngay = @D0 AND Gio = 17;

-- B6. Ngày hiện tại dở dang: luôn tính trực tiếp
INSERT dbo.TH_LAPDAY_GIO (MaCN, Ngay, Gio, TongGiayCoMat, SoLuotThieuGioRa, MocCapNhat)   -- dòng GIẢ cho hôm nay: Opt phải bỏ qua
VALUES ('TDC1', @Hom, 5, 999999, 77, SYSDATETIME());
EXEC #SoSanh N'B6 hôm nay một CN (bỏ qua dòng giả trong bảng)', @Hom, @HomMai, 'TDC1';
EXEC #SoSanh N'B6 hôm nay toàn hệ thống', @Hom, @HomMai, NULL;
EXEC #SoSanh N'B6 kỳ [hôm nay - 2, hôm nay + 1) chưa làm mới hôm qua', @Hom2, @HomMai, 'TDC1';
EXEC dbo.usp_KB05_CapNhatTongHop @TuNgay = @Hom2, @DenNgay = @Hom;   -- làm mới 2 ngày đã đóng gần nhất
EXEC #SoSanh N'B6 kỳ [hôm nay - 2, hôm nay + 1): 2 ngày từ bảng + hôm nay trực tiếp', @Hom2, @HomMai, 'TDC1';
EXEC #SoSanh N'B6 như trên, toàn hệ thống', @Hom2, @HomMai, NULL;
CREATE TABLE #T3 (MaCN VARCHAR(20), TenCN NVARCHAR(150), Ngay DATE, Gio TINYINT, TongGiayCoMat INT, SucChuaToiDa INT, TyLeLapDay DECIMAL(6,2), SoLuotThieuGioRa INT);
INSERT #T3 EXEC dbo.usp_KB05_Opt @TuNgay = @Hom, @DenNgay = @HomMai, @MaCN = 'TDC1';
INSERT #KQ SELECT N'B6 hôm nay 5h: 3.000 s, 8,33%, 1 lượt thiếu giờ ra (H3 Đang mở)', '3000|8.33|1',
       CONCAT(TongGiayCoMat, '|', TyLeLapDay, '|', SoLuotThieuGioRa) FROM #T3 WHERE Gio = 5;
INSERT #KQ SELECT N'B6 hôm nay không có khung 4h (ngoài giờ mở cửa)', '0', CAST(COUNT(*) AS VARCHAR(5)) FROM #T3 WHERE Gio = 4;
INSERT #KQ SELECT N'B6 làm mới không đụng tới hôm nay (dòng giả vẫn còn đúng 1 dòng)', '1',
       CAST(COUNT(*) AS VARCHAR(5)) FROM dbo.TH_LAPDAY_GIO WHERE MaCN = 'TDC1' AND Ngay = @Hom;

-- B7. Lỗi đầu vào
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB05_CapNhatTongHop @TuNgay = @Hom, @DenNgay = @HomMai; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT #KQ VALUES (N'B7 làm mới ngày hiện tại bị từ chối (50052)', '50052', CAST(@Err AS VARCHAR(10)));
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB05_CapNhatTongHop @TuNgay = @D0, @DenNgay = @D0; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT #KQ VALUES (N'B7 làm mới @TuNgay >= @DenNgay bị từ chối (50050)', '50050', CAST(@Err AS VARCHAR(10)));
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB05_Opt @TuNgay = '2025-03-06', @DenNgay = '2025-03-05'; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT #KQ VALUES (N'B7 Opt @TuNgay >= @DenNgay bị từ chối (50050, giống Base)', '50050', CAST(@Err AS VARCHAR(10)));
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB05_Base @TuNgay = '2025-03-06', @DenNgay = '2025-03-05'; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT #KQ VALUES (N'B7 Base @TuNgay >= @DenNgay bị từ chối (50050)', '50050', CAST(@Err AS VARCHAR(10)));
EXEC #SoSanh N'B7 mã chi nhánh không tồn tại', @D0, '2025-03-06', 'TKHONGCO';

DECLARE @RB TABLE (Ca NVARCHAR(200), KyVong NVARCHAR(100), ThucTe NVARCHAR(100));
INSERT @RB SELECT Ca, KyVong, ThucTe FROM #KQ WHERE Ca LIKE N'B%';
ROLLBACK TRAN;
INSERT #KQ SELECT Ca, KyVong, ThucTe FROM @RB;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT #KQ VALUES (CONCAT(N'LỖI phần B: [', ERROR_NUMBER(), N'] ', LEFT(ERROR_MESSAGE(), 120), N' (dòng ', ERROR_LINE(), N')'), 'OK', 'LOI');
END CATCH
GO

-- Kết quả
SELECT CASE WHEN KyVong = ThucTe THEN 'PASS' ELSE 'FAIL' END AS KetQua, Ca, KyVong, ThucTe
FROM #KQ ORDER BY CASE WHEN KyVong = ThucTe THEN 1 ELSE 0 END, Ca;
DECLARE @Fail INT = (SELECT COUNT(*) FROM #KQ WHERE KyVong <> ThucTe OR ThucTe IS NULL OR KyVong IS NULL);
DECLARE @Tong INT = (SELECT COUNT(*) FROM #KQ);
PRINT CONCAT(N'TỔNG KẾT KB05 doi_chieu: ', @Tong - @Fail, N'/', @Tong, N' ca PASS, ', @Fail, N' ca FAIL.');
IF @Fail > 0 RAISERROR(N'KB05 doi_chieu: có ca FAIL.', 16, 1);
GO
DROP TABLE IF EXISTS #KQ;
DROP PROCEDURE IF EXISTS #SoSanh;
GO
