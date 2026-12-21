/* Kiểm thử toàn vẹn KB10, HOIVIEN, QUYTAC_HANG (một phiên). Không đo hiệu năng.
   Điều kiện: đã chạy DDL 01 đến 06, KB10_01_proc.sql (và chỉ mục nếu muốn); CHỈ chạy trên CSDL thử,
   vì ca "hết kỳ" gọi usp_KB10_LamMoiHangNgay (đổi mọi hội viên). Nếu có hội viên ngoài vùng thử
   (MaHoiVien < 990000) thì ca đó tự bỏ qua. Dữ liệu thử dùng mã lớn (MaHoiVien 990xxx, MaHoaDon 99xxxxxx,
   MaCN 'KT_CN', MaNhanVien 'KT_NV', MaSP 'KT_SP') và được xóa ở đầu và cuối script.
   Các ca đồng thời (hai phiên) nằm ở chay_kiem_thu_dong_thoi.ps1.
   Kết quả: bảng cuối cùng, mỗi ca một dòng PASS hoặc FAIL. */
SET NOCOUNT ON;
SET XACT_ABORT OFF;

/* ---------- dọn dữ liệu thử cũ ---------- */
DELETE FROM dbo.CHITIET_HOADON WHERE MaHoaDon >= 99000000;
DELETE FROM dbo.HOADON         WHERE MaHoaDon >= 99000000;
DELETE FROM dbo.HOIVIEN        WHERE MaHoiVien >= 990000;
DELETE FROM dbo.SANPHAM        WHERE MaSP = 'KT_SP';
DELETE FROM dbo.NHANVIEN       WHERE MaNhanVien = 'KT_NV';
DELETE FROM dbo.CHINHANH       WHERE MaCN = 'KT_CN';

INSERT INTO dbo.CHINHANH (MaCN, TenCN, DiaChi, SDT, GioMoCua, GioDongCua, SucChuaToiDa)
VALUES ('KT_CN', N'Chi nhánh thử', N'Địa chỉ thử', '0900000000', '06:00', '22:00', 100);
INSERT INTO dbo.NHANVIEN (MaNhanVien, HoTen, SDT, ChucVu, LuongCoBan)
VALUES ('KT_NV', N'Nhân viên thử', '0900000001', N'Bán hàng', 0);
INSERT INTO dbo.SANPHAM (MaSP, TenSP, Loai, GiaTien) VALUES ('KT_SP', N'Sản phẩm thử', N'Thử', 1000);

IF OBJECT_ID('tempdb..#KQ') IS NOT NULL DROP TABLE #KQ;
CREATE TABLE #KQ (Stt INT IDENTITY(1,1), Nhom NVARCHAR(30), Ca NVARCHAR(120), KyVong NVARCHAR(200),
                  ThucTe NVARCHAR(300), KetQua AS CASE WHEN KyVong = ThucTe THEN 'PASS' ELSE 'FAIL' END);
GO

/* ---------- hàm trợ giúp (thủ tục tạm, mất khi đóng phiên) ---------- */
-- Thêm một hội viên thử với điểm, chi tiêu, mốc cho trước.
CREATE OR ALTER PROCEDURE #TaoHV @Ma BIGINT, @Diem BIGINT, @ChiTieu DECIMAL(19,0), @Moc DATETIME2(0)
AS INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT, DiemLoyalty, TongChiTieu12Thang, MocCapNhatLoyalty)
   VALUES (@Ma, N'Hội viên thử', '2025-01-01', CONCAT('09', RIGHT(CONCAT('00000000', @Ma), 8)), @Diem, @ChiTieu, @Moc);
GO
-- Thêm hóa đơn thử. @TrangThai = N'Chưa thanh toán' (kèm một dòng bán nếu @DonGia không NULL)
-- hoặc N'Thành công' (đã thanh toán lúc @ThoiDiemTT, VNPay, nguồn 'KT-<mã>').
CREATE OR ALTER PROCEDURE #TaoHD @Ma BIGINT, @MaHV BIGINT, @DonGia DECIMAL(19,0), @TrangThai NVARCHAR(30),
                                 @NgayLap DATETIME2(0), @ThoiDiemTT DATETIME2(0) = NULL
