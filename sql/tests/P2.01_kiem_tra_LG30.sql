/* P2.01 - Kiểm tra LG30 (khoảng công tác hợp lệ, không chồng lấn) và điều chuyển LG31. Người làm: Hoang. Review: Trung.
   Chạy SAU 01 và 02 (sql/ddl) trên CSDL CSDLNC_FITLIFE_HUB; dùng mã test riêng P201_* nên chạy được cả khi đã nạp CSV.
   Mỗi ca nằm trong BEGIN TRAN ... ROLLBACK nên không để lại dữ liệu; in PASS/FAIL và TỔNG KẾT. Kỳ vọng 7/7 PASS.
   Trigger trg_LICHSU_CONGTAC_KhongChongLan tự ROLLBACK khi vi phạm nên rollback sau ca chỉ chạy khi @@TRANCOUNT > 0.
   Không chạy trong transaction ngoài: trigger sẽ rollback cả transaction đó. */
USE CSDLNC_FITLIFE_HUB
GO
SET QUOTED_IDENTIFIER ON;   -- unique index có lọc cần QUOTED_IDENTIFIER ON (sqlcmd mặc định OFF)
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT OFF;

CREATE TABLE #KQ (Ca NVARCHAR(100), KyVong NVARCHAR(30), ThucTe NVARCHAR(30));
DECLARE @Err INT, @dangMo INT, @cn VARCHAR(20), @t DATETIME2(0) = '2026-11-15 00:00:00';

-- (a) Hai khoảng nối tiếp [01/11, 15/11) + [15/11, NULL): hợp lệ
SET @Err = 0;
BEGIN TRY
    BEGIN TRAN;
    INSERT dbo.CHINHANH VALUES ('P201_CN1', N'P2.01 CN test 1', N'Địa chỉ 1', '0900000001', '05:00', '22:00', 100),
                               ('P201_CN2', N'P2.01 CN test 2', N'Địa chỉ 2', '0900000002', '05:00', '22:00', 100);
    INSERT dbo.NHANVIEN VALUES ('P201_NV1', N'P2.01 PT test', '0911111111', N'PT', 10000000);
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-01', '2026-11-15', 'P201_CN1');
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-15', NULL,         'P201_CN1');
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;
INSERT #KQ VALUES (N'(a) Khoảng nối tiếp hợp lệ', '0', @Err);

-- (b) Chồng lấn [01/11, 20/11) + [15/11, NULL): lỗi 50030
SET @Err = 0;
BEGIN TRY
    BEGIN TRAN;
    INSERT dbo.CHINHANH VALUES ('P201_CN1', N'P2.01 CN test 1', N'Địa chỉ 1', '0900000001', '05:00', '22:00', 100),
                               ('P201_CN2', N'P2.01 CN test 2', N'Địa chỉ 2', '0900000002', '05:00', '22:00', 100);
    INSERT dbo.NHANVIEN VALUES ('P201_NV1', N'P2.01 PT test', '0911111111', N'PT', 10000000);
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-01', '2026-11-20', 'P201_CN1');
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-15', NULL,         'P201_CN1');
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;
INSERT #KQ VALUES (N'(b) Chồng lấn bị từ chối (50030)', '50030', @Err);

-- (c) Hai khoảng đang mở của cùng nhân viên: lỗi unique có lọc (2601)
SET @Err = 0;
BEGIN TRY
    BEGIN TRAN;
    INSERT dbo.CHINHANH VALUES ('P201_CN1', N'P2.01 CN test 1', N'Địa chỉ 1', '0900000001', '05:00', '22:00', 100),
                               ('P201_CN2', N'P2.01 CN test 2', N'Địa chỉ 2', '0900000002', '05:00', '22:00', 100);
    INSERT dbo.NHANVIEN VALUES ('P201_NV1', N'P2.01 PT test', '0911111111', N'PT', 10000000);
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-01', NULL, 'P201_CN1');
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-10', NULL, 'P201_CN1');
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;
INSERT #KQ VALUES (N'(c) Hai khoảng mở bị từ chối (unique lọc 2601)', '2601', @Err);

-- (d) Kết thúc = bắt đầu: lỗi CHECK (547)
SET @Err = 0;
BEGIN TRY
    BEGIN TRAN;
    INSERT dbo.CHINHANH VALUES ('P201_CN1', N'P2.01 CN test 1', N'Địa chỉ 1', '0900000001', '05:00', '22:00', 100),
                               ('P201_CN2', N'P2.01 CN test 2', N'Địa chỉ 2', '0900000002', '05:00', '22:00', 100);
    INSERT dbo.NHANVIEN VALUES ('P201_NV1', N'P2.01 PT test', '0911111111', N'PT', 10000000);
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-10', '2026-11-10', 'P201_CN1');
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;
INSERT #KQ VALUES (N'(d) Kết thúc <= bắt đầu bị từ chối (CHECK 547)', '547', @Err);