AS
BEGIN
    INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN,
                            PhuongThucThanhToan, ThoiDiemThanhToan, KetQuaThanhToan, ThamChieuNguon)
    VALUES (@Ma, @NgayLap, 'KT_NV', @MaHV, 'KT_CN',
            CASE WHEN @TrangThai = N'Thành công' THEN N'VNPay' END, @ThoiDiemTT, @TrangThai,
            CASE WHEN @TrangThai = N'Thành công' THEN CONCAT('KT-', @Ma) END);
    IF @DonGia IS NOT NULL
        INSERT INTO dbo.CHITIET_HOADON (MaChiTiet, MaHoaDon, MaGoi, MaSP, SoLuong, DonGia, TyLeGiamGia)
        VALUES (@Ma, @Ma, NULL, 'KT_SP', 1, @DonGia, 0);
END;
GO
-- Chạy một lệnh trong giao dịch rồi ROLLBACK. @RangBuoc = tên ràng buộc/chỉ mục phải xuất hiện trong thông báo lỗi;
-- NULL nghĩa là lệnh phải chạy được (không lỗi).
CREATE OR ALTER PROCEDURE #ThuLenh @Nhom NVARCHAR(30), @Ca NVARCHAR(120), @Lenh NVARCHAR(MAX), @RangBuoc NVARCHAR(128) = NULL
AS
BEGIN
    DECLARE @Loi NVARCHAR(MAX) = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @Lenh;
    END TRY
    BEGIN CATCH
        SET @Loi = ERROR_MESSAGE();
    END CATCH;
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    INSERT INTO #KQ (Nhom, Ca, KyVong, ThucTe)
    VALUES (@Nhom, @Ca,
            CASE WHEN @RangBuoc IS NULL THEN N'chạy được' ELSE CONCAT(N'lỗi ', @RangBuoc) END,
            CASE WHEN @Loi IS NULL THEN N'chạy được'
                 WHEN @RangBuoc IS NOT NULL AND @Loi LIKE CONCAT('%', @RangBuoc, '%') THEN CONCAT(N'lỗi ', @RangBuoc)
                 ELSE LEFT(CONCAT(N'lỗi khác: ', @Loi), 300) END);
END;
GO
-- So một giá trị thực tế với kỳ vọng (chuỗi) và ghi vào #KQ.
CREATE OR ALTER PROCEDURE #So @Nhom NVARCHAR(30), @Ca NVARCHAR(120), @KyVong NVARCHAR(200), @ThucTe NVARCHAR(300)
AS INSERT INTO #KQ (Nhom, Ca, KyVong, ThucTe) VALUES (@Nhom, @Ca, @KyVong, @ThucTe);
GO

/* ===================== A. HOIVIEN: CHECK, UNIQUE, PK, FK ===================== */
DECLARE @T NVARCHAR(300);

EXEC #ThuLenh N'HOIVIEN', N'NgaySinh sau NgayDangKy', N'INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT, NgaySinh) VALUES (990201, N''t'', ''2025-01-01'', ''0911000001'', ''2025-01-02'')', N'CK_HOIVIEN_NgaySinh';
EXEC #ThuLenh N'HOIVIEN', N'NgaySinh trùng NgayDangKy (biên, hợp lệ)', N'INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT, NgaySinh) VALUES (990202, N''t'', ''2025-01-01'', ''0911000002'', ''2025-01-01'')';
EXEC #ThuLenh N'HOIVIEN', N'DiemLoyalty âm', N'INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT, DiemLoyalty) VALUES (990203, N''t'', ''2025-01-01'', ''0911000003'', -1)', N'CK_HOIVIEN_Diem';
EXEC #ThuLenh N'HOIVIEN', N'TongChiTieu12Thang âm', N'INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT, TongChiTieu12Thang) VALUES (990204, N''t'', ''2025-01-01'', ''0911000004'', -1)', N'CK_HOIVIEN_ChiTieu';
EXEC #ThuLenh N'HOIVIEN', N'CCCD trùng (khác NULL)', N'INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT, CCCD) VALUES (990205, N''t'', ''2025-01-01'', ''0911000005'', ''999000000001''), (990206, N''t'', ''2025-01-01'', ''0911000006'', ''999000000001'')', N'UQ_HOIVIEN_CCCD';
EXEC #ThuLenh N'HOIVIEN', N'Hai hội viên cùng CCCD NULL (hợp lệ)', N'INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT) VALUES (990207, N''t'', ''2025-01-01'', ''0911000007''), (990208, N''t'', ''2025-01-01'', ''0911000008'')';
EXEC #ThuLenh N'HOIVIEN', N'Trùng khóa chính MaHoiVien', N'INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT) VALUES (990209, N''t'', ''2025-01-01'', ''0911000009''), (990209, N''t'', ''2025-01-01'', ''0911000010'')', N'PK_HOIVIEN';
EXEC #ThuLenh N'HOIVIEN', N'Thiếu HoTen (NOT NULL)', N'INSERT INTO dbo.HOIVIEN (MaHoiVien, NgayDangKy, SDT) VALUES (990210, ''2025-01-01'', ''0911000011'')', N'HoTen';

/* mặc định của ba cột Loyalty */
EXEC #TaoHV 990211, 0, 0, '2026-11-30';
INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT) VALUES (990212, N'Mặc định', '2025-01-01', '0911000012');
SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990212;
EXEC #So N'HOIVIEN', N'Giá trị mặc định điểm, chi tiêu', N'0|0', @T;

/* FK: không xóa được hội viên đã có hóa đơn (NO ACTION) */
EXEC #TaoHV 990220, 0, 0, '2026-11-30';
EXEC #TaoHD 99000220, 990220, 100000, N'Chưa thanh toán', '2026-11-30 09:00';
EXEC #ThuLenh N'HOIVIEN', N'Xóa hội viên đã có hóa đơn', N'DELETE FROM dbo.HOIVIEN WHERE MaHoiVien = 990220', N'FK_HOADON_HOIVIEN';
EXEC #ThuLenh N'HOIVIEN', N'Hóa đơn tham chiếu hội viên không tồn tại', N'INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, KetQuaThanhToan) VALUES (99000221, ''2026-11-30'', ''KT_NV'', 989999, ''KT_CN'', N''Chưa thanh toán'')', N'FK_HOADON_HOIVIEN';

/* ===================== B. QUYTAC_HANG ===================== */
SELECT @T = STRING_AGG(CONCAT(TenHang, ':', NguongChiTieu), ';') WITHIN GROUP (ORDER BY NguongChiTieu) FROM dbo.QUYTAC_HANG;
EXEC #So N'QUYTAC_HANG', N'Ba hạng và ngưỡng ban đầu', N'Silver:0;Gold:10000000;Platinum:20000000', @T;
EXEC #ThuLenh N'QUYTAC_HANG', N'TenHang ngoài Silver, Gold, Platinum', N'INSERT INTO dbo.QUYTAC_HANG (TenHang, NguongChiTieu) VALUES (N''Bronze'', 5)', N'CK_QUYTAC_HANG_Ten';
EXEC #ThuLenh N'QUYTAC_HANG', N'Trùng khóa chính TenHang', N'INSERT INTO dbo.QUYTAC_HANG (TenHang, NguongChiTieu) VALUES (N''Gold'', 5)', N'PK_QUYTAC_HANG';
EXEC #ThuLenh N'QUYTAC_HANG', N'NguongChiTieu âm', N'UPDATE dbo.QUYTAC_HANG SET NguongChiTieu = -1 WHERE TenHang = N''Gold''', N'CK_QUYTAC_HANG_Nguong';
EXEC #ThuLenh N'QUYTAC_HANG', N'Hai hạng cùng ngưỡng', N'UPDATE dbo.QUYTAC_HANG SET NguongChiTieu = 0 WHERE TenHang = N''Gold''', N'UQ_QUYTAC_HANG_Nguong';
-- Ghi nhận hiện trạng: chưa có cơ chế chặn xóa hoặc sửa hạng; ca này chỉ ghi lại hành vi, KHÔNG phải yêu cầu đã đáp ứng.
EXEC #ThuLenh N'QUYTAC_HANG', N'Hiện trạng: xóa hạng Gold không bị chặn', N'DELETE FROM dbo.QUYTAC_HANG WHERE TenHang = N''Gold''';