-- (e) Quay lại chi nhánh cũ bằng khoảng mới: CN1 -> CN2 -> CN1 hợp lệ
SET @Err = 0;
BEGIN TRY
    BEGIN TRAN;
    INSERT dbo.CHINHANH VALUES ('P201_CN1', N'P2.01 CN test 1', N'Địa chỉ 1', '0900000001', '05:00', '22:00', 100),
                               ('P201_CN2', N'P2.01 CN test 2', N'Địa chỉ 2', '0900000002', '05:00', '22:00', 100);
    INSERT dbo.NHANVIEN VALUES ('P201_NV1', N'P2.01 PT test', '0911111111', N'PT', 10000000);
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-01', '2026-11-10', 'P201_CN1');
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-10', '2026-11-20', 'P201_CN2');
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-20', NULL,         'P201_CN1');
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;
INSERT #KQ VALUES (N'(e) Quay lại chi nhánh cũ bằng khoảng mới', '0', @Err);

-- (f) Điều chuyển LG31: đóng khoảng cũ tại t rồi mở khoảng mới tại t, cùng giao dịch. Sau đó còn đúng 1 khoảng mở và nơi công tác tại t là CN mới
SET @Err = 0; SET @dangMo = NULL; SET @cn = NULL;
BEGIN TRY
    BEGIN TRAN;
    INSERT dbo.CHINHANH VALUES ('P201_CN1', N'P2.01 CN test 1', N'Địa chỉ 1', '0900000001', '05:00', '22:00', 100),
                               ('P201_CN2', N'P2.01 CN test 2', N'Địa chỉ 2', '0900000002', '05:00', '22:00', 100);
    INSERT dbo.NHANVIEN VALUES ('P201_NV1', N'P2.01 PT test', '0911111111', N'PT', 10000000);
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-01', NULL, 'P201_CN1');
    UPDATE dbo.LICHSU_CONGTAC SET ThoiDiemKetThuc = @t WHERE MaNhanVien = 'P201_NV1' AND ThoiDiemKetThuc IS NULL;
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', @t, NULL, 'P201_CN2');
    SELECT @dangMo = COUNT(*) FROM dbo.LICHSU_CONGTAC WHERE MaNhanVien = 'P201_NV1' AND ThoiDiemKetThuc IS NULL;
    SELECT @cn = MaCN FROM dbo.LICHSU_CONGTAC   -- khoảng gồm đầu, không gồm cuối: đúng mốc t là chi nhánh mới
     WHERE MaNhanVien = 'P201_NV1' AND ThoiDiemBatDau <= @t AND (ThoiDiemKetThuc IS NULL OR @t < ThoiDiemKetThuc);
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;
INSERT #KQ VALUES (N'(f) Điều chuyển LG31 (đóng + mở cùng t): 1 khoảng mở, CN tại t', N'0|1|P201_CN2', CONCAT(@Err, '|', @dangMo, '|', @cn));

-- (g) UPDATE kéo dài khoảng cũ gây chồng lấn: trigger bắt (50030)
SET @Err = 0;
BEGIN TRY
    BEGIN TRAN;
    INSERT dbo.CHINHANH VALUES ('P201_CN1', N'P2.01 CN test 1', N'Địa chỉ 1', '0900000001', '05:00', '22:00', 100),
                               ('P201_CN2', N'P2.01 CN test 2', N'Địa chỉ 2', '0900000002', '05:00', '22:00', 100);
    INSERT dbo.NHANVIEN VALUES ('P201_NV1', N'P2.01 PT test', '0911111111', N'PT', 10000000);
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-01', '2026-11-15', 'P201_CN1');
    INSERT dbo.LICHSU_CONGTAC VALUES ('P201_NV1', '2026-11-15', NULL,         'P201_CN1');
    UPDATE dbo.LICHSU_CONGTAC SET ThoiDiemKetThuc = '2026-11-20' WHERE MaNhanVien = 'P201_NV1' AND ThoiDiemBatDau = '2026-11-01';
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRAN;
INSERT #KQ VALUES (N'(g) UPDATE gây chồng lấn bị từ chối (50030)', '50030', @Err);

SELECT CASE WHEN KyVong = ThucTe THEN 'PASS' ELSE 'FAIL' END AS KetQua, Ca, KyVong, ThucTe FROM #KQ;
DECLARE @Fail INT = (SELECT COUNT(*) FROM #KQ WHERE KyVong <> ThucTe OR ThucTe IS NULL), @Tong INT = (SELECT COUNT(*) FROM #KQ);
PRINT CONCAT(N'TỔNG KẾT: ', @Tong - @Fail, N'/', @Tong, N' ca PASS, ', @Fail, N' ca FAIL.');
DROP TABLE #KQ;
GO