/* ===================== C. fn_XepHang tại các ngưỡng ===================== */
SELECT @T = dbo.fn_XepHang(0);
EXEC #So N'XepHang', N'0 đồng', N'Silver', @T;
SELECT @T = dbo.fn_XepHang(9999999);
EXEC #So N'XepHang', N'9.999.999 đồng', N'Silver', @T;
SELECT @T = dbo.fn_XepHang(10000000);
EXEC #So N'XepHang', N'10.000.000 đồng', N'Gold', @T;
SELECT @T = dbo.fn_XepHang(19999999);
EXEC #So N'XepHang', N'19.999.999 đồng', N'Gold', @T;
SELECT @T = dbo.fn_XepHang(20000000);
EXEC #So N'XepHang', N'20.000.000 đồng', N'Platinum', @T;

/* ===================== D. KB10: cộng điểm và chi tiêu khi thanh toán ===================== */
DECLARE @TD DATETIME2(0) = '2026-11-30 12:00';

-- D1. Làm tròn xuống theo từng hóa đơn: 99.999 đồng thì 0 điểm, 100.000 đồng thì 1 điểm
EXEC #TaoHV 990301, 0, 0, '2026-11-30';
EXEC #TaoHD 99000301, 990301, 99999,  N'Chưa thanh toán', '2026-11-30 09:00';
EXEC #TaoHD 99000302, 990301, 100000, N'Chưa thanh toán', '2026-11-30 09:00';
EXEC dbo.usp_KB10_Opt 99000301, N'VNPay', 'KT-D1-A', @TD;
SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990301;
EXEC #So N'KB10', N'Hóa đơn 99.999 đồng: 0 điểm', N'0|99999', @T;
EXEC dbo.usp_KB10_Opt 99000302, N'VNPay', 'KT-D1-B', @TD;
SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990301;
EXEC #So N'KB10', N'Thêm hóa đơn 100.000 đồng: cộng 1 điểm (không gộp phần lẻ)', N'1|199999', @T;

-- D2. Hóa đơn 0 đồng (đơn giá 0) và hóa đơn không có dòng bán: thanh toán được, điểm và chi tiêu không đổi
EXEC #TaoHV 990302, 5, 500000, '2026-11-30';
EXEC #TaoHD 99000303, 990302, 0,    N'Chưa thanh toán', '2026-11-30 09:00';
EXEC #TaoHD 99000304, 990302, NULL, N'Chưa thanh toán', '2026-11-30 09:00';
EXEC dbo.usp_KB10_Opt 99000303, N'VNPay', 'KT-D2-A', @TD;
EXEC dbo.usp_KB10_Opt 99000304, N'VNPay', 'KT-D2-B', @TD;
SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990302;
EXEC #So N'KB10', N'Hóa đơn 0 đồng và hóa đơn không dòng bán: điểm, chi tiêu giữ nguyên', N'5|500000', @T;
SELECT @T = CAST(COUNT(*) AS NVARCHAR(10)) FROM dbo.HOADON WHERE MaHoaDon IN (99000303, 99000304) AND KetQuaThanhToan = N'Thành công';
EXEC #So N'KB10', N'Cả hai hóa đơn 0 đồng chuyển sang Thành công', N'2', @T;

-- D3. Gửi lại cùng hóa đơn: lần hai không cộng lại
EXEC #TaoHV 990303, 0, 0, '2026-11-30';
EXEC #TaoHD 99000305, 990303, 500000, N'Chưa thanh toán', '2026-11-30 09:00';
EXEC dbo.usp_KB10_Opt 99000305, N'VNPay', 'KT-D3', @TD;
EXEC dbo.usp_KB10_Opt 99000305, N'VNPay', 'KT-D3', @TD;
SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990303;
EXEC #So N'KB10', N'Gửi lại cùng hóa đơn (Opt): chỉ cộng một lần', N'5|500000', @T;
EXEC dbo.usp_KB10_Base 99000305, N'VNPay', 'KT-D3', @TD;
SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990303;
EXEC #So N'KB10', N'Gửi lại cùng hóa đơn bằng bản Base: không cộng lại', N'5|500000', @T;

-- D4. Hai hóa đơn khác nhau cùng (phương thức, tham chiếu nguồn): chỉ mục UX_HOADON_NguonThanhToan chặn, không cộng điểm
EXEC #TaoHD 99000306, 990303, 300000, N'Chưa thanh toán', '2026-11-30 09:00';
EXEC #ThuLenh N'KB10', N'Cùng tham chiếu nguồn cho hóa đơn khác',
    N'EXEC dbo.usp_KB10_Opt 99000306, N''VNPay'', ''KT-D3'', ''2026-11-30 12:00''', N'UX_HOADON_NguonThanhToan';
SELECT @T = CONCAT(KetQuaThanhToan, '|', (SELECT CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990303))
FROM dbo.HOADON WHERE MaHoaDon = 99000306;
EXEC #So N'KB10', N'Sau lỗi nguồn trùng: hóa đơn vẫn chưa thanh toán, hội viên không đổi', N'Chưa thanh toán|5|500000', @T;

-- D5. Opt = Base trên hai hội viên giống hệt nhau (đã có 3.000.000 đồng thành công ngày 01/06/2026)
EXEC #TaoHV 990304, 30, 3000000, '2026-11-30';
EXEC #TaoHV 990305, 30, 3000000, '2026-11-30';
EXEC #TaoHD 99000307, 990304, 3000000, N'Thành công',     '2026-06-01 09:00', '2026-06-01 10:00';
EXEC #TaoHD 99000308, 990305, 3000000, N'Thành công',     '2026-06-01 09:00', '2026-06-01 10:00';
EXEC #TaoHD 99000309, 990304, 1250000, N'Chưa thanh toán', '2026-11-30 09:00';
EXEC #TaoHD 99000310, 990305, 1250000, N'Chưa thanh toán', '2026-11-30 09:00';
EXEC dbo.usp_KB10_Opt  99000309, N'VNPay', 'KT-D5-O', @TD;
EXEC dbo.usp_KB10_Base 99000310, N'VNPay', 'KT-D5-B', @TD;
SELECT @T = CONCAT(a.DiemLoyalty, '|', a.TongChiTieu12Thang) FROM dbo.HOIVIEN a WHERE a.MaHoiVien = 990304;
EXEC #So N'KB10', N'Opt: 30 điểm + 12 điểm, 3.000.000 + 1.250.000', N'42|4250000', @T;
SELECT @T = CONCAT(a.DiemLoyalty, '|', a.TongChiTieu12Thang) FROM dbo.HOIVIEN a WHERE a.MaHoiVien = 990305;
EXEC #So N'KB10', N'Base cho kết quả bằng Opt', N'42|4250000', @T;

-- D6. Hạng sau khi vượt ngưỡng: 9.800.000 đồng + hóa đơn 450.000 đồng thì từ Silver lên Gold
EXEC #TaoHV 990306, 98, 9800000, '2026-11-30';
EXEC #TaoHD 99000311, 990306, 9800000, N'Thành công',      '2026-06-01 09:00', '2026-06-01 10:00';
EXEC #TaoHD 99000312, 990306, 450000,  N'Chưa thanh toán', '2026-11-30 09:00';
SELECT @T = dbo.fn_XepHang(TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990306;
EXEC #So N'KB10', N'Hạng trước khi thanh toán 450.000 đồng', N'Silver', @T;
EXEC dbo.usp_KB10_Opt 99000312, N'VNPay', 'KT-D6', @TD;
SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang, '|', dbo.fn_XepHang(TongChiTieu12Thang)) FROM dbo.HOIVIEN WHERE MaHoiVien = 990306;
EXEC #So N'KB10', N'Sau thanh toán: 102 điểm, 10.250.000 đồng, Gold', N'102|10250000|Gold', @T;

-- D7. Mốc không lùi: thanh toán với thời điểm cũ hơn mốc thì mốc giữ nguyên
EXEC #TaoHV 990307, 0, 0, '2026-12-01 12:00';
EXEC #TaoHD 99000313, 990307, 200000, N'Chưa thanh toán', '2026-11-30 09:00';
EXEC dbo.usp_KB10_Opt 99000313, N'VNPay', 'KT-D7', @TD;
SELECT @T = CONCAT(CONVERT(CHAR(19), MocCapNhatLoyalty, 120), '|', DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990307;
EXEC #So N'KB10', N'Thời điểm cũ hơn mốc: mốc không lùi, vẫn cộng điểm và chi tiêu', N'2026-12-01 12:00:00|2|200000', @T;

-- D8. Nhiều ngày bị bỏ lỡ: mốc 20/11/2026, thanh toán 01/12/2026, hai khoản cũ cùng hết kỳ trước khi cộng
EXEC #TaoHV 990308, 15, 1500000, '2026-11-20';
EXEC #TaoHD 99000314, 990308, 1000000, N'Thành công', '2025-11-20 09:00', '2025-11-25 10:00';
EXEC #TaoHD 99000315, 990308, 500000,  N'Thành công', '2025-11-20 09:00', '2025-12-01 10:00';
EXEC #TaoHD 99000316, 990308, 300000,  N'Chưa thanh toán', '2026-11-30 09:00';
EXEC dbo.usp_KB10_Opt 99000316, N'VNPay', 'KT-D8', '2026-12-01 12:00';
SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990308;
EXEC #So N'KB10', N'Bỏ lỡ nhiều ngày: trừ 1.500.000 hết kỳ rồi cộng 300.000; điểm 15 + 3', N'18|300000', @T;

/* ===================== E. KB10: làm mới cửa sổ 12 tháng (chỉ khi CSDL chỉ có dữ liệu thử) ===================== */
IF EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHoiVien < 990000)
    EXEC #So N'KB10', N'Làm mới hằng ngày', N'bỏ qua: CSDL có hội viên thật', N'bỏ qua: CSDL có hội viên thật';
ELSE
BEGIN
    -- Hội viên 990401: khoản 1.000.000 ngày 01/12/2025 và 500.000 ngày 02/12/2025, mốc 30/11/2026
    EXEC #TaoHV 990401, 15, 1500000, '2026-11-30';
    EXEC #TaoHD 99000401, 990401, 1000000, N'Thành công', '2025-11-20 09:00', '2025-12-01 10:00';
    EXEC #TaoHD 99000402, 990401, 500000,  N'Thành công', '2025-11-20 09:00', '2025-12-02 10:00';

    EXEC dbo.usp_KB10_LamMoiHangNgay '2026-12-01';
    SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang, '|', CONVERT(CHAR(10), MocCapNhatLoyalty, 120)) FROM dbo.HOIVIEN WHERE MaHoiVien = 990401;
    EXEC #So N'KB10', N'Làm mới 01/12/2026: khoản 01/12/2025 hết kỳ, điểm giữ nguyên, mốc nâng', N'15|500000|2026-12-01', @T;

    EXEC dbo.usp_KB10_LamMoiHangNgay '2026-12-01';
    SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990401;
    EXEC #So N'KB10', N'Chạy lại cùng ngày: không trừ trùng', N'15|500000', @T;

    EXEC dbo.usp_KB10_LamMoiHangNgay '2026-12-02';
    SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990401;
    EXEC #So N'KB10', N'Làm mới 02/12/2026: khoản 02/12/2025 hết kỳ', N'15|0', @T;

    -- Khớp với khởi tạo lại từ hóa đơn: usp_KB10_KhoiTao cùng ngày phải cho cùng chi tiêu
    EXEC dbo.usp_KB10_KhoiTao '2026-12-02';
    SELECT @T = CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990401;
    EXEC #So N'KB10', N'Khởi tạo lại từ hóa đơn cho cùng kết quả với cộng trừ gia tăng', N'15|0', @T;
END;

/* ---------- kết quả ---------- */
SELECT Stt, Nhom, Ca, KyVong, ThucTe, KetQua FROM #KQ ORDER BY Stt;
SELECT KetQua, COUNT(*) AS SoCa FROM #KQ GROUP BY KetQua;

/* ---------- dọn dữ liệu thử ---------- */
DELETE FROM dbo.CHITIET_HOADON WHERE MaHoaDon >= 99000000;
DELETE FROM dbo.HOADON         WHERE MaHoaDon >= 99000000;
DELETE FROM dbo.HOIVIEN        WHERE MaHoiVien >= 990000;
DELETE FROM dbo.SANPHAM        WHERE MaSP = 'KT_SP';
DELETE FROM dbo.NHANVIEN       WHERE MaNhanVien = 'KT_NV';
DELETE FROM dbo.CHINHANH       WHERE MaCN = 'KT_CN';
